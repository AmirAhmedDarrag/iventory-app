import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../account.dart';
import '../rep_controller.dart';
import '../screens.dart';
import 'common.dart';
import 'customers.dart';
import 'forms.dart';
import 'records.dart';
import 'stock.dart';

/// The signed-in application: four places, with the day first.
class HomeScreen extends StatefulWidget {
  const HomeScreen(this.controller, {super.key});
  final RepController controller;

  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> {
  var _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = widget.controller;
    final k = context.k;
    return Scaffold(
      appBar: _tab == 0
          ? AppBar(
              backgroundColor: k.panel,
              surfaceTintColor: Colors.transparent,
              shape: const Border(),
              systemOverlayStyle: SystemUiOverlayStyle.light,
              centerTitle: false,
              title: Wordmark(height: 28, color: k.onPanel),
              actions: [AccountButton(c, color: k.onPanel)],
            )
          : AppBar(
              title: Text(switch (_tab) { 1 => s.navCustomers, 2 => s.navMyStock, _ => s.navRecords }),
              actions: [AccountButton(c)],
            ),
      body: Column(children: [
        if (c.isDemo) _DemoBar(c),
        Expanded(
          child: IndexedStack(index: _tab, children: [
            _Today(c),
            CustomersTab(c),
            StockTab(c),
            RecordsTab(c),
          ]),
        ),
      ]),
      bottomNavigationBar: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(border: Border(top: BorderSide(color: k.rule))),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: [
            NavigationDestination(
                icon: const Icon(Icons.today_outlined), selectedIcon: const Icon(Icons.today), label: s.navToday),
            NavigationDestination(
                icon: const Icon(Icons.storefront_outlined),
                selectedIcon: const Icon(Icons.storefront),
                label: s.navCustomers),
            NavigationDestination(
                icon: const Icon(Icons.inventory_2_outlined),
                selectedIcon: const Icon(Icons.inventory_2),
                label: s.navMyStock),
            NavigationDestination(
                icon: const Icon(Icons.receipt_long_outlined),
                selectedIcon: const Icon(Icons.receipt_long),
                label: s.navRecords),
          ],
        ),
      ),
    );
  }
}

/// Says on every place that none of this is real, and is the way out.
class _DemoBar extends StatelessWidget {
  const _DemoBar(this.controller);
  final RepController controller;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final tint = StatusTone.warning.of(context.k);
    return Material(
      color: tint.ground,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: Space.m, end: Space.xs),
        child: Row(children: [
          Expanded(child: Text(s.demoBar, style: context.type.labelMedium!.copyWith(color: tint.ink))),
          TextButton(
              style: TextButton.styleFrom(foregroundColor: tint.ink),
              onPressed: controller.signOut,
              child: Text(s.demoLeave)),
        ]),
      ),
    );
  }
}

enum _Done { synced, suspended, settled }

typedef _Day = ({DayFigures figures, FieldCustomer? next});

class _Today extends StatefulWidget {
  const _Today(this.controller);
  final RepController controller;

  @override
  State<_Today> createState() => _TodayState();
}

class _TodayState extends State<_Today> with Busy {
  /// Kept as what happened, not as words, so it follows the language.
  _Done? _done;

  Future<_Day> _load() async {
    final field = widget.controller.field;
    return (
      figures: await field.today(),
      next: (await field.customers()).where((c) => c.visitOrder != null && !c.visited).firstOrNull,
    );
  }

  Future<void> _sync() => run(() async {
        setState(() => _done = null);
        final outcome = await widget.controller.sync();
        if (outcome == SyncOutcome.needsPassword) {
          widget.controller.signOut();
          return;
        }
        if (mounted) setState(() => _done = outcome == SyncOutcome.suspended ? _Done.suspended : _Done.synced);
      });

  Widget _target(String label, int done, int target) => Padding(
        padding: const EdgeInsets.only(bottom: Space.sm),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: Space.s, alignment: WrapAlignment.spaceBetween, children: [
            Text(label, style: context.type.labelMedium),
            Text('${money(done)} / ${money(target)}',
                style: context.type.labelMedium!.copyWith(color: context.k.text)),
          ]),
          const SizedBox(height: 6),
          LinearProgressIndicator(
              value: target == 0 ? 0 : (done / target).clamp(0, 1).toDouble(),
              color: done >= target ? context.k.good.ink : null),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = widget.controller;
    return Live<_Day>(c, load: _load, builder: (context, data) {
      final day = data.figures;
      return RefreshIndicator(
        onRefresh: _sync,
        child: ListView(children: [
          _Round(day, data.next, onOpen: (customer) => push<void>(context, CustomerPage(c, customer.customer.id))),
          Padding(
            padding: const EdgeInsets.all(Space.m),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (c.clockIsWrong) ...[
                NoticeBar(s.clockWrong, tone: StatusTone.danger),
                const SizedBox(height: Space.sm),
              ],
              _Loads(c),
              _SyncPanel(
                  connected: c.connected,
                  pending: day.pending,
                  downloadedAt: day.downloadedAt,
                  busy: busy,
                  error: error,
                  done: _done,
                  onSync: _sync),
              const SizedBox(height: Space.m),
              Text(s.dayWord, style: context.type.titleMedium),
              const SizedBox(height: Space.s),
              FigureStrip(minWidth: 150, figures: [
                Figure(label: s.salesToday, value: money(day.sales)),
                Figure(label: s.cashToday, value: money(day.collections)),
                Figure(label: s.returnsToday, value: money(day.returns)),
                Figure(label: s.expensesToday, value: money(day.expenses)),
              ]),
              if (day.salesTarget != null || day.collectionTarget != null) ...[
                const SizedBox(height: Space.m),
                if (day.salesTarget != null) _target(s.salesTarget, day.monthSales, day.salesTarget!),
                if (day.collectionTarget != null)
                  _target(s.collectionTarget, day.monthCollections, day.collectionTarget!),
              ],
              const SizedBox(height: Space.sm),
              OutlinedButton.icon(
                  onPressed: () async {
                    if (await push<Object>(context, ExpenseForm(c)) != null) c.changed();
                  },
                  icon: const Icon(Icons.local_gas_station_outlined),
                  label: Text(s.newExpense)),
              if (day.trip != null) ...[
                const SizedBox(height: Space.s),
                OutlinedButton.icon(
                    onPressed: () async {
                      if (await push<Object>(context, SettlementForm(c)) != null) {
                        c.changed();
                        if (mounted) setState(() => _done = _Done.settled);
                      }
                    },
                    icon: const Icon(Icons.task_alt),
                    label: Text(s.sendSettlement)),
              ],
            ]),
          ),
        ]),
      );
    });
  }
}

/// The trip at the top of the day: how far the round has come and who is next.
class _Round extends StatelessWidget {
  const _Round(this.day, this.next, {required this.onOpen});
  final DayFigures day;
  final FieldCustomer? next;
  final ValueChanged<FieldCustomer> onOpen;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final k = context.k;
    final muted = context.type.bodyMedium!.copyWith(color: k.onPanelMuted);
    final trip = day.trip;
    return DecoratedBox(
      decoration: BoxDecoration(
          color: k.panel,
          borderRadius: const BorderRadiusDirectional.only(bottomEnd: Radius.circular(Radii.bowl))),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, Space.l),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (trip == null)
            Text(day.downloadedAt == null ? s.neverDownloaded : s.noTrip,
                style: context.type.titleMedium!.copyWith(color: k.onPanel))
          else ...[
            Row(children: [
              Expanded(child: Text('${s.currentTrip} ${ltr(trip.number)}', style: muted)),
              Text('${s.visitedOf} ${ltr('${day.visited} / ${day.customers}')}',
                  style: muted.copyWith(color: k.onPanel, fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: Space.s),
            LinearProgressIndicator(
                value: day.customers == 0 ? 0 : (day.visited / day.customers).clamp(0, 1).toDouble(),
                minHeight: 6,
                color: Palette.mango,
                backgroundColor: k.panelRule),
            const SizedBox(height: Space.m),
            if (next case final customer?) ...[
              Text(s.nextCustomer, style: muted),
              Text(customer.customer.name,
                  style: context.type.headlineSmall!.copyWith(color: k.onPanel), maxLines: 2),
              if (customer.customer.address != null) Text(customer.customer.address!, style: muted),
              if (customer.hasInvoice)
                Text(s.officeInvoiceReady,
                    style: context.type.bodyMedium!.copyWith(color: Palette.mango, fontWeight: FontWeight.w600)),
              const SizedBox(height: Space.sm),
              FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: Palette.mango, foregroundColor: Palette.ink),
                  onPressed: () => onOpen(customer),
                  child: Text(s.startVisit)),
            ] else if (day.customers > 0)
              Row(children: [
                const Icon(Icons.check_circle, color: Palette.mango),
                const SizedBox(width: Space.s),
                Expanded(
                    child: Text(s.allVisited, style: context.type.titleMedium!.copyWith(color: k.onPanel))),
              ]),
          ],
        ]),
      ),
    );
  }
}

/// Whether the warehouse has everything, and the way to make it so.
class _SyncPanel extends StatelessWidget {
  const _SyncPanel(
      {required this.connected,
      required this.pending,
      required this.downloadedAt,
      required this.busy,
      required this.error,
      required this.done,
      required this.onSync});
  final bool connected, busy;
  final int pending;
  final int? downloadedAt;
  final String? error;
  final _Done? done;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 6, runSpacing: 6, children: [
                StatusBadge(
                    label: connected ? s.connected : s.offline,
                    tone: connected ? StatusTone.success : StatusTone.neutral),
                if (pending > 0) StatusBadge(label: '${s.pendingSync}: $pending', tone: StatusTone.warning),
              ]),
              const SizedBox(height: 6),
              Text(pending == 0 && downloadedAt != null ? s.allSynced : s.syncLater, style: context.type.bodySmall),
              if (downloadedAt != null)
                Text('${s.lastDownload}: ${dateTime(downloadedAt!)}', style: context.type.bodySmall),
            ]),
          ),
          const SizedBox(width: Space.sm),
          OutlinedButton.icon(
              onPressed: busy ? null : onSync, icon: const Icon(Icons.sync), label: Text(s.syncNow)),
        ]),
        if (busy) ...[const SizedBox(height: Space.s), const LinearProgressIndicator()],
        if (error != null) ...[const SizedBox(height: Space.s), ErrorText(error)],
        if (done != null && !busy) ...[
          const SizedBox(height: Space.s),
          NoticeBar(
              switch (done!) {
                _Done.synced => s.synced,
                _Done.suspended => s.suspendedDevice,
                _Done.settled => s.settlementSent,
              },
              tone: done == _Done.suspended ? StatusTone.warning : StatusTone.success),
        ],
      ]),
    );
  }
}

/// Loads the warehouse handed over that this phone has not confirmed.
class _Loads extends StatelessWidget {
  const _Loads(this.controller);
  final RepController controller;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Live<List<LocalDispatchOrder>>(controller, load: controller.field.unconfirmedLoads,
        builder: (context, loads) => Column(children: [
              for (final load in loads)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm),
                  child: Material(
                    color: context.k.warn.ground,
                    borderRadius: BorderRadius.circular(Radii.card),
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      iconColor: context.k.warn.ink,
                      textColor: context.k.warn.ink,
                      leading: const Icon(Icons.local_shipping_outlined),
                      title: Text(s.loadToConfirm),
                      subtitle: Text(ltr(load.number)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () async {
                        if (await push<Object>(context, ConfirmLoadForm(controller, load)) != null) {
                          controller.changed();
                        }
                      },
                    ),
                  ),
                ),
            ]));
  }
}
