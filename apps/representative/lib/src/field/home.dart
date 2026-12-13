import 'package:flutter/material.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../rep_controller.dart';
import '../screens.dart';
import 'common.dart';
import 'customers.dart';
import 'forms.dart';
import 'receipt.dart';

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
    return Scaffold(
      appBar: AppBar(
        title: Text(c.displayName),
        actions: const [AppearanceButton(), LanguageButton()],
      ),
      body: SafeArea(
        child: IndexedStack(index: _tab, children: [
          _Today(c),
          CustomersTab(c),
          _Stock(c),
          _Records(c),
        ]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.today_outlined), label: s.navToday),
          NavigationDestination(icon: const Icon(Icons.storefront_outlined), label: s.navCustomers),
          NavigationDestination(icon: const Icon(Icons.inventory_2_outlined), label: s.navMyStock),
          NavigationDestination(icon: const Icon(Icons.receipt_long_outlined), label: s.navRecords),
        ],
      ),
    );
  }
}

class _Today extends StatefulWidget {
  const _Today(this.controller);
  final RepController controller;

  @override
  State<_Today> createState() => _TodayState();
}

class _TodayState extends State<_Today> with Busy {
  String? _done;

  Future<void> _sync() => run(() async {
        final s = Strings.of(context);
        setState(() => _done = null);
        final outcome = await widget.controller.sync();
        if (outcome == SyncOutcome.needsPassword) {
          widget.controller.signOut();
          return;
        }
        if (mounted) setState(() => _done = outcome == SyncOutcome.suspended ? s.suspendedDevice : s.synced);
      });

  Widget _figure(String label, String value) => Card(
        child: Padding(
          padding: const EdgeInsets.all(Space.m),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
          ]),
        ),
      );

  Widget _target(String label, int done, int target) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: ${money(done)} / ${money(target)}'),
          const SizedBox(height: Space.xs),
          LinearProgressIndicator(value: target == 0 ? 0 : (done / target).clamp(0, 1).toDouble()),
          const SizedBox(height: Space.s),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = widget.controller;
    return Live<DayFigures>(c, load: c.field.today, builder: (context, day) {
      final figures = [
        _figure(s.salesToday, money(day.sales)),
        _figure(s.cashToday, money(day.collections)),
        _figure(s.returnsToday, money(day.returns)),
        _figure(s.expensesToday, money(day.expenses)),
        _figure(s.visitedOf, ltr('${day.visited} / ${day.customers}')),
        _figure(s.stockPieces, '${day.stockPieces}'),
      ];
      return ListView(padding: const EdgeInsets.all(Space.m), children: [
        Wrap(spacing: Space.m, runSpacing: Space.s, children: [
          StatusBadge(
              label: c.connected ? s.connected : s.offline,
              tone: c.connected ? StatusTone.success : StatusTone.neutral),
          if (day.pending > 0) StatusBadge(label: '${s.pendingSync}: ${day.pending}', tone: StatusTone.warning),
        ]),
        const SizedBox(height: Space.s),
        Text(ltr('${c.representativeCode} · ${c.deviceCode}')),
        Text(day.downloadedAt == null
            ? s.neverDownloaded
            : '${s.lastDownload}: ${dateTime(day.downloadedAt!)}'),
        Text(day.trip == null ? s.noTrip : '${s.currentTrip}: ${ltr(day.trip!.number)}'),
        if (c.clockIsWrong) StatusBadge(label: s.clockWrong, tone: StatusTone.danger),
        _Loads(c),
        const SizedBox(height: Space.m),
        for (var i = 0; i < figures.length; i += 2)
          Row(children: [Expanded(child: figures[i]), Expanded(child: figures[i + 1])]),
        const SizedBox(height: Space.s),
        if (day.salesTarget != null) _target(s.salesTarget, day.monthSales, day.salesTarget!),
        if (day.collectionTarget != null) _target(s.collectionTarget, day.monthCollections, day.collectionTarget!),
        ErrorText(error),
        if (_done != null) StatusBadge(label: _done!, tone: StatusTone.success),
        const SizedBox(height: Space.s),
        FilledButton.icon(
            onPressed: busy ? null : _sync, icon: const Icon(Icons.sync), label: Text(s.syncNow)),
        const SizedBox(height: Space.s),
        OutlinedButton.icon(
            onPressed: () async {
              if (await push<Object>(context, ExpenseForm(c)) != null) c.changed();
            },
            icon: const Icon(Icons.payments_outlined),
            label: Text(s.newExpense)),
        const SizedBox(height: Space.s),
        if (day.trip != null)
          OutlinedButton.icon(
              onPressed: () async {
                if (await push<Object>(context, SettlementForm(c)) != null) {
                  c.changed();
                  if (mounted) setState(() => _done = s.settlementSent);
                }
              },
              icon: const Icon(Icons.task_alt),
              label: Text(s.sendSettlement)),
        const SizedBox(height: Space.s),
        TextButton(onPressed: c.signOut, child: Text(s.signOut)),
      ]);
    });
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
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.local_shipping_outlined),
                    title: Text(s.loadToConfirm),
                    subtitle: Text(ltr(load.number)),
                    onTap: () async {
                      if (await push<Object>(context, ConfirmLoadForm(controller, load)) != null) {
                        controller.changed();
                      }
                    },
                  ),
                ),
            ]));
  }
}

class _Stock extends StatelessWidget {
  const _Stock(this.controller);
  final RepController controller;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Live<List<StockLine>>(controller, load: controller.field.stock, builder: (context, lines) {
      if (lines.isEmpty) return EmptyState(icon: Icons.inventory_2_outlined, message: s.noStock);
      return ListView(padding: const EdgeInsets.all(Space.m), children: [
        for (final line in lines)
          Card(
            child: ListTile(
              title: Text(line.name),
              subtitle: Text([
                '${s.receivedStock} ${line.received}',
                '${s.soldStock} ${line.sold}',
                '${s.returnedStock} ${line.returned}',
                if (line.quarantine > 0) '${s.underInspection} ${line.quarantine}',
                if (line.damaged > 0) '${s.damagedStock} ${line.damaged}',
              ].join(' · ')),
              trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('${line.sellable}', style: Theme.of(context).textTheme.titleLarge),
                Text(s.sellableStock),
              ]),
              onTap: () => push<void>(context, _Movements(controller, line)),
            ),
          ),
      ]);
    });
  }
}

class _Movements extends StatelessWidget {
  const _Movements(this.controller, this.line);
  final RepController controller;
  final StockLine line;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    String name(String type) => switch (type) {
          'handover' => s.moveHandover,
          'sale' => s.moveSale,
          'customer_return' => s.moveReturn,
          'return_to_warehouse' => s.moveBack,
          _ => type,
        };
    return Scaffold(
      appBar: AppBar(title: Text(line.name)),
      body: Live<List<LocalInventoryMovement>>(controller, load: () => controller.field.movements(line.productId),
          builder: (context, movements) => ListView(children: [
                for (final m in movements)
                  ListTile(
                    title: Text(name(m.type)),
                    subtitle: Text(dateTime(m.occurredAt)),
                    trailing: Text(ltr('${m.qtyDelta > 0 ? '+' : ''}${m.qtyDelta}'),
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
              ])),
    );
  }
}

class ActivityTile extends StatelessWidget {
  const ActivityTile(this.controller, this.activity, {super.key});
  final RepController controller;
  final Activity activity;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final (label, icon) = switch (activity.kind) {
      'invoice' => (s.invoiceWord, Icons.receipt_long_outlined),
      'collection' => (s.collection, Icons.payments_outlined),
      'return' => (s.returnWord, Icons.assignment_return_outlined),
      'settlement' => (s.sendSettlement, Icons.task_alt),
      _ => (s.expenseWord, Icons.local_gas_station_outlined),
    };
    final asked = activity.state == 'clarification';
    return ListTile(
      leading: Icon(icon),
      title: Text([label, if (activity.customer.isNotEmpty) activity.customer].join(' · ')),
      subtitle: Text([
        ltr(activity.number),
        dateTime(activity.at),
        switch (activity.state) {
          'received' => s.received2,
          'conflict' => s.conflictState,
          'approved' => s.posted,
          'rejected' => s.rejected,
          'clarification' => s.stateClarification,
          'flagged' => s.stateFlagged,
          'failed' => s.failedState,
          _ => s.pendingSync,
        },
        if (asked) '${s.officeAsks}: ${activity.reason ?? ''} — ${s.replyWord}',
        if (activity.state == 'rejected' && activity.reason != null) activity.reason!,
      ].join(' · ')),
      trailing: Text(money(activity.amount), style: Theme.of(context).textTheme.titleMedium),
      onTap: asked
          ? () async {
              if (await push<Object>(context, ReplyForm(controller, activity)) != null) controller.changed();
            }
          : switch (activity.kind) {
              'invoice' => () => push<void>(context, ReceiptScreen(controller, activity.id)),
              'collection' || 'return' => () => push<void>(context, DocumentScreen(controller, activity)),
              _ => null,
            },
    );
  }
}

class _Records extends StatelessWidget {
  const _Records(this.controller);
  final RepController controller;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Live<List<Activity>>(controller, load: controller.field.activity, builder: (context, records) {
      if (records.isEmpty) return EmptyState(icon: Icons.receipt_long_outlined, message: s.noRecords);
      return ListView(padding: const EdgeInsets.all(Space.s), children: [
        Padding(padding: const EdgeInsets.all(Space.s), child: Text(s.syncLater)),
        for (final record in records) ActivityTile(controller, record),
      ]);
    });
  }
}
