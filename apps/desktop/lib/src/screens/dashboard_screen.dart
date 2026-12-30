import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'lists.dart';
import 'pages.dart';
import 'quick_actions.dart';
import 'ranking.dart';
import 'sales_chart.dart';
import 'trip_page.dart';

/// Each part is null for someone who may not see it.
typedef _Data = ({
  DashboardFigures figures,

  /// Cash in hand, what customers owe and what is owed to suppliers.
  int? cash,
  int? owedToUs,
  int? owedByUs,
  List<Notice> notices,
  List<TripSummary>? trips,
  List<({DateTime day, int total})>? days,
  ReportData? best,
  ReportData? representatives,
});

Widget _reload(BuildContext context, VoidCallback run) =>
    IconButton(tooltip: Strings.of(context).reload, onPressed: run, icon: const Icon(Icons.refresh));

/// What the program opens on: finding anything, and the day's work one press
/// away. The figures have a page of their own, [OverviewScreen].
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<DashboardScreen> {
  var _round = 0;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return DeskPage(
      title: s.navDashboard,
      note: plainDigits(MaterialLocalizations.of(context).formatFullDate(DateTime.now())),
      actions: [
        // On a phone the bar above does it, from the computer.
        if (ref.enters) _reload(context, () => setState(() => _round++))
      ],
      child: Loaded<List<Found>>(
        key: ValueKey(_round),
        load: () => loadFound(ref, s),
        builder: (context, found, _) => SingleChildScrollView(
          padding: pagePadding(context),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Room for the label, which sits on the field's edge.
            const SizedBox(height: Space.s),
            if (found.isNotEmpty) ...[
              FindAnything(items: found),
              const SizedBox(height: Space.m),
            ],
            _Actions(found),
          ]),
        ),
      ),
    );
  }
}

/// The state of the business today, and what waits for this person.
class OverviewScreen extends ConsumerStatefulWidget {
  const OverviewScreen({super.key});

  @override
  ConsumerState<OverviewScreen> createState() => _OverviewState();
}

class _OverviewState extends ConsumerState<OverviewScreen> {
  var _round = 0;

  Future<_Data> _load() async {
    final services = ref.services;
    final actor = ref.actor;
    final sales = ref.may(Permission.salesView);
    final reports = sales && ref.may(Permission.reportsView);
    final today = DateTime.now();
    int owed(Iterable<int> balances) => balances.fold(0, (sum, b) => b > 0 ? sum + b : sum);
    return (
      figures: await services.dashboard.load(),
      cash: !ref.may(Permission.financeManage)
          ? null
          : (await services.finance.boxes()).where((b) => b.kind == 'cashbox').fold<int>(0, (sum, b) => sum + b.balance),
      owedToUs: !ref.may(Permission.customersView)
          ? null
          : owed([for (final c in await services.customers.list(includeArchived: true)) c.balance]),
      owedByUs: !ref.may(Permission.purchasesView)
          ? null
          : owed([for (final x in await services.inventory.supplierList(includeArchived: true)) x.balance]),
      notices: await services.noticesFor(actor),
      trips: !ref.may(Permission.tripsManage)
          ? null
          : [
              for (final t in await services.distribution.trips())
                if (TripStatus.parse(t.trip.status).isOpen) t
            ],
      days: !sales
          ? null
          : await services.reports
              .salesByDay(actor, from: DateTime(today.year, today.month, today.day - 13), to: today),
      best: !reports ? null : await services.reports.run(actor, ReportKind.bestSellers),
      representatives: !reports ? null : await services.reports.run(actor, ReportKind.representatives),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return DeskPage(
      title: s.navOverview,
      note: plainDigits(MaterialLocalizations.of(context).formatFullDate(DateTime.now())),
      actions: [if (ref.enters) _reload(context, () => setState(() => _round++))],
      child: Loaded<_Data>(
        key: ValueKey(_round),
        load: _load,
        builder: (context, d, reload) {
          final f = d.figures;
          final figures = [
            if (d.cash case final cash?) Figure(label: s.cashNow, value: money(cash)),
            if (d.owedToUs case final owed?) Figure(label: s.owedToUs, value: money(owed)),
            if (d.owedByUs case final owed?) Figure(label: s.owedByUs, value: money(owed)),
            if (ref.may(Permission.costsView)) Figure(label: s.inventoryValue, value: money(f.inventoryValue)),
          ];
          final reports = TextButton(
              onPressed: () => ref.read(placeProvider.notifier).open(DeskPlace.reports), child: Text(s.navReports));
          return SingleChildScrollView(
            padding: pagePadding(context),
            child: LayoutBuilder(builder: (context, box) {
              final wide = box.maxWidth >= 760;
              // Two panels on one line, or one under the other.
              Widget pair(Widget? a, Widget? b, {int flexA = 1, int flexB = 1}) {
                final both = [if (a != null) a, if (b != null) b];
                if (both.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: Space.m),
                  child: !wide || both.length == 1
                      ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          for (final (i, w) in both.indexed) ...[if (i > 0) const SizedBox(height: Space.m), w]
                        ])
                      : IntrinsicHeight(
                          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Expanded(flex: flexA, child: a!),
                            const SizedBox(width: Space.m),
                            Expanded(flex: flexB, child: b!),
                          ]),
                        ),
                );
              }

              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                pair(ref.may(Permission.salesView) ? _Today(f) : null, _Waiting(d.notices), flexA: 3, flexB: 2),
                if (figures.isNotEmpty) ...[
                  FigureStrip(minWidth: 160, figures: figures),
                  const SizedBox(height: Space.m),
                ],
                pair(
                    d.days == null
                        ? null
                        : Panel(
                            title: s.last14Days,
                            child: d.days!.every((x) => x.total == 0)
                                ? _Quiet(s.noSalesYet)
                                : SalesChart(d.days!)),
                    d.trips == null ? null : _Trips(d.trips!, reload),
                    flexA: 3,
                    flexB: 2),
                pair(
                    d.best == null
                        ? null
                        : RankingPanel(
                            title: s.bestSellers,
                            rows: RankingPanel.of(d.best!.rows, name: 0, value: 1),
                            text: (v) => '$v',
                            empty: s.noSalesYet,
                            trailing: reports),
                    d.representatives == null
                        ? null
                        : RankingPanel(
                            title: s.repsThisMonth,
                            rows: RankingPanel.of(d.representatives!.rows, name: 0, value: 2),
                            text: money,
                            empty: s.noSalesYet,
                            trailing: reports)),
                if (ref.may(Permission.stockView)) pair(_LowStock(f.lowStock), _Expiring(f.expiring)),
              ]);
            }),
          );
        },
      ),
    );
  }
}

/// The day's work as large buttons, each opening its form at once.
class _Actions extends ConsumerWidget {
  const _Actions(this.found);
  final List<Found> found;

  static void _push(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final k = context.k;
    final tiles = <(IconData, String, String?, VoidCallback)>[
      for (final a in QuickAction.values)
        if (ref.may(a.permission)) (a.icon, a.label(s), a.key.keyLabel, () => a.start(context, ref)),
      if (found.any((f) => !f.product))
        (Icons.receipt_long_outlined, s.statementOf, null, () => findStatement(context, found)),
      if (DeskPlace.movement.openTo(ref.actor))
        (
          Icons.swap_vert,
          s.navMovement,
          null,
          () => ref.read(placeProvider.notifier).open(DeskPlace.movement)
        ),
      if (ref.may(Permission.customersView))
        (Icons.groups_outlined, s.marketDebt, null, () => _push(context, const MarketDebtPage())),
      if (ref.may(Permission.stockView))
        (Icons.checklist, s.availableStock, null, () => _push(context, const AvailableStockPage())),
    ];
    if (tiles.isEmpty) return EmptyState(icon: Icons.menu, message: s.homeEmpty);
    return LayoutBuilder(builder: (context, box) {
      final across = box.maxWidth >= 640 ? 4 : 2;
      final width = (box.maxWidth - Space.sm * (across - 1)) / across - .01;
      return Wrap(spacing: Space.sm, runSpacing: Space.sm, children: [
        for (final (i, (icon, label, key, run)) in tiles.indexed)
          SizedBox(
            width: width,
            height: 64,
            child: Material(
              color: i == 0 && key != null ? k.action : k.surface,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.card), side: BorderSide(color: k.rule)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: run,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.m),
                  child: Row(children: [
                    Icon(icon, size: IconSize.large, color: i == 0 && key != null ? k.onAction : k.action),
                    const SizedBox(width: Space.sm),
                    Expanded(
                        child: Text(label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: context.type.titleSmall!
                                .copyWith(color: i == 0 && key != null ? k.onAction : k.text))),
                    if (key != null && !context.narrow)
                      Text(key,
                          style: context.type.labelSmall!
                              .copyWith(color: i == 0 ? k.onAction : k.muted)),
                  ]),
                ),
              ),
            ),
          ),
      ]);
    });
  }
}

class _Quiet extends StatelessWidget {
  const _Quiet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.s),
      child: Text(text, style: TextStyle(color: context.k.muted)));
}

class _Today extends StatelessWidget {
  const _Today(this.f);
  final DashboardFigures f;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return InkPanel(
      tile: true,
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Figure(label: s.todaySales, value: money(f.todaySales), large: true),
            const SizedBox(height: Space.l),
            Wrap(spacing: Space.xl, runSpacing: Space.m, children: [
              Figure(label: s.todayCollections, value: money(f.todayCollections)),
              Figure(label: s.monthSales, value: money(f.monthSales)),
            ]),
          ]),
    );
  }
}

class _Waiting extends ConsumerWidget {
  const _Waiting(this.notices);
  final List<Notice> notices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return Panel(
      title: s.needsYou,
      padding: EdgeInsets.zero,
      child: notices.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(Space.m),
              child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: StatusBadge(label: s.allClear, tone: StatusTone.success)))
          : Column(children: [
              for (final (i, n) in notices.indexed) ...[
                if (i > 0) const Divider(),
                ListTile(
                  dense: true,
                  leading: Icon(noticeIcon(n.kind), size: IconSize.normal),
                  title: Text(noticeText(s, n.kind)),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (n.kind != NoticeKind.noBackup) ...[
                      Text('${n.count}', style: context.type.titleMedium),
                      const SizedBox(width: Space.s),
                    ],
                    const Icon(Icons.chevron_right, size: IconSize.normal),
                  ]),
                  onTap: () => ref.read(placeProvider.notifier).open(noticePlace(n.kind)),
                ),
              ],
            ]),
    );
  }
}

class _Trips extends ConsumerWidget {
  const _Trips(this.trips, this.reload);
  final List<TripSummary> trips;
  final VoidCallback reload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return Panel(
      title: s.activeTrips,
      padding: EdgeInsets.zero,
      trailing: TextButton(
          onPressed: () => ref.read(placeProvider.notifier).open(DeskPlace.distribution), child: Text(s.viewAll)),
      child: trips.isEmpty
          ? Padding(padding: const EdgeInsets.symmetric(horizontal: Space.m), child: _Quiet(s.noActiveTrips))
          : Column(children: [
              for (final (i, t) in trips.take(5).indexed) ...[
                if (i > 0) const Divider(),
                ListTile(
                  dense: true,
                  title: Text(t.representative),
                  subtitle: Text([code(t.trip.number), if (t.route != null) t.route!].join(' · ')),
                  trailing: tripBadge(s, TripStatus.parse(t.trip.status)),
                  onTap: () async {
                    await Navigator.push<void>(
                        context, MaterialPageRoute(builder: (_) => TripPage(tripId: t.trip.id)));
                    reload();
                  },
                ),
              ],
            ]),
    );
  }
}

class _LowStock extends StatelessWidget {
  const _LowStock(this.rows);
  final List<LowStock> rows;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Panel(
      title: s.lowStock,
      child: rows.isEmpty
          ? _Quiet(s.noLowStock)
          : Column(children: [
              for (final l in rows.take(8))
                _Line(l.productName, code('${l.quantity} / ${l.minimum}'),
                    l.quantity <= 0 ? StatusTone.danger : StatusTone.warning),
              if (rows.length > 8) _Quiet('+${rows.length - 8}'),
            ]),
    );
  }
}

class _Expiring extends StatelessWidget {
  const _Expiring(this.rows);
  final List<ExpiringStock> rows;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return Panel(
      title: s.expiringSoon,
      child: rows.isEmpty
          ? _Quiet(s.noExpiring)
          : Column(children: [
              for (final e in rows.take(8))
                _Line('${e.productName} · ${code(e.batchNo)} · ${e.quantity}', code(e.expiryDate),
                    e.expiryDate.compareTo(today) < 0 ? StatusTone.danger : StatusTone.warning),
              if (rows.length > 8) _Quiet('+${rows.length - 8}'),
            ]),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.text, this.value, this.tone);
  final String text, value;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Expanded(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: Space.s),
          StatusBadge(label: value, tone: tone),
        ]),
      );
}
