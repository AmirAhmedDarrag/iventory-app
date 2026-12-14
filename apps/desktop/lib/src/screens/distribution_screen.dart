import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'excel_screen.dart';
import 'trip_page.dart';

class DistributionScreen extends StatelessWidget {
  const DistributionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TabbedPage(
        title: s.navDistribution,
        actions: const [
          ExcelButton({ExcelSheet.routes, ExcelSheet.trips, ExcelSheet.loads, ExcelSheet.prepared})
        ],
        tabs: [(s.trips, const _Trips()), (s.routes, const _Routes())]);
  }
}

class _Trips extends ConsumerStatefulWidget {
  const _Trips();

  @override
  ConsumerState<_Trips> createState() => _TripsState();
}

class _TripsState extends ConsumerState<_Trips> {
  var _all = false;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Loaded<List<TripSummary>>(
      load: () => ref.services.distribution.trips(),
      builder: (context, every, reload) {
        Future<void> create() async {
          final representatives = await ref.services.accounts.representatives();
          final warehouses = await ref.services.inventory.warehouses();
          final routes = await ref.services.distribution.routes();
          if (!context.mounted) return;
          final dialog = _TripDialog(
              representatives: representatives,
              warehouses: {for (final w in warehouses) w.id: w.name},
              routes: {for (final r in routes) r.id: r.name});
          if (await showForm(context, dialog)) reload();
        }

        bool done(TripSummary t) =>
            const [TripStatus.closed, TripStatus.cancelled].contains(TripStatus.parse(t.trip.status));
        final trips = [for (final t in every) if (_all || !done(t)) t];
        final add = FilledButton.icon(onPressed: create, icon: const Icon(Icons.add), label: Text(s.newTrip));
        return Padding(
          padding: pagePadding,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                  child: Segments<bool>(
                      value: _all,
                      options: {false: s.openTrips, true: s.allTrips},
                      onChanged: (v) => setState(() => _all = v))),
              add,
            ]),
            const SizedBox(height: Space.m),
            Expanded(
              child: LedgerTable<TripSummary>(
                rows: trips,
                empty: every.isEmpty
                    ? EmptyState(icon: Icons.local_shipping_outlined, message: s.noTrips, hint: s.noTripsHint)
                    : EmptyState(icon: Icons.local_shipping_outlined, message: s.noActiveTrips),
                onTap: (t) async {
                  await Navigator.push(
                      context, MaterialPageRoute<void>(builder: (_) => TripPage(tripId: t.trip.id)));
                  reload();
                },
                columns: [
                  Col(s.representative,
                      (context, t) => Text(t.representative, style: const TextStyle(fontWeight: FontWeight.w500)),
                      width: 170, flex: 2, sortBy: (t) => t.representative),
                  Col.text(s.number, (t) => code(t.trip.number), width: 130, sortBy: (t) => t.trip.number),
                  Col.text(s.date, (t) => code(t.trip.scheduledDate),
                      width: 120, sortBy: (t) => t.trip.scheduledDate),
                  Col.text(s.route, (t) => t.route ?? '', flex: 2, muted: true),
                  Col.text(s.warehouse, (t) => t.warehouse, muted: true),
                  Col(s.condition, (_, t) => tripBadge(s, TripStatus.parse(t.trip.status)),
                      width: 140, sortBy: (t) => TripStatus.parse(t.trip.status).index),
                ],
              ),
            ),
          ]),
        );
      },
    );
  }
}

class _TripDialog extends ConsumerStatefulWidget {
  const _TripDialog({required this.representatives, required this.warehouses, required this.routes});
  final List<RepresentativeAccount> representatives;
  final Map<String, String> warehouses;
  final Map<String, String> routes;

  @override
  ConsumerState<_TripDialog> createState() => _TripDialogState();
}

class _TripDialogState extends ConsumerState<_TripDialog> {
  String? _representative;
  late var _warehouse = widget.warehouses.keys.firstOrNull;
  String? _route;
  var _date = DateTime.now().toIso8601String().substring(0, 10);

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: s.newTrip,
      onSave: () async {
        if (_representative == null || _warehouse == null) {
          throw const RecordException(RecordError.required);
        }
        await ref.services.distribution.createTrip(ref.actor,
            representativeId: _representative!, warehouseId: _warehouse!, date: _date, routeId: _route);
      },
      children: [
        if (widget.representatives.isEmpty || widget.warehouses.isEmpty)
          NoticeBar(s.needRepAndWarehouse, tone: StatusTone.warning),
        Choice<String>(
            label: s.representative,
            value: _representative,
            options: {for (final r in widget.representatives) r.representative.id: r.user.displayName},
            onChanged: (v) => setState(() {
                  _representative = v;
                  // Start from the warehouse set in the representative's terms.
                  final own = widget.representatives
                      .where((r) => r.representative.id == v)
                      .firstOrNull
                      ?.representative
                      .warehouseId;
                  if (widget.warehouses.containsKey(own)) _warehouse = own;
                })),
        Choice<String>(
            label: s.warehouse,
            value: _warehouse,
            options: widget.warehouses,
            onChanged: (v) => _warehouse = v),
        Choice<String>(
            label: s.route,
            value: _route,
            options: widget.routes,
            noneLabel: s.none,
            onChanged: (v) => _route = v),
        OutlinedButton.icon(
          icon: const Icon(Icons.event),
          label: Text('${s.date}: \u2066$_date\u2069'),
          onPressed: () async {
            final now = DateTime.now();
            final picked = await showDatePicker(
                context: context,
                firstDate: DateTime(now.year - 1),
                lastDate: DateTime(now.year + 2),
                initialDate: DateTime.parse(_date));
            if (picked != null && mounted) setState(() => _date = picked.toIso8601String().substring(0, 10));
          },
        ),
      ],
    );
  }
}

class _Routes extends ConsumerWidget {
  const _Routes();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return Loaded<List<(SalesRoute, List<Customer>)>>(
      load: () async => [
        for (final route in await ref.services.distribution.routes())
          (route, await ref.services.distribution.routeCustomers(route.id))
      ],
      builder: (context, routes, reload) {
        Future<void> edit([(SalesRoute, List<Customer>)? route]) async {
          final customers = await ref.services.customers.list();
          if (!context.mounted) return;
          final dialog = _RouteDialog(
              route: route?.$1,
              initial: [for (final c in route?.$2 ?? const <Customer>[]) c.id],
              customers: {
                for (final c in route?.$2 ?? const <Customer>[]) c.id: c.name,
                for (final c in customers) c.customer.id: c.customer.name,
              });
          if (await showForm(context, dialog)) reload();
        }

        final add = FilledButton.icon(onPressed: edit, icon: const Icon(Icons.add), label: Text(s.addRoute));
        return Padding(
          padding: pagePadding,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Align(alignment: AlignmentDirectional.centerEnd, child: add),
            const SizedBox(height: Space.m),
            Expanded(
              child: LedgerTable<(SalesRoute, List<Customer>)>(
                rows: routes,
                empty: EmptyState(icon: Icons.route_outlined, message: s.noRoutes),
                onTap: edit,
                columns: [
                  Col(s.route, (context, r) => Text(r.$1.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                      width: 180, flex: 2, sortBy: (r) => r.$1.name),
                  Col.text(s.navCustomers, (r) => '${r.$2.length}',
                      width: 90, flex: 0, numeric: true, sortBy: (r) => r.$2.length),
                  Col.text(s.visitOrder, (r) => r.$2.map((c) => c.name).join('، '), width: 260, flex: 5, muted: true),
                ],
              ),
            ),
          ]),
        );
      },
    );
  }
}

class _RouteDialog extends ConsumerStatefulWidget {
  const _RouteDialog({this.route, required this.initial, required this.customers});
  final SalesRoute? route;
  final List<String> initial;
  final Map<String, String> customers;

  @override
  ConsumerState<_RouteDialog> createState() => _RouteDialogState();
}

class _RouteDialogState extends ConsumerState<_RouteDialog> {
  late final _name = TextEditingController(text: widget.route?.name);
  late final _order = [...widget.initial];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _move(int index, int by) => setState(() => _order.insert(index + by, _order.removeAt(index)));

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: widget.route == null ? s.addRoute : s.editRoute,
      width: 480,
      onSave: () => ref.services.distribution
          .saveRoute(ref.actor, name: _name.text, customerIds: _order, id: widget.route?.id),
      children: [
        field(_name, s.name),
        Text(s.visitOrder, style: context.type.titleSmall),
        for (final (i, id) in _order.indexed)
          Row(key: ValueKey(id), children: [
            Expanded(child: Text('${i + 1}. ${widget.customers[id]}')),
            IconButton(
                tooltip: s.moveUp, onPressed: i == 0 ? null : () => _move(i, -1), icon: const Icon(Icons.arrow_upward)),
            IconButton(
                tooltip: s.moveDown,
                onPressed: i == _order.length - 1 ? null : () => _move(i, 1),
                icon: const Icon(Icons.arrow_downward)),
            IconButton(
                tooltip: s.remove, onPressed: () => setState(() => _order.removeAt(i)), icon: const Icon(Icons.close)),
          ]),
        Choice<String>(
            label: s.addCustomerToRoute,
            value: null,
            options: {
              for (final MapEntry(key: id, value: name) in widget.customers.entries)
                if (!_order.contains(id)) id: name
            },
            onChanged: (id) {
              if (id != null) setState(() => _order.add(id));
            }),
      ],
    );
  }
}
