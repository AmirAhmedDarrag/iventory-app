import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'pages.dart';
import 'sales_chart.dart';
import 'trip_page.dart';

/// Each part is null for someone who may not see it.
typedef _Data = ({
  DashboardFigures figures,
  List<Notice> notices,
  List<TripSummary>? trips,
  List<({DateTime day, int total})>? days,
  ReportData? best,
  ReportData? representatives,
});

/// The state of the business today, and what waits for this person.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<DashboardScreen> {
  var _round = 0;

  Future<_Data> _load() async {
    final services = ref.services;
    final actor = ref.actor;
    final reports = ref.may(Permission.reportsView);
    final today = DateTime.now();
    return (
      figures: await services.dashboard.load(),
      notices: await services.notices.load(actor),
      trips: !ref.may(Permission.tripsManage)
          ? null
          : [
              for (final t in await services.distribution.trips())
                if (TripStatus.parse(t.trip.status).isOpen) t
            ],
      days: !reports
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
      title: s.navDashboard,
      note: plainDigits(MaterialLocalizations.of(context).formatFullDate(DateTime.now())),
      actions: [
        IconButton(
            tooltip: s.reload, onPressed: () => setState(() => _round++), icon: const Icon(Icons.refresh))
      ],
      child: Loaded<_Data>(
        key: ValueKey(_round),
        load: _load,
        builder: (context, d, reload) {
          final f = d.figures;
          return SingleChildScrollView(
            padding: pagePadding,
            child: LayoutBuilder(builder: (context, box) {
              final wide = box.maxWidth >= 760;
              // Two panels on one line, or one under the other.
              Widget pair(Widget? a, Widget? b, {int flexA = 1, int flexB = 1}) {
                final both = [?a, ?b];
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
                pair(_Today(f), _Waiting(d.notices), flexA: 3, flexB: 2),
                FigureStrip(minWidth: 140, figures: [
                  Figure(label: s.inventoryValue, value: money(f.inventoryValue)),
                  Figure(label: s.activeTrips, value: '${f.activeTrips}'),
                  Figure(label: s.navProducts, value: '${f.products}'),
                  Figure(label: s.navCustomers, value: '${f.customers}'),
                  Figure(label: s.representatives, value: '${f.representatives}'),
                  Figure(label: s.navStock, value: '${f.warehouses}'),
                ]),
                const SizedBox(height: Space.m),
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
                        : _Ranking(s.bestSellers, d.best!.rows, name: 0, value: 1, text: (v) => '$v'),
                    d.representatives == null
                        ? null
                        : _Ranking(s.repsThisMonth, d.representatives!.rows, name: 0, value: 2, text: money)),
                pair(_LowStock(f.lowStock), _Expiring(f.expiring)),
              ]);
            }),
          );
        },
      ),
    );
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
                  minTileHeight: Sizes.tableRow,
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
                  subtitle: Text([code(t.trip.number), ?t.route].join(' · ')),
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

/// The first five of a report, each with a bar against the first.
class _Ranking extends ConsumerWidget {
  const _Ranking(this.title, this.rows, {required this.name, required this.value, required this.text});
  final String title;
  final List<List<Object?>> rows;
  final int name, value;
  final String Function(int) text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final top = [
      for (final r in rows)
        if ((r[value] as int? ?? 0) > 0) (name: '${r[name]}', value: r[value]! as int)
    ].take(5).toList();
    return Panel(
      title: title,
      trailing: TextButton(
          onPressed: () => ref.read(placeProvider.notifier).open(DeskPlace.reports), child: Text(s.navReports)),
      child: top.isEmpty
          ? _Quiet(s.noSalesYet)
          : Column(children: [
              for (final r in top)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: MergeSemantics(
                    child: Column(children: [
                      Row(children: [
                        Expanded(child: Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
                        Text(text(r.value), style: context.type.titleSmall),
                      ]),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                          value: r.value / top.first.value, minHeight: 4, color: context.k.action),
                    ]),
                  ),
                ),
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
