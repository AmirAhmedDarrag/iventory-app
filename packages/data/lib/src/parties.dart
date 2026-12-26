import 'package:drift/drift.dart';

import 'accounts.dart';
import 'desktop_database.dart';
import 'records.dart';

/// Someone to buy from or sell to. [other] when they are only in the other list
/// so far: a customer to buy from, or a supplier to sell to.
typedef Party = ({String id, String name, bool other});

/// Stock entered from Excel without a supplier is received from this name, to
/// whom nothing is owed.
const openingStockSupplier = 'رصيد أول المدة';

/// One and the same shop may be a customer and a supplier. It then has a row in
/// each list under one id, so it is entered once and its name stays the same.
extension Parties on Repository {
  Future<List<Party>> _parties(String sql) async => [
        for (final r in await db.customSelect(sql).get())
          (id: r.read<String>('id'), name: r.read<String>('name'), other: r.read<int>('other') == 1)
      ];

  /// Suppliers, and the customers who are not suppliers yet.
  Future<List<Party>> sellers() => _parties('''
SELECT id, name, 0 AS other FROM suppliers WHERE archived_at IS NULL
UNION ALL SELECT id, name, 1 FROM customers WHERE status = 'active' AND id NOT IN (SELECT id FROM suppliers)
ORDER BY other, name''');

  /// Customers, and the suppliers who are not customers yet.
  Future<List<Party>> buyers() => _parties('''
SELECT id, name, 0 AS other FROM customers WHERE status = 'active'
UNION ALL SELECT id, name, 1 FROM suppliers WHERE archived_at IS NULL AND id NOT IN (SELECT id FROM customers)
ORDER BY other, name''');

  /// What is owed to each supplier: goods received, less what was returned or paid. Less
  /// than zero when they owe it.
  Future<Map<String, int>> supplierBalances() async => {
        for (final r in await db.customSelect('''
SELECT x.id, x.opening_balance + ifnull(g.value, 0) + ifnull(v.value, 0) - ifnull(b.value, 0) AS balance FROM suppliers x
LEFT JOIN (SELECT supplier_id, sum(value) AS value FROM ($supplierGoodsSql) GROUP BY supplier_id) g ON g.supplier_id = x.id
LEFT JOIN (SELECT supplier_id, sum(CASE kind WHEN 'supplier_in' THEN amount ELSE -amount END) AS value
  FROM vouchers WHERE status = 'posted' GROUP BY supplier_id) v ON v.supplier_id = x.id
LEFT JOIN (SELECT supplier_id, sum(total) AS value FROM purchase_papers
  WHERE kind = 'return' AND status = 'posted' GROUP BY supplier_id) b ON b.supplier_id = x.id''').get())
          r.read<String>('id'): r.read<int>('balance')
      };

  /// Makes the customer [id] a supplier too, unless they are one already.
  /// Call inside a transaction whose permission has been checked.
  Future<void> asSupplier(Actor actor, String id) async {
    final old = await (db.select(db.suppliers)..where((x) => x.id.equals(id))).getSingleOrNull();
    if (old != null) {
      if (old.archivedAt == null) return;
      await (db.update(db.suppliers)..where((x) => x.id.equals(id)))
          .write(SuppliersCompanion(archivedAt: const Value(null), updatedAt: Value(now)));
      return log(actor, 'supplier.restored', 'supplier', id);
    }
    final customer = await (db.select(db.customers)..where((c) => c.id.equals(id))).getSingleOrNull();
    if (customer == null) throw const RecordException(RecordError.invalid, 'supplier');
    await db.into(db.suppliers).insert(
        SuppliersCompanion.insert(id: id, name: customer.name, phone: Value(customer.phone), updatedAt: now));
    await log(actor, 'supplier.created', 'supplier', id);
  }

  /// Makes the supplier [id] a customer too, unless they are one already.
  /// Call inside a transaction whose permission has been checked.
  Future<void> asCustomer(Actor actor, String id) async {
    final old = await (db.select(db.customers)..where((c) => c.id.equals(id))).getSingleOrNull();
    if (old != null) {
      if (old.status != 'archived') return;
      await (db.update(db.customers)..where((c) => c.id.equals(id)))
          .write(CustomersCompanion(status: const Value('active'), updatedAt: Value(now)));
      return log(actor, 'customer.active', 'customer', id);
    }
    final supplier = await (db.select(db.suppliers)..where((x) => x.id.equals(id))).getSingleOrNull();
    if (supplier == null) throw const RecordException(RecordError.notFound, 'missing');
    await db.into(db.customers).insert(CustomersCompanion.insert(
        id: id,
        code: await nextNumber('customer', 'CUS'),
        name: supplier.name,
        phone: Value(supplier.phone),
        status: 'active',
        createdAt: now,
        updatedAt: now));
    await log(actor, 'customer.created', 'customer', id);
  }
}

/// Every line received from a supplier at its cost, but for receipts taken back
/// and opening stock.
const supplierGoodsSql = '''
SELECT s.id AS supplier_id, m.id AS line, m.source_id AS number, m.occurred_at AS at, m.product_id, m.qty,
  ifnull(m.unit_cost_u, 0) AS cost_u, CAST(round(m.qty * ifnull(m.unit_cost_u, 0) / 10000.0) AS INTEGER) AS value
FROM inventory_movements m
JOIN stock_accounts f ON f.id = m.from_account_id JOIN suppliers s ON s.id = f.supplier_id
WHERE m.type = 'receive' AND m.source_type = 'receipt' AND s.name <> '$openingStockSupplier'
  AND NOT EXISTS (SELECT 1 FROM inventory_movements r WHERE r.type = 'reversal' AND r.source_type = 'receipt'
                  AND r.source_id = m.source_id)''';
