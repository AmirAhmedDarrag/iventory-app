import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'desktop_database.dart';
import 'records.dart';

/// One way of selling or buying a product: piece, box, carton.
class UnitInput {
  const UnitInput({required this.unitId, required this.factor, this.barcode, this.salePrice, this.minSalePrice});
  final String unitId;

  /// Base units held by one of this unit.
  final int factor;
  final String? barcode;
  final int? salePrice;
  final int? minSalePrice;
}

class ProductInput {
  const ProductInput({
    required this.sku,
    required this.nameAr,
    this.nameEn,
    this.categoryId,
    this.brandId,
    this.taxRateBp = 0,
    this.minStock = 0,
    this.tracksExpiry = false,
    required this.units,
  });
  final String sku;
  final String nameAr;
  final String? nameEn;
  final String? categoryId;
  final String? brandId;
  final int taxRateBp;

  /// In base units.
  final int minStock;
  final bool tracksExpiry;

  /// The first entry is the base unit and has factor 1.
  final List<UnitInput> units;
}

/// Units run from the base one up.
typedef InvoiceProduct = ({Product product, List<ProductUnitDetail> units});
typedef ProductUnitDetail = ({ProductUnit unit, Unit kind, int? salePrice, int? minSalePrice});

/// A product as a list shows it: [price] is for one [unit], and [available] is
/// what every warehouse together may sell, in base units.
typedef ProductSummary = ({Product product, String? category, String unit, int? price, int available});

class Catalog extends Repository {
  Catalog(super.db, super.audit, {super.clock});

  static const defaultBatch = '-';

  /// Adds a unit, or renames the one with [id].
  Future<String> saveUnit(Actor actor,
          {required String nameAr, required String nameEn, required String symbol, String? id}) =>
      change(actor, Permission.catalogManage, () async {
        final old = id;
        if (old != null) {
          await (db.update(db.units)..where((u) => u.id.equals(old))).write(UnitsCompanion(
              nameAr: Value(Repository.need(nameAr, 'nameAr')),
              nameEn: Value(Repository.need(nameEn, 'nameEn')),
              symbol: Value(Repository.need(symbol, 'symbol')),
              updatedAt: Value(now)));
          await log(actor, 'unit.updated', 'unit', old);
          return old;
        }
        final fresh = newId('item');
        await db.into(db.units).insert(UnitsCompanion.insert(
            id: fresh,
            nameAr: Repository.need(nameAr, 'nameAr'),
            nameEn: Repository.need(nameEn, 'nameEn'),
            symbol: Repository.need(symbol, 'symbol'),
            updatedAt: now));
        await log(actor, 'unit.created', 'unit', fresh);
        return fresh;
      });

  Future<List<Unit>> units() => (db.select(db.units)..orderBy([(u) => OrderingTerm.asc(u.nameAr)])).get();

  /// Refused while any product is counted or sold in it, even one archived.
  Future<void> removeUnit(Actor actor, String id) => change(actor, Permission.catalogManage, () async {
        if (!await deleteUnused(() async {
          await (db.delete(db.units)..where((u) => u.id.equals(id))).go();
        })) {
          throw const RecordException(RecordError.inUse, 'unit');
        }
        await log(actor, 'unit.deleted', 'unit', id);
      });

  Future<String> saveCategory(Actor actor, String name, {String? id}) =>
      change(actor, Permission.catalogManage, () async {
        final old = id;
        if (old != null) {
          await (db.update(db.categories)..where((c) => c.id.equals(old)))
              .write(CategoriesCompanion(nameAr: Value(Repository.need(name, 'name')), updatedAt: Value(now)));
          await log(actor, 'category.updated', 'category', old);
          return old;
        }
        final fresh = newId('item');
        await db.into(db.categories).insert(
            CategoriesCompanion.insert(id: fresh, nameAr: Repository.need(name, 'name'), updatedAt: now));
        await log(actor, 'category.created', 'category', fresh);
        return fresh;
      });

  Future<String> saveBrand(Actor actor, String name, {String? id}) =>
      change(actor, Permission.catalogManage, () async {
        final old = id;
        if (old != null) {
          await (db.update(db.brands)..where((b) => b.id.equals(old)))
              .write(BrandsCompanion(nameAr: Value(Repository.need(name, 'name')), updatedAt: Value(now)));
          await log(actor, 'brand.updated', 'brand', old);
          return old;
        }
        final fresh = newId('item');
        await db
            .into(db.brands)
            .insert(BrandsCompanion.insert(id: fresh, nameAr: Repository.need(name, 'name'), updatedAt: now));
        await log(actor, 'brand.created', 'brand', fresh);
        return fresh;
      });

  /// Its products stay, without a category.
  Future<void> removeCategory(Actor actor, String id) => change(actor, Permission.catalogManage, () async {
        await (db.update(db.products)..where((p) => p.categoryId.equals(id)))
            .write(ProductsCompanion(categoryId: const Value(null), updatedAt: Value(now)));
        await (db.update(db.categories)..where((c) => c.parentId.equals(id)))
            .write(CategoriesCompanion(parentId: const Value(null), updatedAt: Value(now)));
        await (db.delete(db.categories)..where((c) => c.id.equals(id))).go();
        await log(actor, 'category.deleted', 'category', id);
      });

  /// Its products stay, without a brand.
  Future<void> removeBrand(Actor actor, String id) => change(actor, Permission.catalogManage, () async {
        await (db.update(db.products)..where((p) => p.brandId.equals(id)))
            .write(ProductsCompanion(brandId: const Value(null), updatedAt: Value(now)));
        await (db.delete(db.brands)..where((b) => b.id.equals(id))).go();
        await log(actor, 'brand.deleted', 'brand', id);
      });

  Future<List<Category>> categories() =>
      (db.select(db.categories)..orderBy([(c) => OrderingTerm.asc(c.nameAr)])).get();
  Future<List<Brand>> brands() => (db.select(db.brands)..orderBy([(b) => OrderingTerm.asc(b.nameAr)])).get();

  /// Creates a product, or updates the one with [id].
  ///
  /// Stock is counted in the base unit. With [changeUnits] another unit may take
  /// its place, and the size of a larger one may change, after goods have moved:
  /// the count stays the same number, and papers keep the units they were
  /// written with.
  Future<String> saveProduct(Actor actor, ProductInput input, {String? id, bool changeUnits = false}) =>
      change(actor, Permission.catalogManage, () async {
        final sku = Repository.need(input.sku, 'sku');
        final nameAr = Repository.need(input.nameAr, 'nameAr');
        Repository.atLeast(input.taxRateBp, 0, 'taxRate');
        Repository.atLeast(input.minStock, 0, 'minStock');
        if (input.units.isEmpty || input.units.first.factor != 1) {
          throw const RecordException(RecordError.invalid, 'units');
        }
        if (input.units.map((u) => u.unitId).toSet().length != input.units.length) {
          throw const RecordException(RecordError.duplicate, 'units');
        }

        final sameSku = await (db.select(db.products)..where((p) => p.sku.equals(sku))).getSingleOrNull();
        if (sameSku != null && sameSku.id != id) throw const RecordException(RecordError.duplicate, 'sku');

        final existing =
            id == null ? null : await (db.select(db.products)..where((p) => p.id.equals(id))).getSingle();
        if (!changeUnits && existing != null && existing.baseUnitId != input.units.first.unitId) {
          throw const RecordException(RecordError.inUse, 'units');
        }
        final productId = id ?? newId('product');
        final row = ProductsCompanion(
          id: Value(productId),
          sku: Value(sku),
          nameAr: Value(nameAr),
          nameEn: Value(Repository.optional(input.nameEn)),
          categoryId: Value(input.categoryId),
          brandId: Value(input.brandId),
          baseUnitId: Value(input.units.first.unitId),
          taxRateBp: Value(input.taxRateBp),
          minStock: Value(input.minStock),
          tracksBatches: Value(input.tracksExpiry ? 1 : 0),
          tracksExpiry: Value(input.tracksExpiry ? 1 : 0),
          status: Value(existing?.status ?? 'active'),
          createdAt: Value(existing?.createdAt ?? now),
          updatedAt: Value(now),
        );
        if (existing == null) {
          await db.into(db.products).insert(row);
          await db.into(db.batches).insert(BatchesCompanion.insert(
              id: newId('batch'), productId: productId, batchNo: defaultBatch, createdAt: now));
        } else {
          await (db.update(db.products)..where((p) => p.id.equals(productId))).write(row);
        }
        await _saveUnits(actor, productId, input.units, changeUnits: changeUnits);
        await log(actor, existing == null ? 'product.created' : 'product.updated', 'product', productId);
        return productId;
      });

  Future<void> _saveUnits(Actor actor, String productId, List<UnitInput> inputs, {required bool changeUnits}) async {
    final current = await (db.select(db.productUnits)..where((u) => u.productId.equals(productId))).get();
    final byUnit = {for (final u in current) u.unitId: u};
    // Units taken off the product stay in the database for old documents. First,
    // so that another may take over the barcode.
    final kept = {for (final u in inputs) u.unitId};
    for (final removed in current.where((u) => !kept.contains(u.unitId))) {
      await (db.update(db.productUnits)..where((u) => u.id.equals(removed.id)))
          .write(ProductUnitsCompanion(archivedAt: Value(now), barcode: const Value(null), updatedAt: Value(now)));
    }
    for (final input in inputs) {
      Repository.atLeast(input.factor, 1, 'factor');
      final old = byUnit[input.unitId];
      if (!changeUnits && old != null && old.factor != input.factor && await _hasMovements(productId)) {
        throw const RecordException(RecordError.inUse, 'factor');
      }
      final barcode = Repository.optional(input.barcode);
      if (barcode != null) {
        final other =
            await (db.select(db.productUnits)..where((u) => u.barcode.equals(barcode))).getSingleOrNull();
        if (other != null && other.id != old?.id) throw const RecordException(RecordError.duplicate, 'barcode');
      }
      final unitRowId = old?.id ?? newId('unit ${input.unitId}');
      await db.into(db.productUnits).insertOnConflictUpdate(ProductUnitsCompanion.insert(
            id: unitRowId,
            productId: productId,
            unitId: input.unitId,
            factor: input.factor,
            barcode: Value(barcode),
            archivedAt: const Value(null),
            updatedAt: now,
          ));
      await _setPrice(actor, unitRowId, 'sale', input.salePrice);
      await _setPrice(actor, unitRowId, 'min_sale', input.minSalePrice);
    }
  }

  /// Prices are closed and replaced, never edited, so the history stays.
  Future<void> _setPrice(Actor actor, String productUnitId, String kind, int? amount) async {
    if (amount != null) Repository.atLeast(amount, 0, 'price');
    final open = await (db.select(db.productPrices)
          ..where((p) => p.productUnitId.equals(productUnitId) & p.kind.equals(kind) & p.validTo.isNull()))
        .getSingleOrNull();
    if (open?.amount == amount) return;
    if (open != null) {
      await (db.update(db.productPrices)..where((p) => p.id.equals(open.id)))
          .write(ProductPricesCompanion(validTo: Value(now), updatedAt: Value(now)));
    }
    if (amount != null) {
      await db.into(db.productPrices).insert(ProductPricesCompanion.insert(
          id: newId(),
          productUnitId: productUnitId,
          kind: kind,
          amount: amount,
          validFrom: now,
          createdBy: actor.userId,
          updatedAt: now));
    }
  }

  Future<bool> _hasMovements(String productId) async =>
      (await (db.select(db.inventoryMovements)
                ..where((m) => m.productId.equals(productId))
                ..limit(1))
              .get())
          .isNotEmpty;

  Future<void> setArchived(Actor actor, String productId, {required bool archived}) =>
      change(actor, Permission.catalogManage, () async {
        await (db.update(db.products)..where((p) => p.id.equals(productId))).write(
            ProductsCompanion(status: Value(archived ? 'archived' : 'active'), updatedAt: Value(now)));
        await log(actor, archived ? 'product.archived' : 'product.restored', 'product', productId);
      });

  /// Deletes a product nothing was ever done with; otherwise archives it.
  Future<Removal> removeProduct(Actor actor, String id) => change(actor, Permission.catalogManage, () async {
        final gone = !await phonesOut() &&
            await deleteUnused(() async {
              final units = db.selectOnly(db.productUnits)
                ..addColumns([db.productUnits.id])
                ..where(db.productUnits.productId.equals(id));
              await (db.delete(db.customerPrices)..where((p) => p.productUnitId.isInQuery(units))).go();
              await (db.delete(db.productPrices)..where((p) => p.productUnitId.isInQuery(units))).go();
              await (db.delete(db.productUnits)..where((u) => u.productId.equals(id))).go();
              await (db.delete(db.batches)..where((b) => b.productId.equals(id))).go();
              await (db.delete(db.products)..where((p) => p.id.equals(id))).go();
            });
        if (!gone) {
          await setArchived(actor, id, archived: true);
          return Removal.archived;
        }
        await log(actor, 'product.deleted', 'product', id);
        return Removal.deleted;
      });

  /// Matches name, SKU or an exact barcode.
  Future<List<Product>> products({String search = '', bool includeArchived = false}) {
    final text = search.trim();
    final query = db.select(db.products)..orderBy([(p) => OrderingTerm.asc(p.nameAr)]);
    if (!includeArchived) query.where((p) => p.status.isNotValue('archived'));
    if (text.isNotEmpty) {
      final like = '%$text%';
      query.where((p) =>
          p.nameAr.like(like) |
          p.nameEn.like(like) |
          p.sku.like(like) |
          existsQuery(db.select(db.productUnits)
            ..where((u) => u.productId.equalsExp(p.id) & u.barcode.equals(text))));
    }
    return query.get();
  }

  /// The number after the last one used as a code, to offer for a new product.
  /// On a phone, in its own [series]: what others add meanwhile is not known there.
  Future<String> nextSku({String? series}) async {
    if (series != null) {
      final row = await db.customSelect(
          "SELECT max(CAST(substr(sku, length(?1) + 2) AS INTEGER)) AS n FROM products WHERE sku LIKE ?1 || '-%'",
          variables: [Variable.withString(series)]).getSingle();
      return '$series-${((row.read<int?>('n') ?? 0) + 1).toString().padLeft(3, '0')}';
    }
    final row = await db.customSelect(
        "SELECT max(CAST(sku AS INTEGER)) AS n FROM products WHERE sku NOT GLOB '*[^0-9]*' AND length(sku) BETWEEN 1 AND 9")
        .getSingle();
    return '${(row.read<int?>('n') ?? 1000) + 1}';
  }

  /// Every product that may be bought or sold, with its units and their prices,
  /// to be searched as an invoice is written.
  Future<List<InvoiceProduct>> forInvoices() async {
    final units = <String, List<ProductUnitDetail>>{};
    final prices = <String, Map<String, int>>{};
    for (final p in await (db.select(db.productPrices)..where((p) => p.validTo.isNull())).get()) {
      (prices[p.productUnitId] ??= {})[p.kind] = p.amount;
    }
    for (final row in await (db.select(db.productUnits)
            .join([innerJoin(db.units, db.units.id.equalsExp(db.productUnits.unitId))])
          ..where(db.productUnits.archivedAt.isNull())
          ..orderBy([OrderingTerm.asc(db.productUnits.factor)]))
        .get()) {
      final unit = row.readTable(db.productUnits);
      (units[unit.productId] ??= []).add((
        unit: unit,
        kind: row.readTable(db.units),
        salePrice: prices[unit.id]?['sale'],
        minSalePrice: prices[unit.id]?['min_sale'],
      ));
    }
    return [
      for (final p in await products())
        if (p.status == 'active' && units.containsKey(p.id)) (product: p, units: units[p.id]!)
    ];
  }

  /// [products] with their price and stock.
  /// What is available is over all warehouses, or in [warehouseId].
  Future<List<ProductSummary>> list({String search = '', bool includeArchived = false, String? warehouseId}) async {
    final found = await products(search: search, includeArchived: includeArchived);
    final details = {
      for (final r in await db.customSelect('''
SELECT p.id, c.name_ar AS category, ifnull(n.name_ar, '') AS unit, x.amount AS price,
  ifnull((SELECT sum(s.physical_qty - s.reserved_qty) FROM warehouse_stock s
          WHERE s.product_id = p.id AND s.bucket = 'sellable' AND (?1 = '' OR s.warehouse_id = ?1)), 0) AS available
FROM products p
LEFT JOIN categories c ON c.id = p.category_id
LEFT JOIN product_units u ON u.product_id = p.id AND u.factor = 1 AND u.archived_at IS NULL
LEFT JOIN units n ON n.id = u.unit_id
LEFT JOIN product_prices x ON x.product_unit_id = u.id AND x.kind = 'sale' AND x.valid_to IS NULL''',
          variables: [Variable.withString(warehouseId ?? '')]).get())
        r.read<String>('id'): r
    };
    return [
      for (final p in found)
        if (details[p.id] case final r?)
          (
            product: p,
            category: r.read<String?>('category'),
            unit: r.read<String>('unit'),
            price: r.read<int?>('price'),
            available: r.read<int>('available'),
          )
    ];
  }

  /// Base unit first, then by size.
  Future<List<ProductUnitDetail>> unitsOf(String productId) async {
    final rows = await (db.select(db.productUnits).join(
            [innerJoin(db.units, db.units.id.equalsExp(db.productUnits.unitId))])
          ..where(db.productUnits.productId.equals(productId) & db.productUnits.archivedAt.isNull())
          ..orderBy([OrderingTerm.asc(db.productUnits.factor)]))
        .get();
    final result = <ProductUnitDetail>[];
    for (final row in rows) {
      final unit = row.readTable(db.productUnits);
      final prices = await (db.select(db.productPrices)
            ..where((p) => p.productUnitId.equals(unit.id) & p.validTo.isNull()))
          .get();
      int? price(String kind) => prices.where((p) => p.kind == kind).firstOrNull?.amount;
      result.add((
        unit: unit,
        kind: row.readTable(db.units),
        salePrice: price('sale'),
        minSalePrice: price('min_sale')
      ));
    }
    return result;
  }

  /// The batch with this number, creating it if it is new. Null or empty number
  /// means the product's untracked default batch.
  Future<String> batch(String productId, {String? number, String? expiryDate}) async {
    final batchNo = Repository.optional(number) ?? defaultBatch;
    final found = await (db.select(db.batches)
          ..where((b) => b.productId.equals(productId) & b.batchNo.equals(batchNo)))
        .getSingleOrNull();
    if (found != null) {
      if (expiryDate != null && found.expiryDate != expiryDate) {
        throw const RecordException(RecordError.invalid, 'expiry');
      }
      return found.id;
    }
    final id = newId('batch');
    await db.into(db.batches).insert(BatchesCompanion.insert(
        id: id, productId: productId, batchNo: batchNo, expiryDate: Value(expiryDate), createdAt: now));
    return id;
  }
}
