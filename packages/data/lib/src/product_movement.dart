import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'inventory.dart';
import 'statements.dart';

enum ProductEntry { sale, returned, purchase, sentBack, other }

/// One paper that changed how much of a product is held, in the warehouses and
/// with the representatives together. [party] is the customer or the supplier,
/// [by] the representative who sold it. [change] is in base units, less than
/// zero when it went out, and [value] is what it was sold, credited or bought for.
typedef ProductLine = ({
  int at,
  ProductEntry entry,

  /// The ledger's own word, for [ProductEntry.other].
  String type,
  String party,

  /// The customer's or the supplier's id, and the invoice's; empty when there is none.
  String partyId,
  String source,
  String by,
  String number,
  int change,
  int value,
  int balance,
});

/// What is held of a product, in base units, and what it is worth at cost.
/// [average], [last] and [price] are for one base unit.
typedef ProductValue = ({
  String id,
  String name,
  String sku,
  String unit,
  int quantity,
  int value,
  int? average,
  int? last,
  int? price,
});

typedef ProductMovement = ({int before, List<ProductLine> lines, int balance});

/// What one customer took: [quantity] and [value] less what they gave back.
typedef ProductTaker = ({String id, String party, int papers, int quantity, int value, int last});

extension ProductMovements on Inventory {
  /// Every paper a product went in or out on. One that was reversed, or
  /// replaced by a correction, is left out with its reversal. Goods moving
  /// between the warehouse and a representative are held all along.
  Future<ProductMovement> productMovement(String productId, {DateTime? from, DateTime? to}) async {
    final rows = await db.customSelect('''
WITH m AS (
  -- A sale from the office is written under its number, one from a phone under the operation that brought it.
  SELECT CASE WHEN v.id IS NOT NULL THEN 'invoice' WHEN r.id IS NOT NULL THEN 'return' ELSE x.source_type END AS source_type,
    coalesce(v.id, r.id, x.source_id) AS source,
    x.rowid AS place, x.type, x.occurred_at, ifnull(x.unit_cost_u, 0) AS cost_u,
    x.qty * ((t.kind IN ('warehouse','representative')) - (f.kind IN ('warehouse','representative'))) AS change,
    coalesce(f.supplier_id, t.supplier_id) AS supplier_id
  FROM inventory_movements x
  JOIN stock_accounts f ON f.id = x.from_account_id JOIN stock_accounts t ON t.id = x.to_account_id
  LEFT JOIN sales_invoices v ON x.source_type = 'invoice' AND (v.number = x.source_id OR v.id = x.source_id)
    OR x.source_type = 'operation' AND v.op_id = x.source_id
  LEFT JOIN returns r ON x.source_type = 'operation' AND r.op_id = x.source_id
  WHERE x.product_id = ?1 AND (t.kind IN ('warehouse','representative')) <> (f.kind IN ('warehouse','representative'))),
g AS (
  SELECT source_type, source, min(place) AS place, min(type) AS type, min(occurred_at) AS at, sum(change) AS change,
    CAST(round(sum(change * cost_u) / 10000.0) AS INTEGER) AS cost, max(supplier_id) AS supplier_id
  FROM m GROUP BY source_type, source HAVING sum(change) <> 0)
SELECT g.source_type, g.type, g.change, coalesce(v.issued_at, r.returned_at, g.at) AS at,
  coalesce(v.number, r.number, CASE WHEN length(g.source) > 24 THEN '' ELSE g.source END) AS number,
  coalesce(c.name, s.name, '') AS party, coalesce(c.id, s.id, '') AS party_id, g.source, ifnull(u.display_name, '') AS by,
  CASE g.source_type
    WHEN 'invoice' THEN CASE v.status WHEN 'rejected' THEN 0 ELSE (SELECT sum(i.line_total) FROM sales_invoice_items i WHERE i.invoice_id = v.id AND i.product_id = ?1) END
    WHEN 'return' THEN (SELECT sum(i.credit) FROM return_items i WHERE i.return_id = r.id AND i.product_id = ?1)
    WHEN 'receipt' THEN g.cost
    WHEN 'purchase_return' THEN (SELECT sum(i.total) FROM purchase_paper_items i WHERE i.number = g.source AND i.product_id = ?1) END AS value
FROM g
LEFT JOIN sales_invoices v ON g.source_type = 'invoice' AND v.id = g.source
LEFT JOIN returns r ON g.source_type = 'return' AND r.id = g.source
LEFT JOIN customers c ON c.id = coalesce(v.customer_id, r.customer_id)
LEFT JOIN suppliers s ON s.id = g.supplier_id
LEFT JOIN representatives p ON p.id = coalesce(v.representative_id, r.representative_id)
LEFT JOIN users u ON u.id = p.user_id
-- What happened at the same moment stays as it was recorded.
ORDER BY 4, g.place''', variables: [Variable.withString(productId)]).get();
    final start = from == null ? null : dayStart(from), end = to == null ? null : dayStart(to, 1);
    var before = 0, balance = 0;
    final lines = <ProductLine>[];
    for (final r in rows) {
      final at = r.read<int>('at'), change = r.read<int>('change');
      if (end != null && at >= end) continue;
      balance += change;
      if (start != null && at < start) {
        before = balance;
        continue;
      }
      lines.add((
        at: at,
        entry: switch (r.read<String>('source_type')) {
          'invoice' => ProductEntry.sale,
          'return' => ProductEntry.returned,
          'receipt' => ProductEntry.purchase,
          'purchase_return' => ProductEntry.sentBack,
          _ => ProductEntry.other,
        },
        type: r.read<String>('type'),
        party: r.read<String>('party'),
        partyId: r.read<String>('party_id'),
        source: r.read<String>('source'),
        by: r.read<String>('by'),
        number: r.read<String>('number'),
        change: change,
        value: r.read<int?>('value') ?? 0,
        balance: balance,
      ));
    }
    return (before: before, lines: lines, balance: balance);
  }

  /// What is held of every product, in the warehouses and with the
  /// representatives together, at the average it was bought for.
  Future<List<ProductValue>> valuation() async => [
        for (final r in await db.customSelect('''
SELECT p.id, p.name_ar AS name, p.sku, n.name_ar AS unit, ifnull(h.qty, 0) AS qty, ifnull(h.value, 0) AS value,
  (SELECT m.unit_cost_u FROM inventory_movements m WHERE m.product_id = p.id AND m.type = 'receive'
     AND NOT EXISTS (SELECT 1 FROM inventory_movements z WHERE z.type = 'reversal' AND z.source_type = m.source_type
                     AND z.source_id = m.source_id)
   ORDER BY m.occurred_at DESC, m.id DESC LIMIT 1) AS last,
  (SELECT x.amount FROM product_units u JOIN product_prices x ON x.product_unit_id = u.id AND x.kind = 'sale' AND x.valid_to IS NULL
   WHERE u.product_id = p.id AND u.factor = 1 AND u.archived_at IS NULL) AS price
FROM products p JOIN units n ON n.id = p.base_unit_id
LEFT JOIN (SELECT product_id, sum(change) AS qty, sum(change * cost_u) AS value FROM (
    SELECT x.product_id, ifnull(x.unit_cost_u, 0) AS cost_u,
      x.qty * ((t.kind IN ('warehouse','representative')) - (f.kind IN ('warehouse','representative'))) AS change
    FROM inventory_movements x JOIN stock_accounts f ON f.id = x.from_account_id JOIN stock_accounts t ON t.id = x.to_account_id)
  GROUP BY product_id) h ON h.product_id = p.id
WHERE p.status <> 'archived' OR ifnull(h.qty, 0) <> 0
ORDER BY p.name_ar''').get())
          (
            id: r.read<String>('id'),
            name: r.read<String>('name'),
            sku: r.read<String>('sku'),
            unit: r.read<String>('unit'),
            quantity: r.read<int>('qty'),
            value: divideRounded(r.read<int>('value'), 10000),
            // Nothing left: what it cost last is the best that can be said.
            average: r.read<int>('qty') > 0
                ? divideRounded(divideRounded(r.read<int>('value'), r.read<int>('qty')), 10000)
                : r.read<int?>('last') == null
                    ? null
                    : divideRounded(r.read<int>('last'), 10000),
            last: r.read<int?>('last') == null ? null : divideRounded(r.read<int>('last'), 10000),
            price: r.read<int?>('price'),
          )
      ];
}

/// Who took the product, whoever took most first.
List<ProductTaker> takersOf(ProductMovement movement) {
  final takers = <String, ProductTaker>{};
  for (final l in movement.lines) {
    if (l.entry != ProductEntry.sale && l.entry != ProductEntry.returned) continue;
    final was = takers[l.partyId], sale = l.entry == ProductEntry.sale;
    takers[l.partyId] = (
      id: l.partyId,
      party: l.party,
      papers: (was?.papers ?? 0) + (sale ? 1 : 0),
      quantity: (was?.quantity ?? 0) - l.change,
      value: (was?.value ?? 0) + (sale ? l.value : -l.value),
      last: l.at,
    );
  }
  return takers.values.toList()..sort((a, b) => b.quantity.compareTo(a.quantity));
}
