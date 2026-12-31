import 'package:drift/drift.dart';

import 'desktop_database.dart';
import 'parties.dart';
import 'settings.dart';

/// Everything one representative's phone needs to work without the desktop.
/// Keys of each row are the column names of the phone's tables.
class FieldSnapshot {
  FieldSnapshot(this.db, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;
  final DesktopDatabase db;
  final DateTime Function() _clock;

  static const _expenseCategories = {
    'exp-fuel': ('وقود', 'Fuel'),
    'exp-meals': ('وجبات', 'Meals'),
    'exp-fees': ('رسوم وكارتة', 'Fees and tolls'),
    'exp-repairs': ('صيانة', 'Repairs'),
    'exp-other': ('أخرى', 'Other'),
  };

  Future<Map<String, Object?>> forRepresentative(String representativeId) => db.transaction(() async {
        final now = _clock().toUtc().millisecondsSinceEpoch;
        for (final MapEntry(key: id, value: names) in _expenseCategories.entries) {
          await db.customStatement(
              'INSERT OR IGNORE INTO expense_categories (id, name_ar, name_en, updated_at) VALUES (?,?,?,?)',
              [id, names.$1, names.$2, now]);
        }

        Future<List<Map<String, Object?>>> rows(String sql, [List<Object> args = const []]) async => [
              for (final row in await db
                  .customSelect(sql, variables: [for (final a in args) Variable(a)])
                  .get())
                row.data
            ];
        final rep = [representativeId];

        final terms = (await rows(
                'SELECT max_discount_bp, may_override_price, may_sell_on_credit, sales_target, collection_target '
                'FROM representatives WHERE id = ?',
                rep))
            .single;
        final trips = await rows(
            '''
SELECT id, number, route_id, scheduled_date, status FROM trips
WHERE representative_id = ? AND status IN ('planned','loading','in_progress','returned')
ORDER BY status = 'planned', scheduled_date LIMIT 1''',
            rep);
        final tripId = trips.firstOrNull?['id'] as String? ?? '';

        // Customers assigned to this representative, and whoever is on the trip.
        const mine = "SELECT id FROM customers WHERE status <> 'archived' AND "
            '(representative_id = ? OR id IN (SELECT customer_id FROM trip_customers WHERE trip_id = ?))';
        final who = [representativeId, tripId];

        return {
          'takenAt': now,
          // Printed at the top of receipts.
          'business': await AppSettings(db).read(AppSettings.businessNameKey),
          'paper': await (() async {
            final head = await AppSettings(db).paperHead();
            final from = !head.warehouse || tripId.isEmpty
                ? const <Map<String, Object?>>[]
                : await rows(
                    'SELECT w.name FROM trips t JOIN warehouses w ON w.id = t.warehouse_id WHERE t.id = ?', [tripId]);
            return {'line': head.line, 'logo': head.logo, 'warehouse': from.firstOrNull?['name']};
          })(),
          // With what the office last wrote about each one.
          'operations': await rows(
              'SELECT o.op_id, o.state, (SELECT a.reason FROM approval_actions a '
              'JOIN approval_requests r ON r.id = a.request_id WHERE r.op_id = o.op_id AND a.reason IS NOT NULL '
              "AND a.\"action\" IN ('request_clarification','reject','flag') "
              'ORDER BY a.acted_at DESC, a.id DESC LIMIT 1) AS reason '
              'FROM sync_operations o WHERE o.representative_id = ?',
              rep),
          'loads': [
            for (final order in await rows(
                "SELECT id, number, trip_id, status FROM dispatch_orders WHERE trip_id = ? AND status = 'handed_over' ORDER BY number",
                [tripId]))
              {
                ...order,
                'items': await rows(
                    'SELECT i.product_id, i.batch_id, p.name_ar AS name, i.loaded_qty AS quantity '
                    'FROM dispatch_order_items i JOIN products p ON p.id = i.product_id '
                    'WHERE i.dispatch_order_id = ? AND i.loaded_qty > 0 ORDER BY p.name_ar',
                    [order['id']! as String]),
                'confirmed': (await rows(
                        "SELECT 1 AS yes FROM sync_operations WHERE type = 'load_confirmation' "
                        "AND json_extract(payload, '\$.dispatchOrderId') = ? LIMIT 1",
                        [order['id']! as String]))
                    .isNotEmpty,
              }
          ],
          'terms': terms,
          'units': await rows('SELECT id, name_ar, name_en, symbol FROM units'),
          'categories': await rows('SELECT id, parent_id, name_ar, name_en FROM categories'),
          'products': await rows(
              'SELECT id, sku, name_ar, name_en, category_id, base_unit_id, tax_rate_bp, tracks_batches, status '
              'FROM products'),
          'productUnits': await rows(
              'SELECT id, product_id, unit_id, factor, barcode, is_default_sale FROM product_units '
              'WHERE archived_at IS NULL'),
          'batches': await rows('SELECT id, product_id, batch_no, expiry_date FROM batches'),
          // Purchase prices stay on the desktop.
          'prices': await rows(
              'SELECT id, product_unit_id, NULL AS customer_id, kind, amount, min_qty, valid_from, valid_to '
              "FROM product_prices WHERE kind IN ('sale','min_sale') AND valid_to IS NULL "
              "UNION ALL SELECT id, product_unit_id, customer_id, 'customer', amount, 1, valid_from, valid_to "
              'FROM customer_prices WHERE customer_id IN ($mine)',
              who),
          'customers': await rows(
              'SELECT c.id, c.code, c.name, c.category, c.phone, a.address, a.latitude, a.longitude, '
              'c.credit_limit, c.status FROM customers c LEFT JOIN customer_addresses a '
              'ON a.customer_id = c.id AND a.is_primary = 1 WHERE c.id IN ($mine)',
              who),
          'balances': await rows(
              'SELECT customer_id, balance AS posted_balance, $now AS as_of FROM ($accountBalancesSql) '
              'WHERE customer_id IN ($mine) AND balance <> 0',
              who),
          'history': await rows(
              'SELECT id, customer_id, type AS kind, source_id AS number, amount, posted_at AS occurred_at '
              'FROM customer_account_transactions WHERE customer_id IN ($mine) '
              // What was bought from them is one figure: its papers stay on the desktop.
              "UNION ALL SELECT 'bought-' || id, id, 'bought', '', -balance, last "
              'FROM (${supplierBalancesSql()}) WHERE id IN ($mine) AND balance <> 0 AND last IS NOT NULL '
              'ORDER BY occurred_at DESC LIMIT 500',
              [...who, ...who]),
          'expenseCategories':
              await rows('SELECT id, name_ar, name_en FROM expense_categories WHERE archived_at IS NULL'),
          'trip': trips.firstOrNull == null
              ? null
              : {
                  ...trips.first,
                  'customers': await rows(
                      'SELECT customer_id, visit_order FROM trip_customers WHERE trip_id = ? ORDER BY visit_order',
                      [tripId]),
                },
          // Made out at the office, to be delivered and confirmed on this trip.
          'prepared': [
            for (final invoice in await rows(
                'SELECT p.id, p.number, p.customer_id, p.total, p.note FROM prepared_invoices p '
                'JOIN trips t ON t.id = p.trip_id '
                "WHERE p.trip_id = ? AND p.status = 'prepared' AND t.status <> 'returned' ORDER BY p.number",
                [tripId]))
              {
                ...invoice,
                'items': await rows(
                    'SELECT product_id, product_unit_id, unit_qty, list_price, unit_price, price_source, discount '
                    'FROM prepared_invoice_items WHERE prepared_id = ? ORDER BY line_no',
                    [invoice['id']! as String]),
              }
          ],
          'stock': await rows(
              'SELECT product_id, batch_id, bucket, qty FROM representative_stock '
              'WHERE representative_id = ? AND qty > 0',
              rep),
          'movements': await rows(
              'SELECT m.id, m.type, m.product_id, m.batch_id, '
              'CASE WHEN t.representative_id = ?1 THEN t.bucket ELSE f.bucket END AS bucket, '
              'CASE WHEN t.representative_id = ?1 THEN m.qty ELSE -m.qty END AS qty_delta, '
              'm.source_type, m.source_id, m.occurred_at FROM inventory_movements m '
              'JOIN stock_accounts f ON f.id = m.from_account_id JOIN stock_accounts t ON t.id = m.to_account_id '
              'WHERE f.representative_id = ?1 OR t.representative_id = ?1 '
              'ORDER BY m.posted_at DESC LIMIT 500',
              rep),
        };
      });
}
