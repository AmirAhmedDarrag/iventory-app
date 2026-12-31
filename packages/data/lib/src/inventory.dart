import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'catalog.dart';
import 'customers.dart';
import 'desktop_database.dart';
import 'parties.dart';
import 'records.dart';
import 'running_entry.dart';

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

typedef SupplierReceipt =
    ({String number, String supplier, String warehouse, int at, int lines, bool cancelled});

/// What a receipt brought in, as it was entered. [ReceiptLine.unitCost] is for
/// one base unit.
typedef ReceiptDetail = ({
  String warehouseId,
  String supplierId,
  int at,
  List<({ReceiptLine line, String product, String unit})> lines,
});
typedef CountExpected = ({String productId, String batchId, int quantity});

/// [held] is what the books say now, which may have moved since the count was
/// opened.
typedef CountLine = ({StockCountItem item, String productName, String batchNo, int held});

/// The only code that changes stock. Every change is a movement between two
/// accounts; balances follow through database triggers.
/// One side of a movement.
typedef StockPlace = ({
  String kind,
  Bucket? bucket,
  String? warehouseId,
  String? representativeId,
  String? customerId,
  String? supplierId,
});

StockPlace warehousePlace(String id, [Bucket bucket = Bucket.sellable]) =>
    (kind: 'warehouse', bucket: bucket, warehouseId: id, representativeId: null, customerId: null, supplierId: null);
StockPlace representativePlace(String id, [Bucket bucket = Bucket.sellable]) =>
    (kind: 'representative', bucket: bucket, warehouseId: null, representativeId: id, customerId: null, supplierId: null);
StockPlace customerPlace(String id) =>
    (kind: 'customer', bucket: null, warehouseId: null, representativeId: null, customerId: id, supplierId: null);

StockPlace supplierPlace(String id) =>
    (kind: 'supplier', bucket: null, warehouseId: null, representativeId: null, customerId: null, supplierId: id);

/// Goods written off, and the other side of a count that found more.
const StockPlace lossPlace =
    (kind: 'loss', bucket: null, warehouseId: null, representativeId: null, customerId: null, supplierId: null);
const StockPlace adjustmentPlace =
    (kind: 'adjustment', bucket: null, warehouseId: null, representativeId: null, customerId: null, supplierId: null);

/// One batch of a product in one warehouse; no batch when it has none there.
typedef HeldQuantity = ({
  String warehouseId,
  String warehouse,
  String? batchId,
  String? batchNo,
  String? expiryDate,
  int quantity,
  int reserved,
});

typedef PendingAdjustment = ({
  String id,
  String number,
  String kind,
  String product,
  int quantity,
  String warehouse,
  String? target,
  String? toBucket,
  String reason,
});

class Inventory extends Repository {
  Inventory(super.db, super.audit, this.catalog, {super.clock});

  final Catalog catalog;

  // Warehouses and suppliers

  /// Adds a warehouse, or changes the one with [id].
  Future<String> saveWarehouse(Actor actor,
          {required String code, required String name, String? address, String? id}) =>
      change(actor, Permission.inventoryManage, () async {
        final old = id;
        final normalized = Repository.need(code, 'code').toUpperCase();
        final taken =
            await (db.select(db.warehouses)..where((w) => w.code.equals(normalized))).getSingleOrNull();
        if (taken != null && taken.id != old) throw const RecordException(RecordError.duplicate, 'code');
        if (old != null) {
          await (db.update(db.warehouses)..where((w) => w.id.equals(old))).write(WarehousesCompanion(
              code: Value(normalized),
              name: Value(Repository.need(name, 'name')),
              address: Value(Repository.optional(address)),
              updatedAt: Value(now)));
          await log(actor, 'warehouse.updated', 'warehouse', old);
          return old;
        }
        final fresh = newId('warehouse');
        await db.into(db.warehouses).insert(WarehousesCompanion.insert(
            id: fresh,
            code: normalized,
            name: Repository.need(name, 'name'),
            address: Value(Repository.optional(address)),
            updatedAt: now));
        await log(actor, 'warehouse.created', 'warehouse', fresh);
        return fresh;
      });

  Future<List<Warehouse>> warehouses({bool includeArchived = false}) => (db.select(db.warehouses)
        ..where((w) => includeArchived ? const Constant(true) : w.archivedAt.isNull())
        ..orderBy([(w) => OrderingTerm.asc(w.code)]))
      .get();

  /// Deletes a warehouse that never held anything; otherwise archives it, once
  /// it is empty and nothing under way needs it.
  Future<Removal> removeWarehouse(Actor actor, String id) =>
      change(actor, Permission.inventoryManage, () async {
        if (await deleteUnused(() async {
          await (db.delete(db.stockAccounts)..where((a) => a.warehouseId.equals(id))).go();
          await (db.delete(db.warehouses)..where((w) => w.id.equals(id))).go();
        })) {
          await log(actor, 'warehouse.deleted', 'warehouse', id);
          return Removal.deleted;
        }
        final busy = await db.customSelect('''
SELECT EXISTS (SELECT 1 FROM warehouse_stock WHERE warehouse_id = ?1 AND physical_qty <> 0)
  OR EXISTS (SELECT 1 FROM trips WHERE warehouse_id = ?1 AND status NOT IN ('closed', 'cancelled'))
  OR EXISTS (SELECT 1 FROM stock_counts WHERE warehouse_id = ?1 AND status IN ('open', 'counted'))
  OR EXISTS (SELECT 1 FROM stock_adjustment_items i JOIN stock_adjustments a ON a.id = i.adjustment_id
             WHERE a.status = 'pending' AND ?1 IN (i.warehouse_id, i.to_warehouse_id)) AS busy''',
            variables: [Variable.withString(id)]).getSingle();
        if (busy.read<int>('busy') == 1) throw const RecordException(RecordError.inUse, 'warehouse');
        await (db.update(db.representatives)..where((r) => r.warehouseId.equals(id)))
            .write(RepresentativesCompanion(warehouseId: const Value(null), updatedAt: Value(now)));
        await _warehouseArchived(actor, id, true);
        return Removal.archived;
      });

  Future<void> restoreWarehouse(Actor actor, String id) =>
      change(actor, Permission.inventoryManage, () => _warehouseArchived(actor, id, false));

  Future<void> _warehouseArchived(Actor actor, String id, bool archived) async {
    await (db.update(db.warehouses)..where((w) => w.id.equals(id)))
        .write(WarehousesCompanion(archivedAt: Value(archived ? now : null), updatedAt: Value(now)));
    await log(actor, archived ? 'warehouse.archived' : 'warehouse.restored', 'warehouse', id);
  }

  /// Adds someone to buy from, a customer like everyone else, or changes the
  /// one with [id].
  Future<String> saveSupplier(Actor actor, {required String name, String? phone, String? id}) =>
      change(actor, Permission.purchasesManage, () async {
        final old = id;
        if (old != null) {
          await (db.update(db.suppliers)..where((x) => x.id.equals(old))).write(SuppliersCompanion(
              name: Value(Repository.need(name, 'name')),
              phone: Value(Repository.optional(phone)),
              updatedAt: Value(now)));
          await (db.update(db.customers)..where((c) => c.id.equals(old))).write(CustomersCompanion(
              name: Value(Repository.need(name, 'name')),
              phone: Value(Repository.optional(phone)),
              updatedAt: Value(now)));
          await log(actor, 'supplier.updated', 'supplier', old);
          return old;
        }
        final fresh = newId('supplier');
        await db.into(db.suppliers).insert(SuppliersCompanion.insert(
            id: fresh,
            name: Repository.need(name, 'name'),
            phone: Value(Repository.optional(phone)),
            updatedAt: now));
        if (name.trim() == openingStockSupplier) {
          await log(actor, 'supplier.created', 'supplier', fresh);
        } else {
          await asCustomer(actor, fresh);
        }
        return fresh;
      });

  Future<List<Supplier>> suppliers() => (db.select(db.suppliers)
        ..where((x) => x.archivedAt.isNull())
        ..orderBy([(x) => OrderingTerm.asc(x.name)]))
      .get();

  /// Makes a customer a supplier too, so goods can be received from them.
  Future<void> addCustomerAsSupplier(Actor actor, String customerId) =>
      change(actor, Permission.purchasesManage, () => asSupplier(actor, customerId));

  /// Says that two entered separately are one and the same: the goods received
  /// from [supplierId] and what was paid for them become the customer's, whose
  /// name is kept. See [CustomerBook.twins] for which of two that can be.
  Future<void> joinSupplier(Actor actor, {required String customerId, required String supplierId}) =>
      change(actor, Permission.purchasesManage, () async {
        if (customerId == supplierId) return;
        final can = await CustomerBook(db, audit, clock: clock).twins(customerId, supplierId);
        if (can?.gone.id != supplierId) throw const RecordException(RecordError.inUse, 'supplier');
        final kept = can!.kept, gone = can.gone;
        final was = await (db.select(db.suppliers)..where((x) => x.id.equals(supplierId))).getSingleOrNull();
        if (was != null) {
          await asSupplier(actor, customerId);
          final into = await (db.select(db.suppliers)..where((x) => x.id.equals(customerId))).getSingle();
          // Goods came from one of them at most, or the two could not be joined.
          final bought = await db.customSelect(
              'SELECT 1 FROM stock_accounts a JOIN inventory_movements m ON a.id IN (m.from_account_id, m.to_account_id) '
              'WHERE a.supplier_id = ? LIMIT 1',
              variables: [Variable.withString(supplierId)]).get();
          final empty = bought.isEmpty ? supplierId : customerId;
          await (db.delete(db.stockAccounts)..where((a) => a.supplierId.equals(empty))).go();
          await (db.update(db.stockAccounts)..where((a) => a.supplierId.equals(supplierId)))
              .write(StockAccountsCompanion(supplierId: Value(customerId)));
          await (db.update(db.vouchers)..where((v) => v.supplierId.equals(supplierId)))
              .write(VouchersCompanion(supplierId: Value(customerId)));
          await (db.update(db.purchasePapers)..where((p) => p.supplierId.equals(supplierId)))
              .write(PurchasePapersCompanion(supplierId: Value(customerId)));
          await (db.update(db.suppliers)..where((x) => x.id.equals(customerId)))
              .write(SuppliersCompanion(openingBalance: Value(into.openingBalance + was.openingBalance)));
          await (db.delete(db.suppliers)..where((x) => x.id.equals(supplierId))).go();
        }
        final phones = {
          for (final p in [kept.phone, kept.phone2, gone.phone, gone.phone2])
            if (Repository.optional(p) case final phone?) phone
        }.toList();
        await (db.update(db.customers)..where((c) => c.id.equals(customerId))).write(CustomersCompanion(
            phone: Value(phones.firstOrNull), phone2: Value(phones.elementAtOrNull(1)), updatedAt: Value(now)));
        await (db.update(db.suppliers)..where((x) => x.id.equals(customerId)))
            .write(SuppliersCompanion(phone: Value(phones.firstOrNull)));
        await log(actor, 'supplier.joined', 'supplier', customerId, {'was': supplierId, 'name': gone.name});
        final address = await (db.select(db.customerAddresses)
              ..where((a) => a.customerId.equals(customerId) & a.isPrimary.equals(1)))
            .getSingleOrNull();
        if (address == null) {
          await (db.update(db.customerAddresses)..where((a) => a.customerId.equals(supplierId)))
              .write(CustomerAddressesCompanion(customerId: Value(customerId)));
        }
        // A representative's phone may still name them: then only off the lists.
        final left = await phonesOut() ||
            !await deleteUnused(() async {
              await (db.delete(db.customerAddresses)..where((a) => a.customerId.equals(supplierId))).go();
              await (db.delete(db.customerPrices)..where((p) => p.customerId.equals(supplierId))).go();
              await (db.delete(db.routeCustomers)..where((r) => r.customerId.equals(supplierId))).go();
              await (db.delete(db.stockAccounts)..where((a) => a.customerId.equals(supplierId))).go();
              await (db.delete(db.customers)..where((c) => c.id.equals(supplierId))).go();
            });
        if (left) {
          await (db.update(db.customers)..where((c) => c.id.equals(supplierId)))
              .write(CustomersCompanion(status: const Value('archived'), updatedAt: Value(now)));
        }
      });

  /// What a phone of an earlier version asked for: they leave the suppliers, and
  /// stay among the customers.
  Future<Removal> removeSupplier(Actor actor, String id) =>
      change(actor, Permission.purchasesManage, () async {
        final x = await (db.select(db.suppliers)..where((x) => x.id.equals(id))).getSingle();
        if (x.openingBalance == 0 && await deleteUnused(() async {
          await (db.delete(db.stockAccounts)..where((a) => a.supplierId.equals(id))).go();
          await (db.delete(db.suppliers)..where((x) => x.id.equals(id))).go();
        })) {
          await log(actor, 'supplier.deleted', 'supplier', id);
          return Removal.deleted;
        }
        await (db.update(db.suppliers)..where((x) => x.id.equals(id)))
            .write(SuppliersCompanion(archivedAt: Value(now), updatedAt: Value(now)));
        await log(actor, 'supplier.archived', 'supplier', id);
        return Removal.archived;
      });

  /// What was owed to a supplier when the system was introduced, or its
  /// correction. Less than zero when they owed it.
  Future<void> setSupplierOpening(Actor actor, String id, int amount) =>
      change(actor, Permission.financeManage, () async {
        final old = await (db.select(db.suppliers)..where((x) => x.id.equals(id))).getSingle();
        if (old.openingBalance == amount) return;
        await (db.update(db.suppliers)..where((x) => x.id.equals(id)))
            .write(SuppliersCompanion(openingBalance: Value(amount), updatedAt: Value(now)));
        await log(actor, 'supplier.opening_balance', 'supplier', id, {'from': old.openingBalance, 'to': amount});
      });

  Future<void> restoreSupplier(Actor actor, String id) =>
      change(actor, Permission.purchasesManage, () => asSupplier(actor, id));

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
    int? occurredAt,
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
            occurredAt: occurredAt ?? now,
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
          // Taking a receipt back is not a purchase at its cost.
          ..where((m) => m.productId.equals(productId) & m.unitCostU.isNotNull() & m.type.isNotValue('reversal'))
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

  /// One ledger movement between two places, at the source's average cost unless
  /// [unitCost] says what the goods had cost.
  /// The caller has checked the permission.
  Future<void> post(Actor actor,
      {required String type,
      required String productId,
      required String batchId,
      required int quantity,
      required StockPlace from,
      required StockPlace to,
      required String sourceType,
      required String sourceId,
      int? unitCost,
      int? at}) async {
    Future<String> account(StockPlace p) => _account(p.kind, p.bucket,
        warehouseId: p.warehouseId,
        representativeId: p.representativeId,
        customerId: p.customerId,
        supplierId: p.supplierId);
    final holder = from.representativeId != null || from.warehouseId != null ? from : to;
    await _move(actor,
        type: type,
        productId: productId,
        batchId: batchId,
        quantity: quantity,
        from: await account(from),
        to: await account(to),
        unitCost: unitCost ??
            (holder.representativeId != null
                ? await _averageCost('representative_id', holder.representativeId!, productId)
                : holder.warehouseId != null
                    ? await averageCost(holder.warehouseId!, productId)
                    : null),
        sourceType: sourceType,
        sourceId: sourceId,
        occurredAt: at);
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

  /// The batches of a product held in one part of a warehouse.
  Future<List<Batche>> batchesIn(String warehouseId, Bucket bucket, String productId) async {
    final account = await _warehouseAccount(warehouseId, bucket);
    final rows = await (db.select(db.stockBalances).join(
            [innerJoin(db.batches, db.batches.id.equalsExp(db.stockBalances.batchId))])
          ..where(db.stockBalances.accountId.equals(account) &
              db.stockBalances.productId.equals(productId) &
              db.stockBalances.qty.isBiggerThanValue(0)))
        .get();
    return [for (final r in rows) r.readTable(db.batches)];
  }

  /// Goods arriving from a supplier, or from a customer who sells to us too.
  /// Returns the receipt number. [at] is when they came, if not now.
  Future<String> receive(Actor actor,
          {required String warehouseId,
          required String supplierId,
          required List<ReceiptLine> lines,
          String? note,
          int? at}) =>
      change(actor, Permission.purchasesManage, () async {
        if (lines.isEmpty) throw const RecordException(RecordError.required, 'lines');
        await asSupplier(actor, supplierId);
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
              sourceId: number,
              occurredAt: at);
        }
        await log(actor, 'stock.received', 'receipt', number,
            {'lines': lines.length, if (Repository.optional(note) != null) 'note': Repository.optional(note)});
        return number;
      });

  /// Receipts from suppliers, newest first.
  Future<List<SupplierReceipt>> receipts({int limit = 100}) async => [
        for (final r in await db.customSelect('''
SELECT m.source_id AS number, s.name AS supplier, w.name AS warehouse, min(m.occurred_at) AS at, count(*) AS lines,
  EXISTS (SELECT 1 FROM inventory_movements x WHERE x.type = 'reversal' AND x.source_type = 'receipt'
          AND x.source_id = m.source_id) AS cancelled
FROM inventory_movements m
JOIN stock_accounts f ON f.id = m.from_account_id JOIN suppliers s ON s.id = f.supplier_id
JOIN stock_accounts t ON t.id = m.to_account_id JOIN warehouses w ON w.id = t.warehouse_id
WHERE m.type = 'receive' AND m.source_type = 'receipt'
GROUP BY m.source_id ORDER BY at DESC, number DESC LIMIT ?''', variables: [Variable.withInt(limit)]).get())
          (
            number: r.read<String>('number'),
            supplier: r.read<String>('supplier'),
            warehouse: r.read<String>('warehouse'),
            at: r.read<int>('at'),
            lines: r.read<int>('lines'),
            cancelled: r.read<int>('cancelled') == 1,
          )
      ];

  Future<ReceiptDetail> receipt(String number) async {
    final rows = await db.customSelect('''
SELECT m.product_id, m.qty, ifnull(m.unit_cost_u, 0) AS cost, m.occurred_at, p.name_ar AS product,
  x.batch_no, x.expiry_date, f.supplier_id, t.warehouse_id, n.name_ar AS unit
FROM inventory_movements m JOIN products p ON p.id = m.product_id JOIN batches x ON x.id = m.batch_id
JOIN units n ON n.id = p.base_unit_id
JOIN stock_accounts f ON f.id = m.from_account_id JOIN stock_accounts t ON t.id = m.to_account_id
WHERE m.type = 'receive' AND m.source_type = 'receipt' AND m.source_id = ? ORDER BY m.id''',
        variables: [Variable.withString(number)]).get();
    if (rows.isEmpty) throw const RecordException(RecordError.notFound, 'receipt');
    return (
      warehouseId: rows.first.read<String>('warehouse_id'),
      supplierId: rows.first.read<String>('supplier_id'),
      at: rows.first.read<int>('occurred_at'),
      lines: [
        for (final r in rows)
          (
            line: ReceiptLine(
                productId: r.read<String>('product_id'),
                quantity: r.read<int>('qty'),
                unitCost: r.read<int>('cost'),
                batchNo: switch (r.read<String>('batch_no')) { Catalog.defaultBatch => null, final b => b },
                expiryDate: r.read<String?>('expiry_date')),
            product: r.read<String>('product'),
            unit: r.read<String>('unit'),
          )
      ],
    );
  }

  /// Corrects a receipt: a new one takes its place, on the day of the old one,
  /// which is taken back. Refused when goods it brought in that the new one
  /// leaves out have already left the warehouse. Returns the new number.
  Future<String> replaceReceipt(Actor actor, String number,
          {required String warehouseId, required String supplierId, required List<ReceiptLine> lines}) =>
      change(actor, Permission.purchasesManage, () async {
        final old = await receipt(number);
        // First in, then out: what was sold meanwhile comes from the new one.
        final fresh =
            await receive(actor, warehouseId: warehouseId, supplierId: supplierId, lines: lines, at: old.at);
        await cancelReceipt(actor, number, '→ $fresh');
        return fresh;
      });

  /// Takes a receipt back: the goods go from the warehouse to the supplier again.
  /// Refused when some of them have already left the warehouse.
  Future<void> cancelReceipt(Actor actor, String number, String reason) =>
      change(actor, Permission.purchasesManage, () async {
        final why = Repository.need(reason, 'reason');
        final moves = await (db.select(db.inventoryMovements)
              ..where((m) => m.sourceType.equals('receipt') & m.sourceId.equals(number)))
            .get();
        final received = [for (final m in moves) if (m.type == 'receive') m];
        if (received.isEmpty || moves.any((m) => m.type == 'reversal')) {
          throw const RecordException(RecordError.inUse, 'receipt');
        }
        final against = await (db.select(db.purchasePapers)
              ..where((p) => p.against.equals(number) & p.status.equals('posted')))
            .get();
        if (against.isNotEmpty) throw const RecordException(RecordError.inUse, 'returned');
        for (final m in received) {
          await _move(actor,
              type: 'reversal',
              productId: m.productId,
              batchId: m.batchId,
              quantity: m.qty,
              from: m.toAccountId,
              to: m.fromAccountId,
              unitCost: m.unitCostU,
              sourceType: 'receipt',
              sourceId: number);
        }
        await (db.update(db.purchasePapers)..where((p) => p.number.equals(number)))
            .write(const PurchasePapersCompanion(status: Value('reversed')));
        await log(actor, 'stock.receipt_cancelled', 'receipt', number, {'reason': why});
      });

  /// What a warehouse can still give of every product, in base units.
  Future<Map<String, int>> availableIn(String warehouseId, [Bucket bucket = Bucket.sellable]) async => {
        for (final r in await db.customSelect(
            'SELECT product_id, sum(physical_qty - reserved_qty) AS n FROM warehouse_stock '
            'WHERE warehouse_id = ? AND bucket = ? GROUP BY product_id',
            variables: [Variable.withString(warehouseId), Variable.withString(bucket.name)]).get())
          r.read<String>('product_id'): r.read<int>('n')
      };

  /// Sellable batches of a product in a warehouse, soonest expiry first.
  Future<List<({String batchId, int available})>> available(String warehouseId, String productId,
          [Bucket bucket = Bucket.sellable]) =>
      _available(warehouseId, productId, bucket);

  Future<List<({String batchId, int available})>> _available(String warehouseId, String productId,
      [Bucket bucket = Bucket.sellable]) async {
    final account = await _warehouseAccount(warehouseId, bucket);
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
  /// Moves stock between warehouses. Like every adjustment below, it applies at
  /// once for someone who may approve and otherwise waits for approval.
  Future<void> transfer(Actor actor,
          {required String fromWarehouseId,
          required String toWarehouseId,
          required String productId,
          required int quantity}) =>
      change(actor, Permission.inventoryManage, () async {
        if (fromWarehouseId == toWarehouseId) throw const RecordException(RecordError.invalid, 'warehouse');
        Repository.atLeast(quantity, 1, 'quantity');
        final available =
            (await _available(fromWarehouseId, productId)).fold<int>(0, (s, b) => s + b.available);
        if (available < quantity) throw const RecordException(RecordError.insufficientStock);
        await _adjust(actor,
            kind: 'transfer',
            warehouseId: fromWarehouseId,
            toWarehouseId: toWarehouseId,
            productId: productId,
            from: Bucket.sellable,
            quantity: quantity,
            reason: '');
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
        await _checkFree(warehouseId, from, batchId, quantity);
        await _adjust(actor,
            kind: 'reclassify',
            warehouseId: warehouseId,
            productId: productId,
            batchId: batchId,
            from: from,
            to: to,
            quantity: quantity,
            reason: why);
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
        await _checkFree(warehouseId, bucket, batchId, quantity);
        await _adjust(actor,
            kind: 'write_off',
            warehouseId: warehouseId,
            productId: productId,
            batchId: batchId,
            from: bucket,
            quantity: quantity,
            reason: why);
      });

  Future<void> _checkFree(String warehouseId, Bucket bucket, String batchId, int quantity) async {
    Repository.atLeast(quantity, 1, 'quantity');
    final account = await _warehouseAccount(warehouseId, bucket);
    if (await _balance(account, batchId) - await _reserved(account, batchId) < quantity) {
      throw const RecordException(RecordError.insufficientStock);
    }
  }

  Future<void> _adjust(Actor actor,
      {required String kind,
      required String warehouseId,
      String? toWarehouseId,
      required String productId,
      String? batchId,
      required Bucket from,
      Bucket? to,
      required int quantity,
      required String reason}) async {
    final number = await nextNumber('adjustment', 'ADJ');
    final approved = actor.may(Permission.approvalsDecide);
    final id = newId('adjustment');
    await db.into(db.stockAdjustments).insert(StockAdjustmentsCompanion.insert(
        id: id,
        number: number,
        reason: reason,
        status: approved ? 'approved' : 'pending',
        createdBy: actor.userId,
        approvedBy: Value(approved ? actor.userId : null),
        createdAt: now));
    await db.into(db.stockAdjustmentItems).insert(StockAdjustmentItemsCompanion.insert(
        id: newId(),
        adjustmentId: id,
        kind: kind,
        warehouseId: warehouseId,
        toWarehouseId: Value(toWarehouseId),
        productId: productId,
        batchId: Value(batchId),
        fromBucket: from.name,
        toBucket: Value(to?.name),
        qty: quantity));
    if (approved) {
      await _applyAdjustment(actor, id, number);
    } else {
      await log(actor, 'stock.adjustment_requested', 'adjustment', number, {'kind': kind, 'quantity': quantity});
    }
  }

  Future<void> _applyAdjustment(Actor actor, String id, String number) async {
    final item = await (db.select(db.stockAdjustmentItems)..where((i) => i.adjustmentId.equals(id))).getSingle();
    final from = Bucket.values.byName(item.fromBucket);
    final source = await _warehouseAccount(item.warehouseId, from);
    final cost = await averageCost(item.warehouseId, item.productId);
    Future<void> move(String type, String batchId, int quantity, String to) => _move(actor,
        type: type,
        productId: item.productId,
        batchId: batchId,
        quantity: quantity,
        from: source,
        to: to,
        unitCost: cost,
        sourceType: item.kind == 'transfer' ? 'transfer' : 'adjustment',
        sourceId: number);
    if (item.kind == 'transfer') {
      final to = await _warehouseAccount(item.toWarehouseId!);
      var left = item.qty;
      for (final batch in await _available(item.warehouseId, item.productId)) {
        if (left == 0) break;
        final take = batch.available < left ? batch.available : left;
        await move('transfer', batch.batchId, take, to);
        left -= take;
      }
      if (left > 0) throw const RecordException(RecordError.insufficientStock);
    } else {
      // Stock may have been reserved or sold while this waited.
      await _checkFree(item.warehouseId, from, item.batchId!, item.qty);
      if (item.kind == 'reclassify') {
        await move('reclassify', item.batchId!, item.qty,
            await _warehouseAccount(item.warehouseId, Bucket.values.byName(item.toBucket!)));
      } else {
        await move('write_off', item.batchId!, item.qty, await _account('loss', null));
      }
    }
    await log(actor, 'stock.${item.kind}', 'adjustment', number, {'quantity': item.qty});
  }

  Future<List<PendingAdjustment>> pendingAdjustments() async => [
        for (final r in await db.customSelect(
            'SELECT a.id, a.number, a.reason, i.kind, i.qty, i.to_bucket, p.name_ar AS product, '
            'w.name AS warehouse, t.name AS target FROM stock_adjustments a '
            'JOIN stock_adjustment_items i ON i.adjustment_id = a.id '
            'JOIN products p ON p.id = i.product_id JOIN warehouses w ON w.id = i.warehouse_id '
            "LEFT JOIN warehouses t ON t.id = i.to_warehouse_id WHERE a.status = 'pending' ORDER BY a.number").get())
          (
            id: r.read<String>('id'),
            number: r.read<String>('number'),
            kind: r.read<String>('kind'),
            product: r.read<String>('product'),
            quantity: r.read<int>('qty'),
            warehouse: r.read<String>('warehouse'),
            target: r.read<String?>('target'),
            toBucket: r.read<String?>('to_bucket'),
            reason: r.read<String>('reason'),
          )
      ];

  Future<StockAdjustment> _pending(String id) async {
    final row = await (db.select(db.stockAdjustments)..where((a) => a.id.equals(id))).getSingle();
    if (row.status != 'pending') throw const RecordException(RecordError.inUse, 'decided');
    return row;
  }

  Future<void> approveAdjustment(Actor actor, String id) =>
      change(actor, Permission.approvalsDecide, () async {
        final row = await _pending(id);
        await (db.update(db.stockAdjustments)..where((a) => a.id.equals(id))).write(
            StockAdjustmentsCompanion(status: const Value('approved'), approvedBy: Value(actor.userId)));
        await _applyAdjustment(actor, id, row.number);
      });

  Future<void> rejectAdjustment(Actor actor, String id, String reason) =>
      change(actor, Permission.approvalsDecide, () async {
        final why = Repository.need(reason, 'reason');
        final row = await _pending(id);
        await (db.update(db.stockAdjustments)..where((a) => a.id.equals(id))).write(
            StockAdjustmentsCompanion(status: const Value('rejected'), approvedBy: Value(actor.userId)));
        await log(actor, 'stock.adjustment_rejected', 'adjustment', row.number, {'reason': why});
      });

  // Counting

  /// What a count of a warehouse's sellable stock expects to find.
  Future<List<CountExpected>> expected(String warehouseId) async => [
        for (final r in await db.customSelect(
            'SELECT b.product_id, b.batch_id, b.qty FROM stock_balances b JOIN stock_accounts a ON a.id = b.account_id '
            "WHERE a.kind = 'warehouse' AND a.bucket = 'sellable' AND a.warehouse_id = ? AND b.qty > 0",
            variables: [Variable.withString(warehouseId)]).get())
          (productId: r.read<String>('product_id'), batchId: r.read<String>('batch_id'), quantity: r.read<int>('qty'))
      ];

  /// Freezes the expected quantities of a warehouse's sellable stock: those of
  /// now, or [seen] when it was opened on a phone, which counts against what the
  /// phone had.
  Future<String> openCount(Actor actor, String warehouseId, {List<CountExpected>? seen}) =>
      change(actor, Permission.inventoryManage, () async {
        final open = await (db.select(db.stockCounts)
              ..where((c) => c.warehouseId.equals(warehouseId) & c.status.isIn(const ['open', 'counted'])))
            .get();
        if (open.isNotEmpty) throw const RecordException(RecordError.inUse, 'count');
        final goods = seen ?? await expected(warehouseId);
        if (goods.isEmpty) throw const RecordException(RecordError.required, 'stock');
        if (goods.map((g) => g.batchId).toSet().length != goods.length) {
          throw const RecordException(RecordError.duplicate, 'batch');
        }
        final id = newId('count');
        await db.into(db.stockCounts).insert(StockCountsCompanion.insert(
            id: id,
            number: await nextNumber('count', 'CNT'),
            warehouseId: warehouseId,
            status: 'open',
            startedAt: now));
        for (final g in goods) {
          Repository.atLeast(g.quantity, 1, 'quantity');
          // A batch is of one product.
          await (db.select(db.batches)..where((b) => b.id.equals(g.batchId) & b.productId.equals(g.productId)))
              .getSingle();
          await db.into(db.stockCountItems).insert(StockCountItemsCompanion.insert(
              id: newId('item ${g.batchId}'),
              stockCountId: id,
              productId: g.productId,
              batchId: g.batchId,
              expectedQty: g.quantity));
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
    final count = await (db.select(db.stockCounts)..where((c) => c.id.equals(countId))).getSingleOrNull();
    final held = {
      if (count != null)
        for (final g in await expected(count.warehouseId)) g.batchId: g.quantity
    };
    return [
      for (final row in await query.get())
        (
          item: row.readTable(db.stockCountItems),
          productName: row.readTable(db.products).nameAr,
          batchNo: row.readTable(db.batches).batchNo,
          held: held[row.readTable(db.stockCountItems).batchId] ?? 0,
        )
    ];
  }

  /// Records what was counted. Someone who may approve posts the differences at
  /// once; anyone else leaves the count waiting for approval. So does a phone
  /// when goods moved here that it may not have known of: whether they were
  /// among those counted is for somebody to say.
  Future<void> postCount(Actor actor, String countId, Map<String, int> countedByItem) =>
      change(actor, Permission.inventoryManage, () async {
        final count = await (db.select(db.stockCounts)..where((c) => c.id.equals(countId))).getSingle();
        if (count.status != 'open') throw const RecordException(RecordError.inUse, 'count');
        final items =
            await (db.select(db.stockCountItems)..where((i) => i.stockCountId.equals(countId))).get();
        for (final item in items) {
          final counted = countedByItem[item.id];
          if (counted == null) throw const RecordException(RecordError.required, 'counted');
          Repository.atLeast(counted, 0, 'counted');
          await (db.update(db.stockCountItems)..where((i) => i.id.equals(item.id)))
              .write(StockCountItemsCompanion(countedQty: Value(counted)));
        }
        var moved = false;
        if (RunningEntry.current?.deviceId != null) {
          final held = {for (final g in await expected(count.warehouseId)) g.batchId: g.quantity};
          moved = held.length != items.length || items.any((i) => held[i.batchId] != i.expectedQty);
        }
        if (actor.may(Permission.approvalsDecide) && !moved) {
          await _applyCount(actor, count);
        } else {
          await (db.update(db.stockCounts)..where((c) => c.id.equals(countId)))
              .write(const StockCountsCompanion(status: Value('counted')));
          await log(actor, 'count.submitted', 'stock_count', countId);
        }
      });

  /// Puts right how much of one product a warehouse holds: a count of that alone.
  /// Without [batchId] it is the stock kept without a batch, there or not yet.
  /// [seen] is what was there when it was entered, if not now. Like a count, it
  /// waits for whoever may approve, and so does one from a phone whose goods
  /// have moved since.
  Future<void> correctQuantity(Actor actor,
          {required String warehouseId,
          required String productId,
          String? batchId,
          required int quantity,
          int? seen,
          String? reason}) =>
      change(actor, Permission.inventoryManage, () async {
        Repository.atLeast(quantity, 0, 'counted');
        // The count that is open would put the same difference right again.
        final open = await (db.select(db.stockCounts)
              ..where((c) => c.warehouseId.equals(warehouseId) & c.status.isIn(const ['open', 'counted'])))
            .get();
        if (open.isNotEmpty) throw const RecordException(RecordError.inUse, 'count');
        final product = await (db.select(db.products)..where((p) => p.id.equals(productId))).getSingle();
        final String batch;
        if (batchId != null) {
          // A batch is of one product.
          batch = (await (db.select(db.batches)..where((b) => b.id.equals(batchId) & b.productId.equals(productId)))
                  .getSingle())
              .id;
        } else {
          // Goods that expire come in with their date, on a purchase.
          if (product.tracksExpiry == 1) throw const RecordException(RecordError.required, 'expiry');
          batch = await catalog.batch(productId);
        }
        final account = await _warehouseAccount(warehouseId);
        final held = await _balance(account, batch), expected = seen ?? held;
        if (quantity == expected) return;
        if (held + quantity - expected < await _reserved(account, batch)) {
          throw const RecordException(RecordError.insufficientStock);
        }
        final id = newId('count');
        await db.into(db.stockCounts).insert(StockCountsCompanion.insert(
            id: id,
            number: await nextNumber('count', 'CNT'),
            warehouseId: warehouseId,
            status: 'counted',
            startedAt: now));
        await db.into(db.stockCountItems).insert(StockCountItemsCompanion.insert(
            id: newId('item $batch'),
            stockCountId: id,
            productId: productId,
            batchId: batch,
            expectedQty: expected,
            countedQty: Value(quantity),
            note: Value(Repository.optional(reason))));
        await log(actor, 'stock.corrected', 'product', productId, {'from': expected, 'to': quantity});
        if (actor.may(Permission.approvalsDecide) && held == expected) {
          await _applyCount(actor, await _waiting(id));
        } else {
          await log(actor, 'count.submitted', 'stock_count', id);
        }
      });

  /// What each warehouse holds of a product and could sell, by batch. A warehouse
  /// with none of it is there too, for goods kept without batches.
  Future<List<HeldQuantity>> quantitiesOf(String productId) async => [
        for (final r in await db.customSelect('''
SELECT w.id AS warehouse_id, w.name AS warehouse, s.batch_id, x.batch_no, x.expiry_date,
  ifnull(s.physical_qty, 0) AS qty, ifnull(s.reserved_qty, 0) AS reserved
FROM warehouses w
LEFT JOIN warehouse_stock s ON s.warehouse_id = w.id AND s.product_id = ?1 AND s.bucket = 'sellable' AND s.physical_qty <> 0
LEFT JOIN batches x ON x.id = s.batch_id
WHERE w.archived_at IS NULL AND (s.batch_id IS NOT NULL OR (SELECT tracks_expiry FROM products WHERE id = ?1) = 0)
ORDER BY w.name, x.expiry_date, x.batch_no''', variables: [Variable.withString(productId)]).get())
          (
            warehouseId: r.read<String>('warehouse_id'),
            warehouse: r.read<String>('warehouse'),
            batchId: r.read<String?>('batch_id'),
            batchNo: r.read<String?>('batch_no'),
            expiryDate: r.read<String?>('expiry_date'),
            quantity: r.read<int>('qty'),
            reserved: r.read<int>('reserved'),
          )
      ];

  Future<StockCount> _waiting(String countId) async {
    final count = await (db.select(db.stockCounts)..where((c) => c.id.equals(countId))).getSingle();
    if (count.status != 'counted') throw const RecordException(RecordError.inUse, 'decided');
    return count;
  }

  Future<void> approveCount(Actor actor, String countId) =>
      change(actor, Permission.approvalsDecide, () async => _applyCount(actor, await _waiting(countId)));

  Future<void> rejectCount(Actor actor, String countId, String reason) =>
      change(actor, Permission.approvalsDecide, () async {
        final why = Repository.need(reason, 'reason');
        await _waiting(countId);
        await (db.update(db.stockCounts)..where((c) => c.id.equals(countId)))
            .write(const StockCountsCompanion(status: Value('cancelled')));
        await log(actor, 'count.rejected', 'stock_count', countId, {'reason': why});
      });

  /// The difference is applied to today's balance, so movements made while the
  /// count was open or waiting are kept.
  Future<void> _applyCount(Actor actor, StockCount count) async {
    final items =
        await (db.select(db.stockCountItems)..where((i) => i.stockCountId.equals(count.id))).get();
    final warehouse = await _warehouseAccount(count.warehouseId);
    final adjustment = await _account('adjustment', null);
    for (final item in items) {
      final difference = item.countedQty! - item.expectedQty;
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
    await (db.update(db.stockCounts)..where((c) => c.id.equals(count.id)))
        .write(StockCountsCompanion(status: const Value('posted'), postedAt: Value(now)));
    await log(actor, 'count.posted', 'stock_count', count.id);
  }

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
