import 'package:drift/drift.dart';

import 'desktop_database.dart';
import 'running_entry.dart' show entriesToDecide;

typedef LowStock = ({String productName, int quantity, int minimum});
typedef ExpiringStock = ({String productName, String batchNo, String expiryDate, int quantity});

class DashboardFigures {
  const DashboardFigures({
    required this.inventoryValue,
    required this.products,
    required this.warehouses,
    required this.customers,
    required this.representatives,
    required this.todaySales,
    required this.monthSales,
    required this.todayCollections,
    required this.pendingApprovals,
    required this.activeTrips,
    required this.lowStock,
    required this.expiring,
  });

  /// Piasters, at moving average cost.
  final int inventoryValue;
  final int products;
  final int warehouses;
  final int customers;
  final int representatives;
  final int todaySales;
  final int monthSales;
  final int todayCollections;
  final int pendingApprovals;
  final int activeTrips;
  final List<LowStock> lowStock;
  final List<ExpiringStock> expiring;
}

/// Every figure is a query over stored records; nothing is kept separately.
class Dashboard {
  Dashboard(this._db, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DesktopDatabase _db;
  final DateTime Function() _clock;

  Future<int> _number(String sql, [List<Object> values = const []]) async {
    final row = await _db.customSelect(sql, variables: [
      for (final v in values) v is int ? Variable.withInt(v) : Variable.withString(v as String)
    ]).getSingle();
    return row.read<int?>('n') ?? 0;
  }

  Future<DashboardFigures> load({int expiryWindowDays = 30}) async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    final month = DateTime(now.year, now.month).millisecondsSinceEpoch;
    final until = DateTime(now.year, now.month, now.day + expiryWindowDays);
    final untilText = until.toIso8601String().substring(0, 10);

    // Value of goods we still own, in warehouses or with representatives: what
    // came in minus what went out, at the cost recorded on each movement.
    final value = await _number('''
SELECT sum(((t.kind IN ('warehouse', 'representative')) - (f.kind IN ('warehouse', 'representative'))) * m.qty * ifnull(m.unit_cost_u, 0)) AS n
FROM inventory_movements m
JOIN stock_accounts f ON f.id = m.from_account_id
JOIN stock_accounts t ON t.id = m.to_account_id''');

    final low = await _db.customSelect('''
SELECT p.name_ar, p.min_stock, ifnull(sum(s.physical_qty - s.reserved_qty), 0) AS qty
FROM products p
LEFT JOIN warehouse_stock s ON s.product_id = p.id AND s.bucket = 'sellable'
WHERE p.status = 'active' AND p.min_stock > 0
GROUP BY p.id HAVING qty < p.min_stock ORDER BY qty * 1.0 / p.min_stock''').get();

    final expiring = await _db.customSelect('''
SELECT p.name_ar, x.batch_no, x.expiry_date, sum(s.physical_qty) AS qty
FROM warehouse_stock s
JOIN batches x ON x.id = s.batch_id
JOIN products p ON p.id = s.product_id
WHERE s.bucket = 'sellable' AND x.expiry_date IS NOT NULL AND x.expiry_date <= ?
GROUP BY x.id HAVING qty > 0 ORDER BY x.expiry_date''', variables: [Variable.withString(untilText)]).get();

    return DashboardFigures(
      inventoryValue: (value / 10000).round(),
      products: await _number("SELECT count(*) AS n FROM products WHERE status = 'active'"),
      warehouses: await _number('SELECT count(*) AS n FROM warehouses WHERE archived_at IS NULL'),
      customers: await _number("SELECT count(*) AS n FROM customers WHERE status = 'active'"),
      representatives: await _number(
          'SELECT count(*) AS n FROM representatives r JOIN users u ON u.id = r.user_id '
          'WHERE r.archived_at IS NULL AND u.is_active = 1'),
      todaySales: await _number(
          "SELECT sum(total) AS n FROM sales_invoices WHERE status = 'posted' AND issued_at >= ?", [today]),
      monthSales: await _number(
          "SELECT sum(total) AS n FROM sales_invoices WHERE status = 'posted' AND issued_at >= ?", [month]),
      todayCollections: await _number(
          "SELECT sum(amount) AS n FROM collections WHERE status = 'posted' AND collected_at >= ?", [today]),
      pendingApprovals: await _number(
          'SELECT (SELECT count(*) FROM sync_operations WHERE type IN '
          "('sales_invoice','collection','customer_return','expense','customer_request','settlement') "
          "AND state IN ('received','under_review','clarification','flagged','conflict')) "
          "+ (SELECT count(*) FROM stock_counts WHERE status = 'counted') "
          "+ (SELECT count(*) FROM stock_adjustments WHERE status = 'pending') "
          '+ (SELECT count(*) FROM office_entries WHERE $entriesToDecide) AS n'),
      activeTrips: await _number(
          "SELECT count(*) AS n FROM trips WHERE status IN ('loading','in_progress','returned','settling')"),
      lowStock: [
        for (final r in low)
          (productName: r.read<String>('name_ar'), quantity: r.read<int>('qty'), minimum: r.read<int>('min_stock'))
      ],
      expiring: [
        for (final r in expiring)
          (
            productName: r.read<String>('name_ar'),
            batchNo: r.read<String>('batch_no'),
            expiryDate: r.read<String>('expiry_date'),
            quantity: r.read<int>('qty')
          )
      ],
    );
  }
}
