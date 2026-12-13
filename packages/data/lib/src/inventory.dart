import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'catalog.dart';
import 'desktop_database.dart';
import 'records.dart';

enum Bucket { sellable, damaged, expired, quarantine }

class ReceiptLine {
  const ReceiptLine(
      {required this.productId, required this.quantity, required this.unitCost, this.batchNo, this.expiryDate});
  final String productId;

  /// In base units.
  final int quantity;

  /// Piasters * 10000 per base unit.
  final int unitCost;
  final String? batchNo;

  /// yyyy-MM-dd.
  final String? expiryDate;
}

typedef StockRow = ({
  String productId,
  String productName,
  String sku,
  String batchId,
  String batchNo,
  String? expiryDate,
  Bucket bucket,
  int quantity,
  int reserved,
});

typedef CountLine = ({StockCountItem item, String productName, String batchNo});

/// The only code that changes stock. Every change is a movement between two
/// accounts; balances follow through database triggers.
/// One side of a movement.
typedef StockPlace = ({
  String kind,
  Bucket? bucket,
  String? warehouseId,
  String? representativeId,
  String? customerId,
});

StockPlace warehousePlace(String id, [Bucket bucket = Bucket.sellable]) =>
    (kind: 'warehouse', bucket: bucket, warehouseId: id, representativeId: null, customerId: null);
StockPlace representativePlace(String id, [Bucket bucket = Bucket.sellable]) =>
    (kind: 'representative', bucket: bucket, warehouseId: null, representativeId: id, customerId: null);
StockPlace customerPlace(String id) =>
    (kind: 'customer', bucket: null, warehouseId: null, representativeId: null, customerId: id);

/// Goods written off, and the other side of a count that found more.
const StockPlace lossPlace =
    (kind: 'loss', bucket: null, warehouseId: null, representativeId: null, customerId: null);
const StockPlace adjustmentPlace =
    (kind: 'adjustment', bucket: null, warehouseId: null, representativeId: null, customerId: null);

class Inventory extends Repository {
  Inventory(super.db, super.audit, this.catalog, {super.clock});

  final Catalog catalog;

  // Warehouses and suppliers

  Future<String> saveWarehouse(Actor actor, {required String code, required String name, String? address}) =>
      change(actor, Permission.inventoryManage, () async {
        final normalized = Repository.need(code, 'code').toUpperCase();
        final taken =
            await (db.select(db.warehouses)..where((w) => w.code.equals(normalized))).getSingleOrNull();
        if (taken != null) throw const RecordException(RecordError.duplicate, 'code');
        final id = newId();
        await db.into(db.warehouses).insert(WarehousesCompanion.insert(
            id: id,
            code: normalized,
            name: Repository.need(name, 'name'),
            address: Value(Repository.optional(address)),
            updatedAt: now));
        await log(actor, 'warehouse.created', 'warehouse', id);
        return id;
      });

  Future<List<Warehouse>> warehouses() => (db.select(db.warehouses)
        ..where((w) => w.archivedAt.isNull())
        ..orderBy([(w) => OrderingTerm.asc(w.code)]))
      .get();

  Future<String> saveSupplier(Actor actor, {required String name, String? phone}) =>
      change(actor, Permission.inventoryManage, () async {
        final id = newId();
        await db.into(db.suppliers).insert(SuppliersCompanion.insert(
            id: id,
            name: Repository.need(name, 'name'),
            phone: Value(Repository.optional(phone)),
            updatedAt: now));
        await log(actor, 'supplier.created', 'supplier', id);
        return id;
      });

  Future<List<Supplier>> suppliers() => (db.select(db.suppliers)
        ..where((x) => x.archivedAt.isNull())
        ..orderBy([(x) => OrderingTerm.asc(x.name)]))
      .get();

  // Movements

  Future<String> _account(String kind, Bucket? bucket,
      {String? warehouseId, String? supplierId, String? representativeId, String? customerId}) async {
    final bucketName = bucket?.name ?? 'external';
    final query = db.select(db.stockAccounts)
      ..where((a) =>
          a.kind.equals(kind) &
          a.bucket.equals(bucketName) &
          (warehouseId == null ? a.warehouseId.isNull() : a.warehouseId.equals(warehouseId)) &
          (supplierId == null ? a.supplierId.isNull() : a.supplierId.equals(supplierId)) &
          (representativeId == null ? a.representativeId.isNull() : a.representativeId.equals(representativeId)) &
          (customerId == null ? a.customerId.isNull() : a.customerId.equals(customerId)) &
          a.locationId.isNull());
    final found = await query.getSingleOrNull();
    if (found != null) return found.id;
    final id = newId();
    await db.into(db.stockAccounts).insert(StockAccountsCompanion.insert(
        id: id,
        kind: kind,
        bucket: bucketName,
        warehouseId: Value(warehouseId),
        supplierId: Value(supplierId),
        representativeId: Value(representativeId),
        customerId: Value(customerId)));
    return id;
  }

  Future<String> _warehouseAccount(String warehouseId, [Bucket bucket = Bucket.sellable]) =>
      _account('warehouse', bucket, warehouseId: warehouseId);

  Future<int> _balance(String accountId, String batchId) async {
    final row = await (db.select(db.stockBalances)
          ..where((b) => b.accountId.equals(accountId) & b.batchId.equals(batchId)))
        .getSingleOrNull();
    return row?.qty ?? 0;
  }

  Future<int> _reserved(String accountId, String batchId) async {
    final sum = db.stockReservations.qty.sum();
    final row = await (db.selectOnly(db.stockReservations)
          ..addColumns([sum])
          ..where(db.stockReservations.accountId.equals(accountId) &
              db.stockReservations.batchId.equals(batchId) &
              db.stockReservations.status.equals('active')))
        .getSingle();
    return row.read(sum) ?? 0;
  }

  Future<void> _move(
    Actor actor, {
    required String type,
    required String productId,
    required String batchId,
    required int quantity,
    required String from,
    required String to,
    required int? unitCost,
    required String sourceType,
    required String sourceId,
  }) async {
    Repository.atLeast(quantity, 1, 'quantity');
    try {
      await db.into(db.inventoryMovements).insert(InventoryMovementsCompanion.insert(
            id: newId(),
            type: type,
            productId: productId,
            batchId: batchId,
            qty: quantity,
            fromAccountId: from,
            toAccountId: to,
            unitCostU: Value(unitCost),
            sourceType: sourceType,
            sourceId: sourceId,
            occurredAt: now,
            postedAt: now,
            postedBy: actor.userId,
          ));
    } on Exception catch (e) {
      // The database refuses to let a warehouse hold less than nothing.
      if (e.toString().contains('insufficient_stock')) {
        throw const RecordException(RecordError.insufficientStock);
      }
      rethrow;
    }
  }

  /// Moving weighted average cost of a product in a warehouse, derived from the
  /// ledger: value held divided by quantity held. Null when it never had a cost.
  Future<int?> averageCost(String warehouseId, String productId) =>
      _averageCost('warehouse_id', warehouseId, productId);

  Future<int?> _averageCost(String holder, String id, String productId) async {
    final row = await db.customSelect(
      '''
SELECT sum(CASE WHEN t.$holder = ?1 THEN m.qty ELSE -m.qty END) AS qty,
       sum((CASE WHEN t.$holder = ?1 THEN m.qty ELSE -m.qty END) * ifnull(m.unit_cost_u, 0)) AS value
FROM inventory_movements m
JOIN stock_accounts f ON f.id = m.from_account_id
JOIN stock_accounts t ON t.id = m.to_account_id
WHERE m.product_id = ?2
  AND (ifnull(t.$holder, '') = ?1) <> (ifnull(f.$holder, '') = ?1)''',
      variables: [Variable.withString(id), Variable.withString(productId)],
    ).getSingle();
    final quantity = row.read<int?>('qty') ?? 0;
    if (quantity > 0) return divideRounded(row.read<int>('value'), quantity);
    // Empty now: keep using the last purchase cost.
    final last = await (db.select(db.inventoryMovements)
          ..where((m) => m.productId.equals(productId) & m.unitCostU.isNotNull())
          ..orderBy([(m) => OrderingTerm.desc(m.postedAt), (m) => OrderingTerm.desc(m.id)])
          ..limit(1))
        .getSingleOrNull();
    return last?.unitCostU;
  }

  // Custody: the warehouse side of a handover and of unsold goods coming back.

  /// Holds sellable stock for a load, first expiry first out.
  Future<List<({String batchId, int quantity})>> reserve(Actor actor,
          {required String warehouseId,
          required String productId,
          required int quantity,
          required String sourceId}) =>
      change(actor, Permission.tripsManage, () async {
        Repository.atLeast(quantity, 1, 'quantity');
        final account = await _warehouseAccount(warehouseId);
        final taken = <({String batchId, int quantity})>[];
        var left = quantity;
        for (final batch in await _available(warehouseId, productId)) {
          if (left == 0) break;
          final take = batch.available < left ? batch.available : left;
          await db.into(db.stockReservations).insert(StockReservationsCompanion.insert(
              id: newId(),
              accountId: account,
              productId: productId,
              batchId: batch.batchId,
              qty: take,
              sourceType: 'dispatch',
              sourceId: sourceId,
              status: 'active',
              createdAt: now));
          taken.add((batchId: batch.batchId, quantity: take));
          left -= take;
        }
        if (left > 0) throw const RecordException(RecordError.insufficientStock);
        return taken;
      });

  /// Ends the holds of a load, because it was handed over or given up.
  Future<void> endReservations(Actor actor, String sourceId, {required bool consumed, String? productId}) =>
      change(actor, Permission.tripsManage, () async {
        final update = db.update(db.stockReservations)
          ..where((r) => r.sourceId.equals(sourceId) & r.status.equals('active'));
        if (productId != null) update.where((r) => r.productId.equals(productId));
        await update.write(StockReservationsCompanion(status: Value(consumed ? 'consumed' : 'released')));
      });

  /// Moves loaded goods into a representative's custody.
  /// Sellable pieces of one batch in a representative's custody.
  Future<int> heldByRepresentative(String representativeId, String batchId) async => _balance(
      await _account('representative', Bucket.sellable, representativeId: representativeId), batchId);

  /// Goods that left the representative for a customer, or came back and wait
  /// for inspection. The caller has checked the stock is there.
  Future<void> fieldMovement(Actor actor,
      {required bool sale,
      required String representativeId,
      required String customerId,
      required String productId,
      required String batchId,
      required int quantity,
      required String sourceId}) async {
    final held = await _account('representative', sale ? Bucket.sellable : Bucket.quarantine,
        representativeId: representativeId);
    final customer = await _account('customer', null, customerId: customerId);
    await _move(actor,
        type: sale ? 'sale_delivery' : 'customer_return',
        productId: productId,
        batchId: batchId,
        quantity: quantity,
        from: sale ? held : customer,
        to: sale ? customer : held,
        unitCost: await _averageCost('representative_id', representativeId, productId),
        sourceType: 'operation',
        sourceId: sourceId);
  }

  /// One ledger movement between two places, at the source's average cost.
  /// The caller has checked the permission.
  Future<void> post(Actor actor,
      {required String type,
      required String productId,
      required String batchId,
      required int quantity,
      required StockPlace from,
      required StockPlace to,
      required String sourceType,
      required String sourceId}) async {
    Future<String> account(StockPlace p) => _account(p.kind, p.bucket,
        warehouseId: p.warehouseId, representativeId: p.representativeId, customerId: p.customerId);
    final holder = from.representativeId != null || from.warehouseId != null ? from : to;
    await _move(actor,
        type: type,
        productId: productId,
        batchId: batchId,
        quantity: quantity,
        from: await account(from),
        to: await account(to),
        unitCost: holder.representativeId != null
            ? await _averageCost('representative_id', holder.representativeId!, productId)
            : holder.warehouseId != null
                ? await averageCost(holder.warehouseId!, productId)
                : null,
        sourceType: sourceType,
        sourceId: sourceId);
  }

  Future<void> handOver(Actor actor,
          {required String warehouseId,
          required String representativeId,
          required String productId,
          required String batchId,
          required int quantity,
          required String sourceId}) =>
      change(actor, Permission.tripsManage, () async {
        await _move(actor,
            type: 'handover',
            productId: productId,
            batchId: batchId,
            quantity: quantity,
            from: await _warehouseAccount(warehouseId),
            to: await _account('representative', Bucket.sellable, representativeId: representativeId),
            unitCost: await averageCost(warehouseId, productId),
            sourceType: 'dispatch',
            sourceId: sourceId);
      });

  /// Unsold goods coming back, at the cost they were held at.
  Future<void> takeBack(Actor actor,
          {required String warehouseId,
          required String representativeId,
          required String productId,
          required String batchId,
          required int quantity,
          required String sourceId}) =>
      change(actor, Permission.tripsManage, () async {
        await _move(actor,
            type: 'return_to_warehouse',
            productId: productId,
            batchId: batchId,
            quantity: quantity,
            from: await _account('representative', Bucket.sellable, representativeId: representativeId),
            to: await _warehouseAccount(warehouseId),
            unitCost: await _averageCost('representative_id', representativeId, productId),
            sourceType: 'trip',
            sourceId: sourceId);
      });

  /// Goods arriving from a supplier. Returns the receipt number.
  Future<String> receive(Actor actor,
          {required String warehouseId, required String supplierId, required List<ReceiptLine> lines, String? note}) =>
      change(actor, Permission.inventoryManage, () async {
        if (lines.isEmpty) throw const RecordException(RecordError.required, 'lines');
        final number = await nextNumber('receipt', 'RCV');
        final from = await _account('supplier', null, supplierId: supplierId);
        final to = await _warehouseAccount(warehouseId);
        for (final line in lines) {
          Repository.atLeast(line.unitCost, 0, 'cost');
          final product =
              await (db.select(db.products)..where((p) => p.id.equals(line.productId))).getSingle();
          if (product.tracksExpiry == 1 &&
              (Repository.optional(line.batchNo) == null || Repository.optional(line.expiryDate) == null)) {
            throw const RecordException(RecordError.required, 'expiry');
          }
          if (line.expiryDate != null && DateTime.tryParse(line.expiryDate!) == null) {
            throw const RecordException(RecordError.invalid, 'expiry');
          }
          await _move(actor,
              type: 'receive',
              productId: line.productId,
              batchId: await catalog.batch(line.productId, number: line.batchNo, expiryDate: line.expiryDate),
              quantity: line.quantity,
              from: from,
              to: to,
              unitCost: line.unitCost,
              sourceType: 'receipt',
              sourceId: number);
        }
        await log(actor, 'stock.received', 'receipt', number,
            {'lines': lines.length, 'note': ?Repository.optional(note)});
        return number;
      });

  /// Sellable batches of a product in a warehouse, soonest expiry first.
  Future<List<({String batchId, int available})>> _available(String warehouseId, String productId) async {
    final account = await _warehouseAccount(warehouseId);
    final rows = await db.customSelect(
      'SELECT b.batch_id, b.qty FROM stock_balances b JOIN batches x ON x.id = b.batch_id '
      'WHERE b.account_id = ? AND b.product_id = ? AND b.qty > 0 '
      'ORDER BY x.expiry_date IS NULL, x.expiry_date, x.created_at',
      variables: [Variable.withString(account), Variable.withString(productId)],
    ).get();
    final result = <({String batchId, int available})>[];
    for (final row in rows) {
      final batchId = row.read<String>('batch_id');
      final free = row.read<int>('qty') - await _reserved(account, batchId);
      if (free > 0) result.add((batchId: batchId, available: free));
    }
    return result;
  }

  /// Moves sellable goods between warehouses, first expiry first out.
  Future<String> transfer(Actor actor,
          {required String fromWarehouseId,
          required String toWarehouseId,
          required String productId,
          required int quantity}) =>
      change(actor, Permission.inventoryManage, () async {
        if (fromWarehouseId == toWarehouseId) throw const RecordException(RecordError.invalid, 'warehouse');
        Repository.atLeast(quantity, 1, 'quantity');
        final number = await nextNumber('transfer', 'TRF');
        final cost = await averageCost(fromWarehouseId, productId);
        final from = await _warehouseAccount(fromWarehouseId);
        final to = await _warehouseAccount(toWarehouseId);
        var left = quantity;
        for (final batch in await _available(fromWarehouseId, productId)) {
          if (left == 0) break;
          final take = batch.available < left ? batch.available : left;
          await _move(actor,
              type: 'transfer',
              productId: productId,
              batchId: batch.batchId,
              quantity: take,
              from: from,
              to: to,
              unitCost: cost,
              sourceType: 'transfer',
              sourceId: number);
          left -= take;
        }
        if (left > 0) throw const RecordException(RecordError.insufficientStock);
        await log(actor, 'stock.transferred', 'transfer', number);
        return number;
      });

  /// Sets goods aside as damaged, expired or quarantined, or puts them back.
  Future<void> reclassify(Actor actor,
          {required String warehouseId,
          required String productId,
          required String batchId,
          required Bucket from,
          required Bucket to,
          required int quantity,
          required String reason}) =>
      change(actor, Permission.inventoryManage, () async {
        if (from == to) throw const RecordException(RecordError.invalid, 'bucket');
        final why = Repository.need(reason, 'reason');
        final source = await _warehouseAccount(warehouseId, from);
        if (await _balance(source, batchId) - await _reserved(source, batchId) < quantity) {
          throw const RecordException(RecordError.insufficientStock);
        }
        final number = await nextNumber('adjustment', 'ADJ');
        await _move(actor,
            type: 'reclassify',
            productId: productId,
            batchId: batchId,
            quantity: quantity,
            from: source,
            to: await _warehouseAccount(warehouseId, to),
            unitCost: await averageCost(warehouseId, productId),
            sourceType: 'adjustment',
            sourceId: number);
        await log(actor, 'stock.reclassified', 'adjustment', number, {'to': to.name, 'reason': why});
      });

  /// Removes goods from the books for a stated reason.
  Future<void> writeOff(Actor actor,
          {required String warehouseId,
          required String productId,
          required String batchId,
          required Bucket bucket,
          required int quantity,
          required String reason}) =>
      change(actor, Permission.inventoryManage, () async {
        final why = Repository.need(reason, 'reason');
        final source = await _warehouseAccount(warehouseId, bucket);
        if (await _balance(source, batchId) - await _reserved(source, batchId) < quantity) {
          throw const RecordException(RecordError.insufficientStock);
        }
        final number = await nextNumber('adjustment', 'ADJ');
        await _move(actor,
            type: 'write_off',
            productId: productId,
            batchId: batchId,
            quantity: quantity,
            from: source,
            to: await _account('loss', null),
            unitCost: await averageCost(warehouseId, productId),
            sourceType: 'adjustment',
            sourceId: number);
        await log(actor, 'stock.written_off', 'adjustment', number, {'reason': why});
      });

  // Counting

  /// Freezes the expected quantities of a warehouse's sellable stock.
  Future<String> openCount(Actor actor, String warehouseId) =>
      change(actor, Permission.inventoryManage, () async {
        final open = await (db.select(db.stockCounts)
              ..where((c) => c.warehouseId.equals(warehouseId) & c.status.isIn(const ['open', 'counted'])))
            .get();
        if (open.isNotEmpty) throw const RecordException(RecordError.inUse, 'count');
        final account = await _warehouseAccount(warehouseId);
        final balances = await (db.select(db.stockBalances)
              ..where((b) => b.accountId.equals(account) & b.qty.isBiggerThanValue(0)))
            .get();
        if (balances.isEmpty) throw const RecordException(RecordError.required, 'stock');
        final id = newId();
        await db.into(db.stockCounts).insert(StockCountsCompanion.insert(
            id: id,
            number: await nextNumber('count', 'CNT'),
            warehouseId: warehouseId,
            status: 'open',
            startedAt: now));
        for (final b in balances) {
          await db.into(db.stockCountItems).insert(StockCountItemsCompanion.insert(
              id: newId(), stockCountId: id, productId: b.productId, batchId: b.batchId, expectedQty: b.qty));
        }
        await log(actor, 'count.opened', 'stock_count', id);
        return id;
      });

  Future<List<StockCount>> counts() =>
      (db.select(db.stockCounts)..orderBy([(c) => OrderingTerm.desc(c.startedAt)])).get();

  Future<List<CountLine>> countLines(String countId) async {
    final query = db.select(db.stockCountItems).join([
      innerJoin(db.products, db.products.id.equalsExp(db.stockCountItems.productId)),
      innerJoin(db.batches, db.batches.id.equalsExp(db.stockCountItems.batchId)),
    ])
      ..where(db.stockCountItems.stockCountId.equals(countId))
      ..orderBy([OrderingTerm.asc(db.products.nameAr), OrderingTerm.asc(db.batches.batchNo)]);
    return [
      for (final row in await query.get())
        (
          item: row.readTable(db.stockCountItems),
          productName: row.readTable(db.products).nameAr,
          batchNo: row.readTable(db.batches).batchNo,
        )
    ];
  }

  /// Posts the differences between what was counted and what was expected. The
  /// difference is applied to today's balance, so movements made while counting
  /// are kept.
  Future<void> postCount(Actor actor, String countId, Map<String, int> countedByItem) =>
      change(actor, Permission.inventoryManage, () async {
        final count = await (db.select(db.stockCounts)..where((c) => c.id.equals(countId))).getSingle();
        if (count.status == 'posted' || count.status == 'cancelled') {
          throw const RecordException(RecordError.inUse, 'count');
        }
        final items =
            await (db.select(db.stockCountItems)..where((i) => i.stockCountId.equals(countId))).get();
        final warehouse = await _warehouseAccount(count.warehouseId);
        final adjustment = await _account('adjustment', null);
        for (final item in items) {
          final counted = countedByItem[item.id];
          if (counted == null) throw const RecordException(RecordError.required, 'counted');
          Repository.atLeast(counted, 0, 'counted');
          await (db.update(db.stockCountItems)..where((i) => i.id.equals(item.id)))
              .write(StockCountItemsCompanion(countedQty: Value(counted)));
          final difference = counted - item.expectedQty;
          if (difference == 0) continue;
          await _move(actor,
              type: 'count_adjustment',
              productId: item.productId,
              batchId: item.batchId,
              quantity: difference.abs(),
              from: difference > 0 ? adjustment : warehouse,
              to: difference > 0 ? warehouse : adjustment,
              unitCost: await averageCost(count.warehouseId, item.productId),
              sourceType: 'stock_count',
              sourceId: count.number);
        }
        await (db.update(db.stockCounts)..where((c) => c.id.equals(countId)))
            .write(StockCountsCompanion(status: const Value('posted'), postedAt: Value(now)));
        await log(actor, 'count.posted', 'stock_count', countId);
      });

  Future<void> cancelCount(Actor actor, String countId) =>
      change(actor, Permission.inventoryManage, () async {
        await (db.update(db.stockCounts)..where((c) => c.id.equals(countId) & c.status.equals('open')))
            .write(const StockCountsCompanion(status: Value('cancelled')));
        await log(actor, 'count.cancelled', 'stock_count', countId);
      });

  // Reading

  /// Stock by product and batch in one warehouse.
  Future<List<StockRow>> stock(String warehouseId) async {
    final rows = await db.customSelect(
      '''
SELECT s.product_id, p.name_ar, p.sku, s.batch_id, x.batch_no, x.expiry_date, s.bucket,
       s.physical_qty, s.reserved_qty
FROM warehouse_stock s
JOIN products p ON p.id = s.product_id
JOIN batches x ON x.id = s.batch_id
WHERE s.warehouse_id = ? AND s.physical_qty <> 0
ORDER BY p.name_ar, x.expiry_date''',
      variables: [Variable.withString(warehouseId)],
    ).get();
    return [
      for (final r in rows)
        (
          productId: r.read<String>('product_id'),
          productName: r.read<String>('name_ar'),
          sku: r.read<String>('sku'),
          batchId: r.read<String>('batch_id'),
          batchNo: r.read<String>('batch_no'),
          expiryDate: r.read<String?>('expiry_date'),
          bucket: Bucket.values.byName(r.read<String>('bucket')),
          quantity: r.read<int>('physical_qty'),
          reserved: r.read<int>('reserved_qty'),
        )
    ];
  }

  Future<List<StockRow>> representativeStock(String representativeId) async {
    final rows = await db.customSelect(
      '''
SELECT s.product_id, p.name_ar, p.sku, s.batch_id, x.batch_no, x.expiry_date, s.bucket, s.qty
FROM representative_stock s
JOIN products p ON p.id = s.product_id
JOIN batches x ON x.id = s.batch_id
WHERE s.representative_id = ? AND s.qty <> 0
ORDER BY p.name_ar, x.expiry_date''',
      variables: [Variable.withString(representativeId)],
    ).get();
    return [
      for (final r in rows)
        (
          productId: r.read<String>('product_id'),
          productName: r.read<String>('name_ar'),
          sku: r.read<String>('sku'),
          batchId: r.read<String>('batch_id'),
          batchNo: r.read<String>('batch_no'),
          expiryDate: r.read<String?>('expiry_date'),
          bucket: Bucket.values.byName(r.read<String>('bucket')),
          quantity: r.read<int>('qty'),
          reserved: 0,
        )
    ];
  }

  Future<List<InventoryMovement>> history({String? productId, int limit = 200}) {
    final query = db.select(db.inventoryMovements)
      ..orderBy([(m) => OrderingTerm.desc(m.postedAt), (m) => OrderingTerm.desc(m.id)])
      ..limit(limit);
    if (productId != null) query.where((m) => m.productId.equals(productId));
    return query.get();
  }

  /// Balances that do not match a rebuild from the ledger. Empty when sound.
  Future<int> mismatchedBalances() async {
    final row = await db.customSelect('''
WITH rebuilt AS (
  SELECT account_id, batch_id, sum(q) AS qty FROM (
    SELECT to_account_id AS account_id, batch_id, qty AS q FROM inventory_movements
    UNION ALL
    SELECT from_account_id, batch_id, -qty FROM inventory_movements
  ) GROUP BY account_id, batch_id
)
SELECT count(*) AS n FROM rebuilt r
FULL OUTER JOIN stock_balances b ON b.account_id = r.account_id AND b.batch_id = r.batch_id
WHERE ifnull(r.qty, 0) <> ifnull(b.qty, 0)''').getSingle();
    return row.read<int>('n');
  }
}
