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

/// One invoice or return. [id] opens it.
typedef _Paper = ({PaperKind kind, String id, String number, int at, String party, String place, String detail, int total});

/// Everything on the page comes from the same rows, so no two parts disagree.
typedef _Data = ({
  List<_Paper> papers,
  List<_Paper> returned,
  List<({DateTime day, int total})> chart,
  int total,
  int today,
  List<({String name, int value})> parties,
  List<({String name, int value})> products,

  /// Money collected from customers, or paid to suppliers.
  int moved,

  /// Goods customers returned, or that went back to suppliers.
  int returns,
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
  var _round = 0, _returns = false;

  PaperKind get _sold => widget.sales ? PaperKind.sale : PaperKind.purchase;
  PaperKind get _back => widget.sales ? PaperKind.saleReturn : PaperKind.purchaseReturn;

  void _reload() => setState(() => _round++);

  Future<_Data> _load() async {
    final now = DateTime.now(), from = _period.start(now);
    final arabic = isArabic(context);
    final office = Strings.of(context).soldAtOffice;
    Future<ReportData> run(ReportKind kind) =>
        ref.services.reports.run(ref.actor, kind, from: from, to: now);

    final whole = await run(widget.sales ? ReportKind.sales : ReportKind.purchases);
    // What went back to suppliers stands in the report below zero.
    final report = ReportData(whole.kind, whole.columns, [for (final r in whole.rows) if ((r.last! as int) >= 0) r]);
    final start = from.millisecondsSinceEpoch;
    final returned = [
      for (final p in await ref.services.officeInvoices.papers(_back, limit: 1000))
        if (p.status == 'posted' && p.at >= start)
          (kind: _back, id: p.id, number: p.number, at: p.at, party: p.party, place: p.by.isEmpty ? office : p.by,
              detail: '', total: p.total)
    ];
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
          kind: _sold,
          id: number,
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
          kind: _sold,
          id: number,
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
      returned: returned,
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
      returns: returned.fold<int>(0, (sum, p) => sum + p.total),
    );
  }

  Future<void> _add(PaperKind kind) async {
    if (await openPaper(context, ref, kind) && mounted) _reload();
  }

  Future<void> _open(_Paper paper) async {
    var id = paper.id;
    if (paper.kind == PaperKind.sale) {
      final found = await ref.services.officeInvoices.papers(PaperKind.sale, search: paper.number);
      id = found.firstWhere((v) => v.number == paper.number).id;
      if (!mounted) return;
    }
    if (await openPaper(context, ref, paper.kind, id: id) && mounted) _reload();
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
        if (DeskPlace.reports.openTo(ref.actor))
          OutlinedButton.icon(
              onPressed: () => ref.read(placeProvider.notifier).open(DeskPlace.reports),
              icon: const Icon(Icons.query_stats),
              label: Text(s.navReports)),
        if (ref.may(_back.manages))
          OutlinedButton.icon(
              onPressed: () => _add(_back),
              icon: const Icon(Icons.assignment_return_outlined),
              label: Text(s.returnWord)),
        if (ref.may(_sold.manages))
          FilledButton.icon(
              onPressed: () => _add(_sold),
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
          final count = d.papers.length, listed = _returns ? d.returned : d.papers;
          final parties = RankingPanel(
              title: sales ? s.topCustomers : s.topSuppliers, rows: d.parties, text: money, empty: empty);
          final products = RankingPanel(
              title: sales ? s.topSold : s.topBought,
              rows: d.products,
              text: sales ? (v) => '$v' : money,
              empty: empty);
          return SingleChildScrollView(
            padding: pagePadding(context),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              FigureStrip(minWidth: 150, figures: [
                Figure(label: sales ? s.totalSales : s.totalPurchases, value: money(d.total)),
                Figure(label: sales ? s.todaySales : s.todayPurchases, value: money(d.today)),
                Figure(label: sales ? s.invoicesCount : s.receiptsCount, value: '$count'),
                Figure(
                    label: sales ? s.averageInvoice : s.averageReceipt,
                    value: money(count == 0 ? 0 : divideRounded(d.total, count))),
                Figure(label: sales ? s.collectionsWord : s.paidToSuppliers, value: money(d.moved)),
                Figure(label: s.returnedStock, value: money(d.returns)),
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
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Segments<bool>(
                    value: _returns,
                    options: {false: s.invoicesWord, true: s.returnsWord},
                    onChanged: (v) => setState(() => _returns = v)),
              ),
              const SizedBox(height: Space.s),
              LedgerTable<_Paper>(
                key: ValueKey(_returns),
                shrink: true,
                rows: listed.take(_shown).toList(),
                onTap: _open,
                empty: EmptyState(
                    icon: sales ? Icons.receipt_long_outlined : Icons.move_to_inbox_outlined,
                    message: _returns ? s.noPapers : empty,
                    hint: sales || _returns ? null : s.purchasesHint),
                columns: [
                  Col.text(s.number, (p) => code(p.number), width: 150, sortBy: (p) => p.number),
                  Col.text(s.date, (p) => formatTime(context, p.at), width: 160, muted: true, sortBy: (p) => p.at),
                  Col.text(sales ? s.customerWord : s.supplier, (p) => p.party,
                      width: 150, flex: 2, sortBy: (p) => p.party),
                  if (sales || !_returns)
                    Col.text(sales ? s.representative : s.warehouse, (p) => p.place, width: 130, muted: true),
                  if (!_returns)
                    Col.text(sales ? s.payment : s.productsCount, (p) => p.detail, width: 90, muted: true),
                  Col.text(s.total, (p) => money(p.total), width: 110, numeric: true, sortBy: (p) => p.total),
                ],
              ),
              if (listed.length > _shown)
                Padding(
                    padding: const EdgeInsets.only(top: Space.s),
                    child: Text(s.latestOf(_shown, listed.length), style: context.type.bodySmall)),
            ]),
          );
        },
      ),
    );
  }
}
