import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'office_invoice.dart';
import 'other_screens.dart';
import 'pages.dart';
import 'ranking.dart';
import 'sales_chart.dart';
import 'stock_screen.dart';

/// Papers listed under the figures; the report holds every one.
const _shown = 50;

enum _Period {
  week,
  month,
  year;

  DateTime start(DateTime now) => switch (this) {
        week => DateTime(now.year, now.month, now.day - 6),
        month => DateTime(now.year, now.month),
        year => DateTime(now.year),
      };
}

/// One receipt or invoice.
typedef _Paper = ({String number, int at, String party, String place, String detail, int total});

/// Everything on the page comes from the same rows, so no two parts disagree.
typedef _Data = ({
  List<_Paper> papers,
  List<({DateTime day, int total})> chart,
  int total,
  int today,
  List<({String name, int value})> parties,
  List<({String name, int value})> products,

  /// Money collected from customers, or paid to suppliers.
  int moved,

  /// Goods customers returned; null for purchases.
  int? returns,
});

/// What was bought: goods received from suppliers, at cost.
class PurchasesScreen extends StatelessWidget {
  const PurchasesScreen({super.key});

  @override
  Widget build(BuildContext context) => const _Tracking(sales: false);
}

/// What was sold, by representatives and at the office.
class SalesScreen extends StatelessWidget {
  const SalesScreen({super.key});

  @override
  Widget build(BuildContext context) => const _Tracking(sales: true);
}

class _Tracking extends ConsumerStatefulWidget {
  const _Tracking({required this.sales});
  final bool sales;

  @override
  ConsumerState<_Tracking> createState() => _TrackingState();
}

class _TrackingState extends ConsumerState<_Tracking> {
  var _period = _Period.month;
  var _round = 0;

  void _reload() => setState(() => _round++);

  Future<_Data> _load() async {
    final now = DateTime.now(), from = _period.start(now);
    final arabic = isArabic(context);
    final office = Strings.of(context).soldAtOffice;
    Future<ReportData> run(ReportKind kind) =>
        ref.services.reports.run(ref.actor, kind, from: from, to: now);

    final report = await run(widget.sales ? ReportKind.sales : ReportKind.purchases);
    final days = Reports.dailyTotals(report, from: from, to: now);
    final chart = _period == _Period.year
        ? [
            for (var month = 1; month <= now.month; month++)
              (
                day: DateTime(now.year, month),
                total: days.where((d) => d.day.month == month).fold(0, (sum, d) => sum + d.total)
              )
          ]
        : days;
    final papers = <String, _Paper>{};
    for (final r in report.rows) {
      final number = r[0]! as String;
      if (widget.sales) {
        papers[number] = (
          number: number,
          at: r[1]! as int,
          party: '${r[2]}',
          place: r[3] as String? ?? office,
          detail: reportWord('${r[4]}', arabic),
          total: r[8]! as int
        );
      } else {
        // One row for each product of a receipt.
        final before = papers[number];
        papers[number] = (
          number: number,
          at: r[1]! as int,
          party: '${r[2]}',
          place: '${r[3]}',
          detail: '${int.parse(before?.detail ?? '0') + 1}',
          total: (before?.total ?? 0) + (r[6]! as int)
        );
      }
    }
    return (
      papers: papers.values.toList().reversed.toList(),
      chart: chart,
      total: days.fold<int>(0, (sum, d) => sum + d.total),
      today: days.last.total,
      parties: RankingPanel.of(report.rows, name: 2, value: widget.sales ? 8 : 6),
      products: widget.sales
          ? RankingPanel.of((await run(ReportKind.bestSellers)).rows, name: 0, value: 1)
          : RankingPanel.of(report.rows, name: 4, value: 6),
      moved: widget.sales
          ? (await run(ReportKind.collections)).totals?.last ?? 0
          : await ref.services.finance.paidToSuppliers(from: from, to: now),
      returns: !widget.sales ? null : (await run(ReportKind.returns)).totals?.last ?? 0,
    );
  }

  Future<void> _add() async {
    if (await (widget.sales ? sellFromOffice(context, ref) : receiveGoods(context, ref)) && mounted) _reload();
  }

  Future<void> _open(_Paper paper) async {
    if (!widget.sales) {
      if (await showReceipt(context, ref, paper.number) && mounted) _reload();
      return;
    }
    final found = await ref.services.finance.invoiceList(search: paper.number);
    final invoice = found.where((v) => v.invoice.number == paper.number).firstOrNull;
    if (invoice != null && mounted) await printInvoice(context, ref, invoice.invoice.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final sales = widget.sales;
    final empty = sales ? s.noSalesYet : s.noPurchasesYet;
    return DeskPage(
      title: sales ? s.navSales : s.navPurchases,
      actions: [
        IconButton(tooltip: s.reload, onPressed: _reload, icon: const Icon(Icons.refresh)),
        OutlinedButton.icon(
            onPressed: () => ref.read(placeProvider.notifier).open(DeskPlace.reports),
            icon: const Icon(Icons.query_stats),
            label: Text(s.navReports)),
        if (ref.may(sales ? Permission.financeManage : Permission.inventoryManage))
          FilledButton.icon(
              onPressed: _add,
              icon: Icon(sales ? Icons.post_add : Icons.move_to_inbox_outlined),
              label: Text(sales ? s.newOfficeSale : s.newPurchase)),
      ],
      toolbar: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Segments<_Period>(
            value: _period,
            options: {_Period.week: s.last7Days, _Period.month: s.thisMonth, _Period.year: s.thisYear},
            onChanged: (v) => setState(() => _period = v)),
      ),
      child: Loaded<_Data>(
        key: ValueKey((_period, _round)),
        load: _load,
        builder: (context, d, _) {
          final count = d.papers.length;
          final parties = RankingPanel(
              title: sales ? s.topCustomers : s.topSuppliers, rows: d.parties, text: money, empty: empty);
          final products = RankingPanel(
              title: sales ? s.topSold : s.topBought,
              rows: d.products,
              text: sales ? (v) => '$v' : money,
              empty: empty);
          return SingleChildScrollView(
            padding: pagePadding,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              FigureStrip(minWidth: 150, figures: [
                Figure(label: sales ? s.totalSales : s.totalPurchases, value: money(d.total)),
                Figure(label: sales ? s.todaySales : s.todayPurchases, value: money(d.today)),
                Figure(label: sales ? s.invoicesCount : s.receiptsCount, value: '$count'),
                Figure(
                    label: sales ? s.averageInvoice : s.averageReceipt,
                    value: money(count == 0 ? 0 : divideRounded(d.total, count))),
                Figure(label: sales ? s.collectionsWord : s.paidToSuppliers, value: money(d.moved)),
                if (d.returns case final v?) Figure(label: s.returnedStock, value: money(v)),
              ]),
              const SizedBox(height: Space.m),
              Panel(
                title: sales ? s.salesOverTime : s.purchasesOverTime,
                child: d.total == 0
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: Space.s),
                        child: Text(empty, style: TextStyle(color: context.k.muted)))
                    : SalesChart(d.chart, monthly: _period == _Period.year),
              ),
              const SizedBox(height: Space.m),
              LayoutBuilder(
                builder: (context, box) => box.maxWidth < 700
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [parties, const SizedBox(height: Space.m), products])
                    : IntrinsicHeight(
                        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Expanded(child: parties),
                          const SizedBox(width: Space.m),
                          Expanded(child: products),
                        ]),
                      ),
              ),
              const SizedBox(height: Space.m),
              LedgerTable<_Paper>(
                shrink: true,
                rows: d.papers.take(_shown).toList(),
                onTap: _open,
                empty: EmptyState(
                    icon: sales ? Icons.receipt_long_outlined : Icons.move_to_inbox_outlined,
                    message: empty,
                    hint: sales ? null : s.purchasesHint),
                columns: [
                  Col.text(s.number, (p) => code(p.number), width: 150, sortBy: (p) => p.number),
                  Col.text(s.date, (p) => formatTime(context, p.at), width: 160, muted: true, sortBy: (p) => p.at),
                  Col.text(sales ? s.customerWord : s.supplier, (p) => p.party,
                      width: 150, flex: 2, sortBy: (p) => p.party),
                  Col.text(sales ? s.representative : s.warehouse, (p) => p.place, width: 130, muted: true),
                  Col.text(sales ? s.payment : s.productsCount, (p) => p.detail, width: 90, muted: true),
                  Col.text(s.total, (p) => money(p.total), width: 110, numeric: true, sortBy: (p) => p.total),
                ],
              ),
              if (count > _shown)
                Padding(
                    padding: const EdgeInsets.only(top: Space.s),
                    child: Text(s.latestOf(_shown, count), style: context.type.bodySmall)),
            ]),
          );
        },
      ),
    );
  }
}
