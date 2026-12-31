/// Every report is a query over the stored records and ledgers; nothing is
/// totalled or kept separately, so a report cannot disagree with them.
library;

import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'desktop_database.dart';
import 'parties.dart';

/// [money] is piasters, [date] and [time] are epoch milliseconds, [code] is a
/// stored word that [reportWord] translates.
enum ReportType { text, number, money, date, time, code }

class ReportColumn {
  const ReportColumn(this.ar, this.en, [this.type = ReportType.text, this.sum = false, this.needs]);
  final String ar, en;
  final ReportType type;

  /// Whether adding the column up means something.
  final bool sum;

  /// Left out for someone without it.
  final Permission? needs;
}

class ReportData {
  const ReportData(this.kind, this.columns, this.rows);
  final ReportKind kind;
  final List<ReportColumn> columns;
  final List<List<Object?>> rows;

  /// A total under each summable column, null elsewhere; null if none.
  List<int?>? get totals {
    if (rows.isEmpty || !columns.any((c) => c.sum)) return null;
    return [
      for (final (i, column) in columns.indexed)
        column.sum ? rows.fold<int>(0, (sum, row) => sum + ((row[i] as int?) ?? 0)) : null
    ];
  }
}

enum ReportKind {
  inventory('المخزون', 'Inventory', Permission.stockView, period: false),
  movements('حركة المخزون', 'Inventory movements', Permission.stockView),
  purchases('المشتريات', 'Purchases', Permission.purchasesView),
  sales('المبيعات', 'Sales', Permission.salesView),
  profit('الأرباح', 'Profitability', Permission.profitView),
  bestSellers('الأكثر مبيعًا', 'Best-selling products', Permission.salesView),
  slowMovers('بطيئة الحركة', 'Slow-moving products', Permission.stockView),
  expiring('قرب انتهاء الصلاحية', 'Expiring products', Permission.stockView, period: false),
  customers('العملاء', 'Customers', Permission.customersView, period: false),
  representatives('المندوبون', 'Representatives', Permission.salesView),
  collections('التحصيلات', 'Collections', Permission.salesView),
  returns('المرتجعات', 'Returns', Permission.salesView),
  expenses('المصروفات', 'Expenses', Permission.financeManage),
  settlements('التسويات اليومية', 'Daily settlements', Permission.financeManage),
  pending('في انتظار الموافقة', 'Pending approvals', Permission.approvalsDecide, period: false),
  rejected('العمليات المرفوضة', 'Rejected operations', Permission.approvalsDecide),
  sync('نشاط المزامنة', 'Synchronisation activity', Permission.devicesManage);

  const ReportKind(this.ar, this.en, this.permission, {this.period = true});
  final String ar, en;

  /// Whether the report is limited to a range of days.
  final bool period;

  /// Seeing what it is about; a report shows nothing its reader could not see elsewhere.
  final Permission permission;
}

const _words = <String, (String, String)>{
  'cash': ('نقدي', 'Cash'),
  'credit': ('آجل', 'Credit'),
  'partial': ('جزئي', 'Partial'),
  'bank_transfer': ('تحويل بنكي', 'Bank transfer'),
  'wallet': ('محفظة إلكترونية', 'E-wallet'),
  'instapay': ('إنستا باي', 'InstaPay'),
  'with_invoice': ('مع الفاتورة', 'With the invoice'),
  'sellable': ('صالح للبيع', 'Sellable'),
  'damaged': ('تالف', 'Damaged'),
  'expired': ('منتهي الصلاحية', 'Expired'),
  'quarantine': ('تحت الفحص', 'Quarantine'),
  'opening': ('رصيد أول', 'Opening'),
  'receive': ('استلام', 'Receipt'),
  'transfer': ('تحويل', 'Transfer'),
  'handover': ('تسليم لمندوب', 'Handover'),
  'return_to_warehouse': ('رجوع للمخزن', 'Back to warehouse'),
  'sale_delivery': ('تسليم بيع', 'Sale'),
  'sale_recovery': ('استرداد بضاعة', 'Recovery'),
  'customer_return': ('مرتجع عميل', 'Customer return'),
  'reclassify': ('تغيير حالة', 'Reclassified'),
  'count_adjustment': ('تسوية جرد', 'Count adjustment'),
  'supplier_return': ('مرتجع مشتريات', 'Purchase return'),
  'write_off': ('إعدام', 'Write-off'),
  'reversal': ('عكس قيد', 'Reversal'),
  'sales_invoice': ('فاتورة بيع', 'Sales invoice'),
  'collection': ('تحصيل', 'Collection'),
  'expense': ('مصروف', 'Expense'),
  'customer_request': ('طلب عميل جديد', 'New customer'),
  'settlement': ('تسوية', 'Settlement'),
  'stock_count': ('جرد', 'Stock count'),
  'stock_adjustment': ('تسوية مخزون', 'Stock adjustment'),
  'received': ('وصلت', 'Received'),
  'under_review': ('تحت المراجعة', 'Under review'),
  'clarification': ('مطلوب توضيح', 'Clarification'),
  'flagged': ('مُعلَّمة', 'Flagged'),
  'conflict': ('تعارض', 'Conflict'),
  'counted': ('تم العد', 'Counted'),
  'pending': ('منتظرة', 'Waiting'),
  'open': ('مفتوحة', 'Open'),
  'submitted': ('مُرسلة', 'Submitted'),
  'approved': ('معتمدة', 'Approved'),
  'rejected': ('مرفوضة', 'Rejected'),
  'active': ('نشط', 'Active'),
  'suspended': ('موقوف', 'Suspended'),
  'revoked': ('ملغى', 'Revoked'),
};

String reportWord(String code, bool arabic) {
  final word = _words[code];
  if (word == null) return code;
  return arabic ? word.$1 : word.$2;
}

/// The name of the place a stock account stands for, given its table alias.
String _place(String a) => '''
CASE $a.kind
  WHEN 'warehouse' THEN (SELECT name FROM warehouses WHERE id = $a.warehouse_id)
  WHEN 'representative' THEN (SELECT u.display_name FROM representatives r JOIN users u ON u.id = r.user_id
                              WHERE r.id = $a.representative_id)
  WHEN 'customer' THEN (SELECT name FROM customers WHERE id = $a.customer_id)
  WHEN 'supplier' THEN (SELECT name FROM suppliers WHERE id = $a.supplier_id)
END''';

const _rep = '(SELECT u.display_name FROM representatives r JOIN users u ON u.id = r.user_id WHERE r.id = ';

class Reports {
  Reports(this._db, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DesktopDatabase _db;
  final DateTime Function() _clock;

  /// [from] and [to] are whole days, both included; by default this month.
  Future<ReportData> run(Actor actor, ReportKind kind, {DateTime? from, DateTime? to}) async {
    requirePermission(actor.permissions, kind.permission);
    final now = _clock();
    final first = from ?? DateTime(now.year, now.month);
    final last = to ?? now;
    final start = DateTime(first.year, first.month, first.day).millisecondsSinceEpoch;
    final end = DateTime(last.year, last.month, last.day + 1).millisecondsSinceEpoch;
    final (columns, sql) = _definition(kind);
    final rows = await _db.customSelect(sql, variables: [
      if (sql.contains('?1')) Variable.withInt(start),
      if (sql.contains('?2')) Variable.withInt(end),
    ]).get();
    final shown = [
      for (final (i, c) in columns.indexed)
        if (c.needs == null || actor.may(c.needs!)) i
    ];
    return ReportData(kind, [for (final i in shown) columns[i]], [
      for (final row in rows)
        if (row.data.values.toList() case final cells) [for (final i in shown) cells[i]]
    ]);
  }

  /// Sales, cost and profit per product: posted invoices less posted returns.
  /// Prices exclude tax, and cost is what the ledger recorded on each movement.
  static const _trade = '''
WITH invoices AS (SELECT id, ifnull(op_id, number) AS goods FROM sales_invoices WHERE status = 'posted' AND issued_at >= ?1 AND issued_at < ?2),
back AS (SELECT id, ifnull(op_id, id) AS goods FROM returns WHERE status = 'posted' AND returned_at >= ?1 AND returned_at < ?2),
trade AS (
  SELECT i.product_id, i.base_qty AS qty, i.line_total - i.tax AS revenue, 0 AS cost_u
  FROM sales_invoice_items i WHERE i.invoice_id IN (SELECT id FROM invoices)
  UNION ALL
  SELECT m.product_id, 0, 0, m.qty * ifnull(m.unit_cost_u, 0) FROM inventory_movements m
  WHERE m.type = 'sale_delivery' AND m.source_id IN (SELECT goods FROM invoices)
  UNION ALL
  SELECT x.product_id, -x.base_qty, -(x.credit * 10000 / (10000 + p.tax_rate_bp)), 0
  FROM return_items x JOIN products p ON p.id = x.product_id WHERE x.return_id IN (SELECT id FROM back)
  UNION ALL
  SELECT m.product_id, 0, 0, -(m.qty * ifnull(m.unit_cost_u, 0)) FROM inventory_movements m
  WHERE m.type = 'customer_return' AND m.source_id IN (SELECT goods FROM back)
)''';

  (List<ReportColumn>, String) _definition(ReportKind kind) {
    const t = ReportType.text, n = ReportType.number, m = ReportType.money;
    const d = ReportType.date, at = ReportType.time, c = ReportType.code;
    ReportColumn col(String ar, String en, [ReportType type = t, bool sum = false]) =>
        ReportColumn(ar, en, type, sum);
    final product = col('الصنف', 'Product');
    final representative = col('المندوب', 'Representative');
    final customer = col('العميل', 'Customer');
    final number = col('الرقم', 'Number');
    final date = col('التاريخ', 'Date', at);
    switch (kind) {
      case ReportKind.inventory:
        return (
          [col('المكان', 'Place'), col('الكود', 'SKU'), product, col('الحالة', 'State', c),
            col('الكمية', 'Quantity', n, true), col('محجوز', 'Reserved', n, true),
            const ReportColumn('القيمة', 'Value', m, true, Permission.costsView)],
          '''
WITH flow AS (
  SELECT to_account_id AS account_id, product_id, qty * ifnull(unit_cost_u, 0) AS v FROM inventory_movements
  UNION ALL SELECT from_account_id, product_id, -qty * ifnull(unit_cost_u, 0) FROM inventory_movements),
worth AS (SELECT account_id, product_id, sum(v) AS v FROM flow GROUP BY 1, 2),
held AS (SELECT account_id, product_id, sum(qty) AS qty FROM stock_balances GROUP BY 1, 2)
SELECT ${_place('a')} AS c0, p.sku AS c1, p.name_ar AS c2, a.bucket AS c3, h.qty AS c4,
  ifnull((SELECT sum(r.qty) FROM stock_reservations r WHERE r.account_id = h.account_id
          AND r.product_id = h.product_id AND r.status = 'active'), 0) AS c5,
  CAST(round(ifnull(w.v, 0) / 10000.0) AS INTEGER) AS c6
FROM held h JOIN stock_accounts a ON a.id = h.account_id JOIN products p ON p.id = h.product_id
LEFT JOIN worth w ON w.account_id = h.account_id AND w.product_id = h.product_id
WHERE a.kind IN ('warehouse', 'representative') AND (h.qty <> 0 OR ifnull(w.v, 0) <> 0)
ORDER BY c0, c2'''
        );
      case ReportKind.movements:
        return (
          [date, col('الحركة', 'Movement', c), product, col('الكمية', 'Quantity', n), col('من', 'From'),
            col('إلى', 'To'), col('سجّلها', 'By')],
          '''
SELECT m.posted_at AS c0,
  CASE WHEN m.source_type = 'purchase_return' AND g.kind = 'supplier' THEN 'supplier_return' ELSE m.type END AS c1, p.name_ar AS c2, m.qty AS c3, ${_place('f')} AS c4, ${_place('g')} AS c5,
  u.display_name AS c6
FROM inventory_movements m JOIN products p ON p.id = m.product_id JOIN users u ON u.id = m.posted_by
JOIN stock_accounts f ON f.id = m.from_account_id JOIN stock_accounts g ON g.id = m.to_account_id
WHERE m.posted_at >= ?1 AND m.posted_at < ?2 ORDER BY m.posted_at, m.id'''
        );
      case ReportKind.purchases:
        // Goods received from suppliers at their cost, unless taken back since, less
        // what was returned to them: below zero, at what they gave for it.
        return (
          [number, date, col('العميل', 'Bought from'), col('المخزن', 'Warehouse'), product,
            col('الكمية', 'Quantity', n, true), col('القيمة', 'Value', m, true)],
          '''
SELECT m.source_id AS c0, m.occurred_at AS c1, s.name AS c2, w.name AS c3, p.name_ar AS c4, m.qty AS c5,
  CAST(round(m.qty * ifnull(m.unit_cost_u, 0) / 10000.0) AS INTEGER) AS c6
FROM inventory_movements m JOIN products p ON p.id = m.product_id
JOIN stock_accounts f ON f.id = m.from_account_id JOIN suppliers s ON s.id = f.supplier_id
JOIN stock_accounts t ON t.id = m.to_account_id JOIN warehouses w ON w.id = t.warehouse_id
WHERE m.type = 'receive' AND m.source_type = 'receipt' AND m.occurred_at >= ?1 AND m.occurred_at < ?2
  AND NOT EXISTS (SELECT 1 FROM inventory_movements x WHERE x.type = 'reversal' AND x.source_type = 'receipt'
                  AND x.source_id = m.source_id)
UNION ALL
SELECT b.number, b.issued_at, s.name, w.name, p.name_ar, -i.unit_qty * i.unit_factor, -i.total
FROM purchase_papers b JOIN purchase_paper_items i ON i.number = b.number JOIN products p ON p.id = i.product_id
JOIN suppliers s ON s.id = b.supplier_id JOIN warehouses w ON w.id = b.warehouse_id
WHERE b.kind = 'return' AND b.status = 'posted' AND b.issued_at >= ?1 AND b.issued_at < ?2
ORDER BY c1, c0'''
        );
      case ReportKind.sales:
        return (
          [number, date, customer, representative, col('الدفع', 'Terms', c), col('قبل الخصم', 'Subtotal', m, true),
            col('الخصم', 'Discount', m, true), col('الضريبة', 'Tax', m, true), col('الإجمالي', 'Total', m, true)],
          '''
SELECT v.number AS c0, v.issued_at AS c1, k.name AS c2, $_rep v.representative_id) AS c3, v.payment_terms AS c4,
  v.subtotal AS c5, v.discount_total AS c6, v.tax_total AS c7, v.total AS c8
FROM sales_invoices v JOIN customers k ON k.id = v.customer_id
WHERE v.status = 'posted' AND v.issued_at >= ?1 AND v.issued_at < ?2 ORDER BY v.issued_at'''
        );
      case ReportKind.profit:
        return (
          [product, col('الكمية', 'Quantity', n, true), col('صافي المبيعات', 'Net sales', m, true),
            col('التكلفة', 'Cost', m, true), col('مجمل الربح', 'Gross profit', m, true)],
          '''
$_trade
SELECT p.name_ar AS c0, sum(t.qty) AS c1, sum(t.revenue) AS c2,
  CAST(round(sum(t.cost_u) / 10000.0) AS INTEGER) AS c3,
  sum(t.revenue) - CAST(round(sum(t.cost_u) / 10000.0) AS INTEGER) AS c4
FROM trade t JOIN products p ON p.id = t.product_id GROUP BY p.id ORDER BY c4 DESC, c0'''
        );
      case ReportKind.bestSellers:
        return (
          [product, col('الكمية المباعة', 'Sold', n, true), col('صافي المبيعات', 'Net sales', m, true),
            col('عدد الفواتير', 'Invoices', n)],
          '''
SELECT p.name_ar AS c0, sum(i.base_qty) AS c1, sum(i.line_total - i.tax) AS c2, count(DISTINCT v.id) AS c3
FROM sales_invoice_items i JOIN sales_invoices v ON v.id = i.invoice_id JOIN products p ON p.id = i.product_id
WHERE v.status = 'posted' AND v.issued_at >= ?1 AND v.issued_at < ?2
GROUP BY p.id ORDER BY c1 DESC, c0 LIMIT 50'''
        );
      case ReportKind.slowMovers:
        return (
          [product, col('الرصيد', 'In stock', n), col('المباع في الفترة', 'Sold in period', n),
            col('آخر بيع', 'Last sale', d)],
          '''
SELECT c0, c1, c2, c3 FROM (
  SELECT p.name_ar AS c0,
    ifnull((SELECT sum(b.qty) FROM stock_balances b JOIN stock_accounts a ON a.id = b.account_id
            WHERE b.product_id = p.id AND a.kind IN ('warehouse', 'representative') AND a.bucket = 'sellable'), 0) AS c1,
    ifnull((SELECT sum(i.base_qty) FROM sales_invoice_items i JOIN sales_invoices v ON v.id = i.invoice_id
            WHERE i.product_id = p.id AND v.status = 'posted' AND v.issued_at >= ?1 AND v.issued_at < ?2), 0) AS c2,
    (SELECT max(v.issued_at) FROM sales_invoice_items i JOIN sales_invoices v ON v.id = i.invoice_id
     WHERE i.product_id = p.id AND v.status = 'posted') AS c3
  FROM products p WHERE p.status = 'active')
WHERE c1 > 0 ORDER BY c2 * 1.0 / c1, c1 DESC LIMIT 100'''
        );
      case ReportKind.expiring:
        final until = _clock().add(const Duration(days: 90)).toIso8601String().substring(0, 10);
        return (
          [product, col('التشغيلة', 'Batch'), col('الصلاحية', 'Expiry'), col('المكان', 'Place'),
            col('الكمية', 'Quantity', n, true)],
          '''
SELECT p.name_ar AS c0, x.batch_no AS c1, x.expiry_date AS c2, ${_place('a')} AS c3, sum(b.qty) AS c4
FROM stock_balances b JOIN stock_accounts a ON a.id = b.account_id
JOIN batches x ON x.id = b.batch_id JOIN products p ON p.id = b.product_id
WHERE a.kind IN ('warehouse', 'representative') AND a.bucket = 'sellable'
  AND x.expiry_date IS NOT NULL AND x.expiry_date <= '$until'
GROUP BY x.id, a.id HAVING sum(b.qty) > 0 ORDER BY x.expiry_date, c0'''
        );
      case ReportKind.customers:
        return (
          [col('الكود', 'Code'), customer, representative, col('حد الائتمان', 'Credit limit', m),
            col('الرصيد', 'Balance', m, true), col('آخر حركة', 'Last entry', d)],
          '''
SELECT k.code AS c0, k.name AS c1, $_rep k.representative_id) AS c2, k.credit_limit AS c3,
  b.balance AS c4, b.last AS c5
FROM customers k JOIN ($accountBalancesSql) b ON b.customer_id = k.id
WHERE k.status <> 'archived' ORDER BY c4 DESC, c1'''
        );
      case ReportKind.representatives:
        const inPeriod = '>= ?1 AND';
        return (
          [representative, col('رحلات', 'Trips', n, true), col('المبيعات', 'Sales', m, true),
            col('التحصيلات', 'Collections', m, true), col('المرتجعات', 'Returns', m, true),
            col('المصروفات', 'Expenses', m, true), col('زيارات', 'Visits', n, true),
            col('هدف المبيعات', 'Sales target', m), col('هدف التحصيل', 'Collection target', m)],
          '''
SELECT u.display_name AS c0,
  (SELECT count(*) FROM trips x WHERE x.representative_id = r.id AND x.status <> 'cancelled'
     AND x.scheduled_date >= date(?1 / 1000, 'unixepoch', 'localtime')
     AND x.scheduled_date < date(?2 / 1000, 'unixepoch', 'localtime')) AS c1,
  ifnull((SELECT sum(total) FROM sales_invoices v WHERE v.representative_id = r.id AND v.status = 'posted'
     AND v.issued_at $inPeriod v.issued_at < ?2), 0) AS c2,
  ifnull((SELECT sum(amount) FROM collections o WHERE o.representative_id = r.id AND o.status = 'posted'
     AND o.collected_at $inPeriod o.collected_at < ?2), 0)
  - ifnull((SELECT sum(t.amount) FROM customer_account_transactions t JOIN sales_invoices v ON v.id = t.source_id
     WHERE t.source_type = 'invoice' AND t.type = 'collection' AND v.representative_id = r.id
     AND v.issued_at $inPeriod v.issued_at < ?2), 0) AS c3,
  ifnull((SELECT sum(credit_total) FROM returns x WHERE x.representative_id = r.id AND x.status = 'posted'
     AND x.returned_at $inPeriod x.returned_at < ?2), 0) AS c4,
  ifnull((SELECT sum(amount) FROM expenses e WHERE e.representative_id = r.id AND e.status = 'posted'
     AND e.spent_at $inPeriod e.spent_at < ?2), 0) AS c5,
  (SELECT count(*) FROM customer_visits w WHERE w.representative_id = r.id
     AND w.checked_in_at $inPeriod w.checked_in_at < ?2) AS c6,
  r.sales_target AS c7, r.collection_target AS c8
FROM representatives r JOIN users u ON u.id = r.user_id WHERE r.archived_at IS NULL ORDER BY c2 DESC, c0'''
        );
      case ReportKind.collections:
        // Money taken with an invoice is a collection too.
        return (
          [number, date, customer, representative, col('الطريقة', 'Method', c), col('المبلغ', 'Amount', m, true)],
          '''
SELECT o.number AS c0, o.collected_at AS c1, k.name AS c2, $_rep o.representative_id) AS c3, o.method AS c4,
  o.amount AS c5
FROM collections o JOIN customers k ON k.id = o.customer_id
WHERE o.status = 'posted' AND o.collected_at >= ?1 AND o.collected_at < ?2
UNION ALL
SELECT v.number, v.issued_at, k.name, $_rep v.representative_id), 'with_invoice', -t.amount
FROM customer_account_transactions t JOIN sales_invoices v ON v.id = t.source_id
JOIN customers k ON k.id = v.customer_id
WHERE t.source_type = 'invoice' AND t.type = 'collection' AND v.issued_at >= ?1 AND v.issued_at < ?2
  AND NOT (v.status = 'reversed' AND v.representative_id IS NULL)
ORDER BY c1'''
        );
      case ReportKind.returns:
        return (
          [number, date, customer, representative, product, col('الكمية', 'Quantity', n, true),
            col('السبب', 'Reason'), col('الحالة', 'Condition', c), col('القيمة', 'Credit', m, true)],
          '''
SELECT x.number AS c0, x.returned_at AS c1, k.name AS c2, $_rep x.representative_id) AS c3, p.name_ar AS c4,
  i.base_qty AS c5, i.reason AS c6, ifnull(i.approved_condition, i.declared_condition) AS c7, i.credit AS c8
FROM returns x JOIN return_items i ON i.return_id = x.id JOIN products p ON p.id = i.product_id
JOIN customers k ON k.id = x.customer_id
WHERE x.status = 'posted' AND x.returned_at >= ?1 AND x.returned_at < ?2 ORDER BY x.returned_at'''
        );
      case ReportKind.expenses:
        return (
          [number, date, col('البند', 'Category'), representative, col('البيان', 'Description'),
            col('المبلغ', 'Amount', m, true)],
          '''
SELECT e.number AS c0, e.spent_at AS c1, g.name_ar AS c2, $_rep e.representative_id) AS c3, e.description AS c4,
  e.amount AS c5
FROM expenses e JOIN expense_categories g ON g.id = e.category_id
WHERE e.status = 'posted' AND e.spent_at >= ?1 AND e.spent_at < ?2 ORDER BY e.spent_at'''
        );
      case ReportKind.settlements:
        return (
          [number, col('الرحلة', 'Trip'), representative, col('الحالة', 'State', c),
            col('المتوقع', 'Expected', m, true), col('الفعلي', 'Counted', m, true),
            col('الفرق', 'Difference', m, true), col('آجل', 'Credit sales', m, true),
            col('مصروفات', 'Expenses', m, true), col('اعتُمدت', 'Approved', at)],
          '''
SELECT s.number AS c0, x.number AS c1, $_rep s.representative_id) AS c2, s.status AS c3, s.expected_cash AS c4,
  s.actual_cash AS c5, s.actual_cash - s.expected_cash AS c6, s.credit_sales AS c7, s.expenses_total AS c8,
  s.approved_at AS c9
FROM daily_settlements s JOIN trips x ON x.id = s.trip_id
WHERE ifnull(s.approved_at, x.updated_at) >= ?1 AND ifnull(s.approved_at, x.updated_at) < ?2
ORDER BY ifnull(s.approved_at, x.updated_at)'''
        );
      case ReportKind.pending:
        return (
          [col('النوع', 'Type', c), col('صاحبها', 'From'), date, col('الحالة', 'State', c)],
          '''
SELECT o.type AS c0, $_rep o.representative_id) AS c1, o.received_at AS c2, o.state AS c3
FROM sync_operations o
WHERE o.type IN ('sales_invoice','collection','customer_return','expense','customer_request','settlement')
  AND o.state IN ('received','under_review','clarification','flagged','conflict')
UNION ALL
SELECT 'stock_count', (SELECT name FROM warehouses WHERE id = s.warehouse_id), s.started_at, s.status
FROM stock_counts s WHERE s.status = 'counted'
UNION ALL
SELECT 'stock_adjustment', (SELECT display_name FROM users WHERE id = j.created_by), j.created_at, j.status
FROM stock_adjustments j WHERE j.status = 'pending'
ORDER BY c2'''
        );
      case ReportKind.rejected:
        return (
          [col('النوع', 'Type', c), representative, date, col('السبب', 'Reason'), col('رفضها', 'Rejected by')],
          '''
SELECT o.type AS c0, $_rep o.representative_id) AS c1, a.acted_at AS c2, a.reason AS c3, u.display_name AS c4
FROM approval_actions a JOIN approval_requests q ON q.id = a.request_id
JOIN sync_operations o ON o.op_id = q.op_id JOIN users u ON u.id = a.user_id
WHERE a."action" = 'reject' AND a.acted_at >= ?1 AND a.acted_at < ?2 ORDER BY a.acted_at'''
        );
      case ReportKind.sync:
        return (
          [col('الجهاز', 'Device'), representative, col('الحالة', 'State', c), col('آخر اتصال', 'Last seen', at),
            col('آخر مزامنة', 'Last sync', at), col('عمليات وصلت', 'Operations', n, true),
            col('تعارضات', 'Conflicts', n, true)],
          '''
SELECT g.device_code || ' · ' || g.name AS c0,
  (SELECT display_name FROM users u JOIN user_devices d ON d.user_id = u.id
   WHERE d.device_id = g.id AND d.unassigned_at IS NULL) AS c1,
  g.status AS c2, g.last_seen_at AS c3, g.last_sync_at AS c4,
  (SELECT count(*) FROM sync_operations o WHERE o.device_id = g.id AND o.received_at >= ?1 AND o.received_at < ?2) AS c5,
  (SELECT count(*) FROM sync_operations o WHERE o.device_id = g.id AND o.state = 'conflict'
     AND o.received_at >= ?1 AND o.received_at < ?2) AS c6
FROM registered_devices g ORDER BY c0'''
        );
    }
  }

  /// Posted sales per day of the range, days without sales included.
  Future<List<({DateTime day, int total})>> salesByDay(Actor actor,
      {required DateTime from, required DateTime to}) async {
    return dailyTotals(await run(actor, ReportKind.sales, from: from, to: to), from: from, to: to);
  }

  /// Adds up the last column of [report], whose second column is the time, for
  /// each day of the range.
  static List<({DateTime day, int total})> dailyTotals(ReportData report,
      {required DateTime from, required DateTime to}) {
    final totals = <DateTime, int>{};
    for (final row in report.rows) {
      final at = DateTime.fromMillisecondsSinceEpoch(row[1]! as int);
      final day = DateTime(at.year, at.month, at.day);
      totals[day] = (totals[day] ?? 0) + (row.last! as int);
    }
    return [
      for (var day = DateTime(from.year, from.month, from.day);
          !day.isAfter(to);
          day = DateTime(day.year, day.month, day.day + 1))
        (day: day, total: totals[day] ?? 0)
    ];
  }
}
