import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'desktop_database.dart';
import 'inventory.dart';
import 'records.dart';

enum TripStatus {
  planned('planned'),
  loading('loading'),
  inProgress('in_progress'),
  returned('returned'),
  closed('closed'),
  cancelled('cancelled');

  const TripStatus(this.code);
  final String code;
  static TripStatus parse(String code) => values.firstWhere((s) => s.code == code);

  /// The representative is committed to this trip.
  bool get isOpen => this == loading || this == inProgress || this == returned;
}

/// How the representative acknowledged receiving a load. Confirmation on the
/// phone arrives with synchronisation.
enum Confirmation {
  paperSignature('paper_signature'),
  adminOverride('admin_override');

  const Confirmation(this.code);
  final String code;
}

typedef TripSummary = ({Trip trip, String representative, String warehouse, String? route});

/// One product of a load, whatever batches it is drawn from.
typedef LoadLine = ({String productId, String productName, int requested, int loaded});

class Distribution extends Repository {
  Distribution(super.db, super.audit, this.inventory, {super.clock});

  final Inventory inventory;

  // Routes

  /// [customerIds] are in visit order.
  Future<String> saveRoute(Actor actor, {required String name, required List<String> customerIds, String? id}) =>
      change(actor, Permission.tripsManage, () async {
        final routeId = id ?? newId('route');
        final title = Repository.need(name, 'name');
        if (customerIds.toSet().length != customerIds.length) {
          throw const RecordException(RecordError.duplicate, 'customers');
        }
        await db
            .into(db.routes)
            .insertOnConflictUpdate(RoutesCompanion.insert(id: routeId, name: title, updatedAt: now));
        await (db.delete(db.routeCustomers)..where((r) => r.routeId.equals(routeId))).go();
        for (final (order, customerId) in customerIds.indexed) {
          await db.into(db.routeCustomers).insert(RouteCustomersCompanion.insert(
              routeId: routeId, customerId: customerId, visitOrder: order + 1));
        }
        await log(actor, id == null ? 'route.created' : 'route.updated', 'route', routeId);
        return routeId;
      });

  /// Deletes a route no trip was made on; otherwise archives it.
  Future<Removal> removeRoute(Actor actor, String id) => change(actor, Permission.tripsManage, () async {
        if (await deleteUnused(() async {
          await (db.delete(db.routeCustomers)..where((r) => r.routeId.equals(id))).go();
          await (db.delete(db.routes)..where((r) => r.id.equals(id))).go();
        })) {
          await log(actor, 'route.deleted', 'route', id);
          return Removal.deleted;
        }
        await _routeArchived(actor, id, true);
        return Removal.archived;
      });

  Future<void> restoreRoute(Actor actor, String id) =>
      change(actor, Permission.tripsManage, () => _routeArchived(actor, id, false));

  Future<void> _routeArchived(Actor actor, String id, bool archived) async {
    await (db.update(db.routes)..where((r) => r.id.equals(id)))
        .write(RoutesCompanion(archivedAt: Value(archived ? now : null), updatedAt: Value(now)));
    await log(actor, archived ? 'route.archived' : 'route.restored', 'route', id);
  }

  Future<List<SalesRoute>> routes({bool includeArchived = false}) => (db.select(db.routes)
        ..where((r) => includeArchived ? const Constant(true) : r.archivedAt.isNull())
        ..orderBy([(r) => OrderingTerm.asc(r.name)]))
      .get();

  Future<List<Customer>> routeCustomers(String routeId) => _ordered(
      'SELECT customer_id FROM route_customers WHERE route_id = ? ORDER BY visit_order', routeId);

  Future<List<Customer>> tripCustomers(String tripId) =>
      _ordered('SELECT customer_id FROM trip_customers WHERE trip_id = ? ORDER BY visit_order', tripId);

  Future<List<Customer>> _ordered(String sql, String id) async {
    final ids = [
      for (final r in await db.customSelect(sql, variables: [Variable.withString(id)]).get())
        r.read<String>('customer_id')
    ];
    final found = {
      for (final c in await (db.select(db.customers)..where((c) => c.id.isIn(ids))).get()) c.id: c
    };
    return [for (final customerId in ids) found[customerId]!];
  }

  // Trips

  /// [date] is yyyy-MM-dd. The route's customers are copied, so later changes to
  /// the route do not rewrite this trip.
  Future<String> createTrip(Actor actor,
          {required String representativeId,
          required String warehouseId,
          required String date,
          String? routeId}) =>
      change(actor, Permission.tripsManage, () async {
        if (DateTime.tryParse(date) == null) throw const RecordException(RecordError.invalid, 'date');
        final id = newId('trip');
        await db.into(db.trips).insert(TripsCompanion.insert(
            id: id,
            number: await nextNumber('trip', 'TRP'),
            representativeId: representativeId,
            warehouseId: warehouseId,
            routeId: Value(routeId),
            scheduledDate: date,
            status: TripStatus.planned.code,
            updatedAt: now));
        if (routeId != null) {
          for (final (order, customer) in (await routeCustomers(routeId)).indexed) {
            await db.into(db.tripCustomers).insert(
                TripCustomersCompanion.insert(tripId: id, customerId: customer.id, visitOrder: order + 1));
          }
        }
        await log(actor, 'trip.created', 'trip', id);
        return id;
      });

  /// Changes a trip nothing has been loaded for yet. A different route brings
  /// its customers; those with an invoice made out already stay on the round.
  Future<void> updateTrip(Actor actor, String tripId,
          {required String representativeId,
          required String warehouseId,
          required String date,
          String? routeId}) =>
      change(actor, Permission.tripsManage, () async {
        if (DateTime.tryParse(date) == null) throw const RecordException(RecordError.invalid, 'date');
        final trip = await _trip(tripId);
        if (TripStatus.parse(trip.status) != TripStatus.planned || await openOrder(tripId) != null) {
          throw const RecordException(RecordError.inUse, 'trip');
        }
        await (db.update(db.trips)..where((t) => t.id.equals(tripId))).write(TripsCompanion(
            representativeId: Value(representativeId),
            warehouseId: Value(warehouseId),
            routeId: Value(routeId),
            scheduledDate: Value(date),
            updatedAt: Value(now)));
        if (routeId != trip.routeId) {
          final invoiced = [
            for (final r in await db.customSelect(
                "SELECT DISTINCT customer_id FROM prepared_invoices WHERE trip_id = ? AND status = 'prepared'",
                variables: [Variable.withString(tripId)]).get())
              r.read<String>('customer_id')
          ];
          await (db.delete(db.tripCustomers)..where((t) => t.tripId.equals(tripId))).go();
          final round = {
            if (routeId != null)
              for (final c in await routeCustomers(routeId)) c.id,
            ...invoiced
          };
          for (final (order, customerId) in round.indexed) {
            await db.into(db.tripCustomers).insert(
                TripCustomersCompanion.insert(tripId: tripId, customerId: customerId, visitOrder: order + 1));
          }
        }
        await log(actor, 'trip.updated', 'trip', tripId);
      });

  Future<List<TripSummary>> trips({String? id}) async {
    final query = db.select(db.trips).join([
      innerJoin(db.representatives, db.representatives.id.equalsExp(db.trips.representativeId)),
      innerJoin(db.users, db.users.id.equalsExp(db.representatives.userId)),
      innerJoin(db.warehouses, db.warehouses.id.equalsExp(db.trips.warehouseId)),
      leftOuterJoin(db.routes, db.routes.id.equalsExp(db.trips.routeId)),
    ])
      ..orderBy([OrderingTerm.desc(db.trips.scheduledDate), OrderingTerm.desc(db.trips.number)]);
    if (id != null) query.where(db.trips.id.equals(id));
    return [
      for (final row in await query.get())
        (
          trip: row.readTable(db.trips),
          representative: row.readTable(db.users).displayName,
          warehouse: row.readTable(db.warehouses).name,
          route: row.readTableOrNull(db.routes)?.name,
        )
    ];
  }

  Future<Trip> _trip(String id) => (db.select(db.trips)..where((t) => t.id.equals(id))).getSingle();

  Future<void> _setStatus(Actor actor, Trip trip, TripStatus status) async {
    await (db.update(db.trips)..where((t) => t.id.equals(trip.id))).write(TripsCompanion(
        status: Value(status.code),
        openedAt: Value(trip.openedAt ?? (status.isOpen ? now : null)),
        closedAt: Value(status == TripStatus.closed ? now : null),
        updatedAt: Value(now)));
    await log(actor, 'trip.${status.code}', 'trip', trip.id);
  }

  // Loading

  /// The load being prepared for a trip, if any.
  Future<DispatchOrder?> openOrder(String tripId) => (db.select(db.dispatchOrders)
        ..where((o) => o.tripId.equals(tripId) & o.status.isIn(const ['reserved', 'loading', 'loaded'])))
      .getSingleOrNull();

  Future<List<DispatchOrder>> orders(String tripId) => (db.select(db.dispatchOrders)
        ..where((o) => o.tripId.equals(tripId))
        ..orderBy([(o) => OrderingTerm.asc(o.number)]))
      .get();

  /// Loads that changed hands on this trip, oldest first.
  Future<List<({String number, StockHandover handover})>> handovers(String tripId) async {
    final query = db.select(db.stockHandovers).join([
      innerJoin(db.dispatchOrders, db.dispatchOrders.id.equalsExp(db.stockHandovers.dispatchOrderId)),
    ])
      ..where(db.dispatchOrders.tripId.equals(tripId))
      ..orderBy([OrderingTerm.asc(db.stockHandovers.handedAt), OrderingTerm.asc(db.dispatchOrders.number)]);
    return [
      for (final row in await query.get())
        (number: row.readTable(db.dispatchOrders).number, handover: row.readTable(db.stockHandovers))
    ];
  }

  Future<List<DispatchOrderItem>> _items(String orderId, [String? productId]) {
    final query = db.select(db.dispatchOrderItems)..where((i) => i.dispatchOrderId.equals(orderId));
    if (productId != null) query.where((i) => i.productId.equals(productId));
    query.orderBy([(i) => OrderingTerm.asc(i.id)]);
    return query.get();
  }

  Future<List<LoadLine>> lines(String orderId) async {
    final rows = await db.customSelect(
      'SELECT i.product_id, p.name_ar, sum(i.requested_qty) AS requested, sum(i.loaded_qty) AS loaded '
      'FROM dispatch_order_items i JOIN products p ON p.id = i.product_id '
      'WHERE i.dispatch_order_id = ? GROUP BY i.product_id ORDER BY p.name_ar',
      variables: [Variable.withString(orderId)],
    ).get();
    return [
      for (final r in rows)
        (
          productId: r.read<String>('product_id'),
          productName: r.read<String>('name_ar'),
          requested: r.read<int>('requested'),
          loaded: r.read<int>('loaded'),
        )
    ];
  }

  /// Sets how much of a product to load, in base units, and holds that stock.
  /// Zero removes the line. Adding to a trip already on the road starts a new
  /// load order.
  Future<void> requestLoad(Actor actor,
          {required String tripId, required String productId, required int quantity}) =>
      change(actor, Permission.tripsManage, () async {
        Repository.atLeast(quantity, 0, 'quantity');
        final trip = await _trip(tripId);
        final status = TripStatus.parse(trip.status);
        if (status == TripStatus.returned || status == TripStatus.closed || status == TripStatus.cancelled) {
          throw const RecordException(RecordError.inUse, 'trip');
        }
        var order = await openOrder(tripId);
        if (order == null) {
          if (quantity == 0) return;
          final id = newId('load');
          await db.into(db.dispatchOrders).insert(DispatchOrdersCompanion.insert(
              id: id,
              number: await nextNumber('dispatch', 'DSP'),
              tripId: tripId,
              status: 'reserved',
              createdAt: now,
              updatedAt: now));
          order = await openOrder(tripId);
        }
        final orderId = order!.id;
        // Replaced as a whole, so what was already checked has to be checked again.
        await inventory.endReservations(actor, orderId, consumed: false, productId: productId);
        await (db.delete(db.dispatchOrderItems)
              ..where((i) => i.dispatchOrderId.equals(orderId) & i.productId.equals(productId)))
            .go();
        if (quantity > 0) {
          if (status == TripStatus.planned) {
            await _requireFree(trip);
            await _setStatus(actor, trip, TripStatus.loading);
          }
          final batches = await inventory.reserve(actor,
              warehouseId: trip.warehouseId, productId: productId, quantity: quantity, sourceId: orderId);
          for (final batch in batches) {
            await db.into(db.dispatchOrderItems).insert(DispatchOrderItemsCompanion.insert(
                id: newId(),
                dispatchOrderId: orderId,
                productId: productId,
                batchId: batch.batchId,
                requestedQty: batch.quantity));
          }
        }
        await log(actor, 'load.requested', 'dispatch_order', orderId,
            {'product': productId, 'quantity': quantity});
      });

  Future<void> _requireFree(Trip trip) async {
    final busy = await (db.select(db.trips)
          ..where((t) =>
              t.representativeId.equals(trip.representativeId) &
              t.id.equals(trip.id).not() &
              t.status.isIn([for (final s in TripStatus.values) if (s.isOpen) s.code])))
        .get();
    if (busy.isNotEmpty) throw const RecordException(RecordError.inUse, 'representative');
  }

  /// Records [quantity] base units of a product as physically loaded, on top of
  /// what is already loaded. Negative takes some off again.
  Future<void> load(Actor actor, {required String orderId, required String productId, required int quantity}) =>
      change(actor, Permission.tripsManage, () async {
        final items = await _items(orderId, productId);
        if (items.isEmpty) throw const RecordException(RecordError.notFound, 'product');
        final requested = items.fold(0, (sum, i) => sum + i.requestedQty);
        var total = items.fold(0, (sum, i) => sum + i.loadedQty) + quantity;
        if (total < 0 || total > requested) throw const RecordException(RecordError.invalid, 'quantity');
        // Fill the earliest-expiry batches first.
        for (final item in items) {
          final take = total < item.requestedQty ? total : item.requestedQty;
          await (db.update(db.dispatchOrderItems)..where((i) => i.id.equals(item.id)))
              .write(DispatchOrderItemsCompanion(loadedQty: Value(take)));
          total -= take;
        }
        await (db.update(db.dispatchOrders)..where((o) => o.id.equals(orderId)))
            .write(DispatchOrdersCompanion(status: const Value('loading'), updatedAt: Value(now)));
      });

  /// The unit a barcode is on, and the name of its product.
  Future<({ProductUnit unit, String product})> scanned(String barcode) async {
    final unit = await (db.select(db.productUnits)..where((u) => u.barcode.equals(barcode.trim())))
        .getSingleOrNull();
    if (unit == null) throw const RecordException(RecordError.notFound, 'barcode');
    final product = await (db.select(db.products)..where((p) => p.id.equals(unit.productId))).getSingle();
    return (unit: unit, product: product.nameAr);
  }

  /// One scan of a unit's barcode loads that unit. Returns the product's name.
  Future<String> scan(Actor actor, {required String orderId, required String barcode}) async {
    final (:unit, :product) = await scanned(barcode);
    await load(actor, orderId: orderId, productId: unit.productId, quantity: unit.factor);
    return product;
  }

  /// Passes what was loaded into the representative's custody. Anything short of
  /// the request needs an explanation and goes back on sale in the warehouse.
  Future<void> handOver(Actor actor,
          {required String orderId, required Confirmation confirmation, String? note, String? shortageNote}) =>
      change(actor, Permission.tripsManage, () async {
        final order = await (db.select(db.dispatchOrders)..where((o) => o.id.equals(orderId))).getSingle();
        if (order.status == 'handed_over' || order.status == 'cancelled') {
          throw const RecordException(RecordError.inUse, 'order');
        }
        final trip = await _trip(order.tripId);
        final items = await _items(orderId);
        if (items.every((i) => i.loadedQty == 0)) throw const RecordException(RecordError.required, 'loaded');
        final short = items.where((i) => i.loadedQty < i.requestedQty).toList();
        if (short.isNotEmpty) {
          final why = Repository.need(shortageNote, 'shortage');
          for (final item in short) {
            await (db.update(db.dispatchOrderItems)..where((i) => i.id.equals(item.id)))
                .write(DispatchOrderItemsCompanion(discrepancyNote: Value(why)));
          }
        }
        if (confirmation == Confirmation.adminOverride) Repository.need(note, 'reason');

        // Release the hold first, so the goods it holds can move.
        await inventory.endReservations(actor, orderId, consumed: true);
        for (final item in items.where((i) => i.loadedQty > 0)) {
          await inventory.handOver(actor,
              warehouseId: trip.warehouseId,
              representativeId: trip.representativeId,
              productId: item.productId,
              batchId: item.batchId,
              quantity: item.loadedQty,
              sourceId: order.number);
        }
        await db.into(db.stockHandovers).insert(StockHandoversCompanion.insert(
            id: newId(),
            dispatchOrderId: orderId,
            handedBy: actor.userId,
            representativeId: trip.representativeId,
            confirmation: confirmation.code,
            confirmationNote: Value(Repository.optional(note)),
            handedAt: now));
        await (db.update(db.dispatchOrders)..where((o) => o.id.equals(orderId)))
            .write(DispatchOrdersCompanion(status: const Value('handed_over'), updatedAt: Value(now)));
        if (TripStatus.parse(trip.status) != TripStatus.inProgress) {
          await _setStatus(actor, trip, TripStatus.inProgress);
        }
        await log(actor, 'load.handed_over', 'dispatch_order', orderId, {'short': short.isNotEmpty});
      });

  // Ending

  Future<void> cancelTrip(Actor actor, String tripId) => change(actor, Permission.tripsManage, () async {
        final trip = await _trip(tripId);
        final status = TripStatus.parse(trip.status);
        // Once goods left the warehouse the trip has to be returned and closed.
        if (status != TripStatus.planned && status != TripStatus.loading) {
          throw const RecordException(RecordError.inUse, 'trip');
        }
        await _dropOpenOrder(actor, tripId);
        await _setStatus(actor, trip, TripStatus.cancelled);
      });

  Future<void> _dropOpenOrder(Actor actor, String tripId) async {
    final order = await openOrder(tripId);
    if (order == null) return;
    await inventory.endReservations(actor, order.id, consumed: false);
    await (db.update(db.dispatchOrders)..where((o) => o.id.equals(order.id)))
        .write(DispatchOrdersCompanion(status: const Value('cancelled'), updatedAt: Value(now)));
  }

  /// The representative is back. An unfinished load is given up.
  Future<void> markReturned(Actor actor, String tripId) => change(actor, Permission.tripsManage, () async {
        final trip = await _trip(tripId);
        if (TripStatus.parse(trip.status) != TripStatus.inProgress) {
          throw const RecordException(RecordError.inUse, 'trip');
        }
        await _dropOpenOrder(actor, tripId);
        await _setStatus(actor, trip, TripStatus.returned);
      });

  /// Takes goods back from the representative into the trip's warehouse.
  Future<void> takeBack(Actor actor,
          {required String tripId, required String productId, required String batchId, required int quantity}) =>
      change(actor, Permission.tripsManage, () async {
        final trip = await _trip(tripId);
        if (TripStatus.parse(trip.status) != TripStatus.returned) {
          throw const RecordException(RecordError.inUse, 'trip');
        }
        await inventory.takeBack(actor,
            warehouseId: trip.warehouseId,
            representativeId: trip.representativeId,
            productId: productId,
            batchId: batchId,
            quantity: quantity,
            sourceId: trip.number);
        await log(actor, 'trip.stock_returned', 'trip', tripId, {'product': productId, 'quantity': quantity});
      });

  /// Goods not taken back stay in the representative's custody, on the books.
  /// Settling the money and the differences will be required here once the
  /// settlement exists.
  /// Closes a trip that leaves nothing to account for. Otherwise it is closed
  /// by its settlement.
  Future<void> closeTrip(Actor actor, String tripId) => change(actor, Permission.tripsManage, () async {
        final trip = await _trip(tripId);
        if (TripStatus.parse(trip.status) != TripStatus.returned) {
          throw const RecordException(RecordError.inUse, 'trip');
        }
        final open = await db.customSelect(
            'SELECT (SELECT ifnull(sum(qty), 0) FROM representative_stock WHERE representative_id = ?1) '
            '+ (SELECT count(*) FROM cash_transactions t JOIN cashboxes c ON c.id = t.cashbox_id '
            'WHERE c.representative_id = ?1 GROUP BY c.id HAVING sum(t.amount) <> 0) '
            "+ (SELECT count(*) FROM sync_operations WHERE representative_id = ?1 AND type <> 'visit' "
            "AND type <> 'load_confirmation' AND type <> 'clarification_reply' AND state IN ('received','under_review','clarification','flagged','conflict')) AS n",
            variables: [Variable.withString(trip.representativeId)]).getSingle();
        if ((open.read<int?>('n') ?? 0) != 0) throw const RecordException(RecordError.inUse, 'settlement');
        await _setStatus(actor, trip, TripStatus.closed);
      });
}
