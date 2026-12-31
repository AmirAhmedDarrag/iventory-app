import 'package:drift/drift.dart';

import 'accounts.dart';
import 'desktop_database.dart';
import 'records.dart';

/// Someone to buy from or sell to.
typedef Party = ({String id, String name});

/// Stock entered from Excel without a supplier is received from this name, to
/// whom nothing is owed. It is nobody, and no customer.
const openingStockSupplier = 'رصيد أول المدة';

/// Everyone dealt with is a customer, with one account. Whoever goods were
/// received from has a row among the suppliers as well, under the same id: it is
/// what the goods and what was paid for them hang on.
extension Parties on Repository {
  Future<List<Party>> _parties(String statuses) async => [
        for (final r in await db
            .customSelect('SELECT id, name FROM customers WHERE status IN ($statuses) ORDER BY name')
            .get())
          (id: r.read<String>('id'), name: r.read<String>('name'))
      ];

  /// Whoever goods can be bought from: also those who may not be sold to now.
  Future<List<Party>> sellers() => _parties("'active', 'blocked'");
  Future<List<Party>> buyers() => _parties("'active'");

  /// What is owed to [id] for goods, less what was returned to them or paid;
  /// with [before], only what had been entered by then.
  Future<int> owedForGoods(String id, {int? before}) async {
    final row = await db.customSelect(
        'SELECT balance AS n FROM (${supplierBalancesSql(before == null ? '1' : 'posted < $before')}) WHERE id = ?',
        variables: [Variable.withString(id)]).getSingleOrNull();
    return row?.read<int>('n') ?? 0;
  }

  /// Makes ready to receive goods from the customer [id]. Call inside a
  /// transaction whose permission has been checked.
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
  }

  /// Puts the supplier [id] among the customers, unless they are there already.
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
SELECT s.id AS supplier_id, m.id AS line, m.source_id AS number, m.occurred_at AS at, m.posted_at AS posted,
  m.product_id, m.qty, ifnull(m.unit_cost_u, 0) AS cost_u,
  CAST(round(m.qty * ifnull(m.unit_cost_u, 0) / 10000.0) AS INTEGER) AS value
FROM inventory_movements m
JOIN stock_accounts f ON f.id = m.from_account_id JOIN suppliers s ON s.id = f.supplier_id
WHERE m.type = 'receive' AND m.source_type = 'receipt' AND s.name <> '$openingStockSupplier'
  AND NOT EXISTS (SELECT 1 FROM inventory_movements r WHERE r.type = 'reversal' AND r.source_type = 'receipt'
                  AND r.source_id = m.source_id)''';

/// What is owed to each supplier for goods (`id`, `balance`, `last`), less what
/// was returned or paid, by what was entered (`posted`) as [where] says.
String supplierBalancesSql([String where = '1']) => '''
SELECT x.id, x.opening_balance + ifnull(e.value, 0) AS balance, e.last FROM suppliers x
LEFT JOIN (SELECT supplier_id, sum(value) AS value, max(at) AS last FROM (
  SELECT supplier_id, value, at, posted FROM ($supplierGoodsSql)
  UNION ALL SELECT supplier_id, CASE kind WHEN 'supplier_in' THEN amount ELSE -amount END, paid_at, posted_at
    FROM vouchers WHERE status = 'posted' AND supplier_id IS NOT NULL
  UNION ALL SELECT supplier_id, -total, issued_at, posted_at FROM purchase_papers
    WHERE kind = 'return' AND status = 'posted') WHERE $where GROUP BY supplier_id) e ON e.supplier_id = x.id''';

/// The account of everyone (`customer_id`, `balance`, `last`): what they owe,
/// less than zero when it is owed to them.
final accountBalancesSql = '''
SELECT c.id AS customer_id, ifnull(l.balance, 0) - ifnull(b.balance, 0) AS balance,
  nullif(max(ifnull(l.last_posted_at, 0), ifnull(b.last, 0)), 0) AS last
FROM customers c LEFT JOIN customer_balances l ON l.customer_id = c.id
LEFT JOIN (${supplierBalancesSql()}) b ON b.id = c.id''';
