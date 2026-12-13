import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'other_screens.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final theme = Theme.of(context);
    return Loaded<DashboardFigures>(
      load: () => ref.services.dashboard.load(),
      builder: (context, d, reload) {
        Widget figure(String label, String value) => SizedBox(
              width: 220,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(Space.m),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(label, style: theme.textTheme.labelLarge),
                    const SizedBox(height: Space.s),
                    Text(value, style: theme.textTheme.headlineSmall),
                  ]),
                ),
              ),
            );
        Widget list(String title, List<Widget> rows) => Card(
              child: Padding(
                padding: const EdgeInsets.all(Space.m),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: Space.s),
                  if (rows.isEmpty) Text(s.nothingHere),
                  ...rows,
                ]),
              ),
            );
        return ListView(padding: const EdgeInsets.all(Space.l), children: [
          const ServerCard(),
          const SizedBox(height: Space.m),
          Wrap(spacing: Space.s, runSpacing: Space.s, children: [
            figure(s.inventoryValue, money(d.inventoryValue)),
            figure(s.todaySales, money(d.todaySales)),
            figure(s.monthSales, money(d.monthSales)),
            figure(s.todayCollections, money(d.todayCollections)),
            figure(s.navProducts, '${d.products}'),
            figure(s.navStock, '${d.warehouses}'),
            figure(s.navCustomers, '${d.customers}'),
            figure(s.representatives, '${d.representatives}'),
            figure(s.pendingApprovals, '${d.pendingApprovals}'),
            figure(s.activeTrips, '${d.activeTrips}'),
          ]),
          const SizedBox(height: Space.m),
          list(s.lowStock, [
            for (final l in d.lowStock.take(20))
              Row(children: [
                Expanded(child: Text(l.productName)),
                StatusBadge(label: '\u2066${l.quantity} / ${l.minimum}\u2069', tone: StatusTone.warning),
              ]),
          ]),
          const SizedBox(height: Space.s),
          list(s.expiringSoon, [
            for (final e in d.expiring.take(20))
              Row(children: [
                Expanded(child: Text('${e.productName} · \u2066${e.batchNo}\u2069 · ${e.quantity}')),
                StatusBadge(label: '\u2066${e.expiryDate}\u2069', tone: StatusTone.warning),
              ]),
          ]),
        ]);
      },
    );
  }
}
