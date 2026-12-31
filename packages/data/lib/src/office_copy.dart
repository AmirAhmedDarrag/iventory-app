import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'desktop_database.dart';
import 'finance.dart';
import 'parties.dart';
import 'open.dart' show sqlText;
import 'running_entry.dart' show entriesToDecide;
import 'audit.dart';
import 'settings.dart';

/// The copy was made by a program of another version than the one reading it.
class CopyVersionException implements Exception {
  const CopyVersionException();
}

/// [packed] is JSON under gzip. [mark] changes when anything in it does.
typedef PackedCopy = ({Uint8List packed, String mark});

/// What a phone of an office user holds: the rows of the desktop's own tables
/// that this person may see, for the same pages to read. Whatever they may not
/// see is left out here, on the desktop, and never travels.
///
/// Every table is named below, in [never] or in [_take]; a test sees to it that
/// a new one is not forgotten.
class OfficeCopy {
  OfficeCopy(this._db);
  final DesktopDatabase _db;

  /// The computer's own affairs, and what no page reads.
  static const never = {
    'database_migrations', 'app_versions', 'backup_history', 'document_sequences', //
    'license_records', 'license_activation_history', 'license_audit_logs',
    'sync_sessions', 'sync_cursors', 'change_log', 'sales_promotions', 'discounts',
    // The same in every copy of the program.
    'roles', 'permissions', 'role_permissions',
  };

  /// The rest of the settings are the computer's: its certificate, its key.
  static const _settings = [
    AppSettings.businessNameKey,
    AppSettings.logoKey,
    AppSettings.paperLineKey,
    AppSettings.paperWarehouseKey,
  ];

  /// How much of the activity log travels; the page shows the latest 300.
  static const auditEntries = 500;

  /// The latest for each user, and how many changes the database had had by then.
  final _made = <String, (User, int, PackedCopy)>{};

  Future<PackedCopy> forUser(User user) async {
    // Phones ask every little while, and mostly nothing happened. All that the
    // program writes goes through this one connection, which counts it.
    final changes = (await _db.customSelect('SELECT total_changes() AS n').getSingle()).read<int>('n');
    if (_made[user.id] case (final who, final before, final copy) when who == user && before == changes) return copy;
    final copy = await _make(user);
    _made[user.id] = (user, changes, copy);
    return copy;
  }

  Future<PackedCopy> _make(User user) async {
    final actor = actorOf(user);
    final tables = await _db.transaction(() async => [
          for (final t in _take(actor))
            if (t.when) await _read(t),
        ]);
    final content = {
      'schema': desktopSchemaVersion,
      'me': {
        'id': user.id,
        'username': user.username,
        'name': user.displayName,
        'role': user.roleId,
        'permissions': [for (final p in actor.permissions) p.code],
      },
      'tables': tables,
    };
    return _pack(content);
  }

  /// Off the thread that draws: a year of work is a few megabytes. Static, so
  /// that nothing but the content goes along.
  static Future<PackedCopy> _pack(Map<String, Object?> content) => Isolate.run(() {
        final bytes = utf8.encode(jsonEncode(content));
        return (packed: Uint8List.fromList(gzip.encode(bytes)), mark: sha256.convert(bytes).toString());
      });

  /// Who the copy is for, as they stand on the desktop.
  static Actor actorIn(Map<String, Object?> copy) {
    final me = copy['me']! as Map<String, Object?>;
    final codes = (me['permissions']! as List<Object?>).toSet();
    return Actor(
        userId: me['id']! as String,
        displayName: me['name']! as String,
        role: Role.parse(me['role']! as String),
        chosen: {for (final p in Permission.values) if (codes.contains(p.code)) p});
  }

  Future<Map<String, Object?>> _read(_Part part) async {
    final table = _db.allTables.firstWhere((t) => t.actualTableName == part.table);
    final columns = [for (final c in table.$columns) c.name];
    final rows = await _db.customSelect([
      'SELECT',
      [
        for (final c in table.$columns)
          // Keys and signatures prove things to the desktop only.
          c.type == DriftSqlType.blob ? 'NULL AS "${c.name}"' : '${part.as[c.name] ?? '"${c.name}"'} AS "${c.name}"'
      ].join(', '),
      'FROM ${part.from ?? part.table}',
      if (part.where != null) 'WHERE ${part.where}',
      // Some reading goes by the order in which things were written.
      part.from == null ? 'ORDER BY rowid' : 'ORDER BY written',
    ].join(' ')).get();
    return {
      'table': part.table,
      'columns': columns,
      'rows': [for (final r in rows) [for (final c in columns) r.data[c]]],
    };
  }

  List<_Part> _take(Actor a) {
    bool may(Permission p) => a.may(p);
    final sales = may(Permission.salesView), sells = may(Permission.salesManage);
    final buys = may(Permission.purchasesView), customers = may(Permission.customersView);
    final products = may(Permission.productsView), stock = may(Permission.stockView);
    final finance = may(Permission.financeManage), costs = may(Permission.costsView);
    final reports = may(Permission.reportsView), profit = may(Permission.profitView);
    final trips = may(Permission.tripsManage), approvals = may(Permission.approvalsDecide);
    final devices = may(Permission.devicesManage), users = may(Permission.usersManage);
    final business = sales || buys || customers || products || stock || finance || costs || trips || approvals;

    // Who a customer is, everyone knows who sells to them or buys from them. What
    // is on their account is known whole to whoever works with customers. Someone
    // who only reads the sales sees them on their papers, and someone who only
    // reads the stock sees where it went: by name.
    final whole = customers || finance || trips || approvals || sells, listed = whole || buys;
    const onPaper = 'IN (SELECT customer_id FROM sales_invoices UNION SELECT customer_id FROM collections '
        'UNION SELECT customer_id FROM returns)';
    final known = sales ? 'id $onPaper' : '0';
    final theirs = whole ? null : 'customer_id $onPaper';

    final papers = sales || customers || finance || trips || approvals || profit;
    final everyMove = stock || costs || trips || approvals || reports && sales;
    final balances = stock || trips || approvals || products || sells;
    // Where the goods of the warehouses are, and no more, for whoever only sees
    // how many there are.
    const held = "account_id IN (SELECT id FROM stock_accounts WHERE kind IN ('warehouse','representative'))";
    const onSale = "account_id IN (SELECT id FROM stock_accounts WHERE kind = 'warehouse' AND bucket = 'sellable')";
    final where = stock || trips || approvals ? held : onSale;
    final sent = approvals || trips;
    final activity = devices && reports;

    return [
      _Part('application_settings', true, where: '"key" IN (${_settings.map(sqlText).join(', ')})'),
      // Everyone's name, because records carry it. Nobody's password.
      _Part('users', true, as: {
        'username': users || devices ? 'username' : 'CASE WHEN id = ${sqlText(a.userId)} THEN username ELSE id END',
        'password_hash': "''",
        'failed_logins': '0',
        'locked_until': 'NULL',
        'created_at': '0',
        'updated_at': '0',
        if (!users) 'permissions': 'NULL',
        if (!users) 'signs_in_from': "'both'",
        if (!users) 'entries_wait': '0',
      }),
      for (final table in ['categories', 'brands', 'units', 'products', 'product_units', 'batches'])
        _Part(table, business),
      _Part('product_prices', business, where: [
        'valid_to IS NULL AND kind IN (',
        [
          "''",
          if (products || sales || trips || approvals || costs) "'sale', 'min_sale'",
          if (buys) "'purchase'",
        ].join(', '),
        ')'
      ].join()),
      _Part('warehouses', business || devices),
      _Part('warehouse_locations', business),
      // The balance of an account is the same for everyone who sees one: see
      // [_bought] and [_sold].
      _Part('suppliers', business, as: {
        if (!buys && !finance) 'phone': 'NULL',
        if (!buys && !finance && !whole && !sales) 'opening_balance': '0',
      }),
      _Part('representatives', business || devices, as: {if (!devices) 'phone': 'NULL'}),

      _Part('customers', business, where: listed || stock || costs ? null : known, as: {
        if (!listed)
          for (final column in ['category', 'phone', 'phone2'])
            column: 'CASE WHEN $known THEN $column END',
        if (!listed) 'credit_limit': 'CASE WHEN $known THEN credit_limit ELSE 0 END',
      }),
      _Part('customer_addresses', listed || sales, where: listed ? null : theirs),
      if (buys && !whole)
        _Part('customer_account_transactions', true, from: _sold(sales ? onPaper : null))
      else
        _Part('customer_account_transactions', whole || sales, where: theirs),
      _Part('customer_prices', sells || trips, where: 'valid_to IS NULL'),
      _Part('customer_notes', customers),

      _Part('stock_accounts', business),
      _Part('stock_balances', balances, where: where),
      _Part('stock_reservations', balances, where: "status = 'active' AND $where"),
      // What goods cost, only to whoever may see that: all of it, or what was
      // paid to suppliers.
      _Part('inventory_movements', everyMove || buys || finance,
          where: everyMove ? null : "source_type = 'receipt'",
          as: {
            if (!costs)
              'unit_cost_u': buys || finance ? "CASE WHEN source_type = 'receipt' THEN unit_cost_u END" : 'NULL'
          }),
      for (final table in ['stock_adjustments', 'stock_adjustment_items', 'stock_counts', 'stock_count_items'])
        _Part(table, stock || approvals),

      if (papers) ...[
        _Part('sales_invoices', true),
        _Part('sales_invoice_items', true),
        _Part('invoice_payments', true),
        _Part('returns', true),
        _Part('return_items', true),
      ] else ...[
        // How fast goods go is counted from the invoices: when, and how many.
        _Part('sales_invoices', stock && reports, as: const {
          'number': 'id', 'op_id': 'NULL', 'customer_id': "''", 'representative_id': 'NULL', 'trip_id': 'NULL', //
          'payment_terms': "'cash'", 'subtotal': '0', 'discount_total': '0', 'tax_total': '0', 'total': '0', //
          'note': 'NULL',
        }),
        _Part('sales_invoice_items', stock && reports, as: const {
          'list_price': '0', 'unit_price': '0', 'discount': '0', 'tax': '0', 'line_total': '0', //
          'promotion_id': 'NULL',
        }),
      ],
      _Part('purchase_papers', buys || finance),
      _Part('purchase_paper_items', buys || finance),
      _Part('collections', sales || customers || finance || approvals),
      _Part('customer_visits', sales, as: const {'latitude': 'NULL', 'longitude': 'NULL', 'reason': 'NULL', 'note': 'NULL'}),

      _Part('trips', trips || sales || finance || approvals),
      for (final table in [
        'routes', 'route_customers', 'trip_customers', 'dispatch_orders', 'dispatch_order_items', 'stock_handovers' //
      ])
        _Part(table, trips),
      _Part('prepared_invoices', sent),
      _Part('prepared_invoice_items', sent),

      _Part('cashboxes', finance),
      _Part('cash_transactions', finance),
      _Part('expense_categories', finance || approvals),
      // The report on representatives adds up what each of them spent.
      _Part('expenses', finance || sales,
          where: finance ? null : 'representative_id IS NOT NULL', as: {if (!finance) 'description': 'NULL'}),
      _Part('vouchers', finance || customers || buys || whole || sales,
          from: finance || buys || !(whole || sales) ? null : _bought(notes: customers, goods: !costs),
          where: finance || !buys && (whole || sales)
              ? null
              : "kind IN ('', ${[
                  if (customers) "'note_from', 'note_to'",
                  if (customers || buys) "'customer_out'",
                  if (buys) "'supplier_in', 'supplier_out'",
                ].join(', ')})"),
      for (final table in ['daily_settlements', 'settlement_items', 'settlement_discrepancies']) _Part(table, finance),

      _Part('registered_devices', devices || sent),
      _Part('user_devices', devices),
      _Part('sync_operations', sent || activity, as: {if (!sent) 'payload': "'{}'", if (!sent) 'payload_sha256': "''"}),
      // Whether the photos came; the photos themselves stay on the computer.
      _Part('sync_attachments', sent, as: const {'path': 'NULL'}),
      _Part('sync_errors', sent, as: const {'detail': 'NULL'}),
      _Part('approval_requests', sent),
      _Part('approval_actions', sent),
      _Part('operation_revisions', approvals),
      // What others entered on their phones and waits to be decided, whole: who
      // decides has to see what it says. One's own is on the phone already.
      _Part('office_entries', approvals, where: '$entriesToDecide AND user_id <> ${sqlText(a.userId)}'),

      _Part('audit_logs', may(Permission.auditView),
          where: 'seq > (SELECT ifnull(max(seq), 0) - $auditEntries FROM audit_logs)',
          as: const {'detail_json': 'NULL', 'prev_hash': "''"}),
    ];
  }

  /// For who buys but does not sell: what each paper of a sale did to the
  /// account and when, without which paper it was. The account of who is
  /// [raw] is known to them already, entry by entry.
  static String _sold(String? raw) => '''
(SELECT 'sum-' || min(t.id) AS id, t.customer_id, sum(t.amount) AS amount, 'adjustment' AS type, 'sum' AS source_type,
  min(t.id) AS source_id, NULL AS reverses_id,
  CASE WHEN t.source_type IN ('opening', 'opening_change') THEN 0
    ELSE coalesce(min(v.issued_at), min(r.returned_at), min(c.collected_at), min(w.paid_at), min(t.posted_at)) END AS posted_at,
  min(t.posted_by) AS posted_by, min(t.rowid) AS written
FROM customer_account_transactions t
LEFT JOIN sales_invoices v ON t.source_type = 'invoice' AND v.id = t.source_id
LEFT JOIN returns r ON t.source_type = 'return' AND r.id = t.source_id
LEFT JOIN collections c ON t.source_type = 'collection' AND c.id = t.source_id
LEFT JOIN vouchers w ON t.source_type = 'voucher' AND w.id = t.source_id
${raw == null ? '' : 'WHERE t.customer_id NOT $raw'} GROUP BY t.customer_id, t.source_type, t.source_id HAVING sum(t.amount) <> 0
${raw == null ? '' : 'UNION ALL SELECT id, customer_id, amount, type, source_type, source_id, reverses_id, posted_at, posted_by, '
              'rowid FROM customer_account_transactions WHERE customer_id $raw'})''';

  /// For who may not see what was bought: what each receipt, return and payment
  /// did to the account and when, as if it were a voucher, without which it was.
  static String _bought({required bool notes, required bool goods}) => '''
(SELECT 'sum-' || kind || row_number() OVER (ORDER BY posted_at, party, kind, amount) AS id,
  'sum-' || row_number() OVER (ORDER BY posted_at, party, kind, amount) AS number, kind, NULL AS customer_id,
  party AS supplier_id, NULL AS category_id, amount, 'cash' AS method, NULL AS bank_reference, NULL AS description,
  'posted' AS status, posted_at AS paid_at, posted_at, posted_at AS written FROM (
    SELECT supplier_id AS party, kind, amount, posted_at FROM vouchers WHERE status = 'posted' AND supplier_id IS NOT NULL
    UNION ALL SELECT supplier_id, 'supplier_out', total, posted_at FROM purchase_papers
      WHERE kind = 'return' AND status = 'posted' AND total > 0
    ${goods ? "UNION ALL SELECT supplier_id, 'supplier_in', sum(value), min(posted) FROM ($supplierGoodsSql) "
              'GROUP BY supplier_id, number HAVING sum(value) > 0' : ''})
${notes ? "UNION ALL SELECT id, number, kind, customer_id, supplier_id, category_id, amount, method, bank_reference, description, "
              "status, paid_at, posted_at, posted_at FROM vouchers WHERE customer_id IS NOT NULL" : ''})''';

  /// Every table the copy may take something from.
  Set<String> get considered => {
        for (final part in _take(Actor(userId: '', displayName: '', role: Role.owner))) part.table,
        for (final part in _take(const Actor(userId: '', displayName: '', role: Role.representative))) part.table,
      };

  /// Puts [copy] in place of everything in [db], all of it or nothing, and
  /// leaves [db] for reading only.
  static Future<void> put(DesktopDatabase db, Map<String, Object?> copy) async {
    if (copy['schema'] != desktopSchemaVersion) throw const CopyVersionException();
    final tables = {for (final t in db.allTables) t.actualTableName: t};
    // What it leaves out is named by what it holds, and the ledgers refuse to be
    // rewritten; both rules are the desktop's, which kept them already.
    await db.customStatement('PRAGMA query_only = OFF');
    await db.customStatement('PRAGMA foreign_keys = OFF');
    try {
      await db.transaction(() async {
        final triggers = await db.customSelect("SELECT name, sql FROM sqlite_master WHERE type = 'trigger'").get();
        for (final t in triggers) {
          await db.customStatement('DROP TRIGGER "${t.read<String>('name')}"');
        }
        for (final name in tables.keys) {
          if (never.contains(name)) continue;
          // The phone's own are not in any copy.
          await db.customStatement(
              name == 'office_entries' ? "DELETE FROM office_entries WHERE device_id <> ''" : 'DELETE FROM "$name"');
        }
        for (final part in (copy['tables']! as List<Object?>).cast<Map<String, Object?>>()) {
          final table = tables[part['table']];
          if (table == null || never.contains(table.actualTableName)) throw const CopyVersionException();
          final columns = (part['columns']! as List<Object?>).cast<String>();
          final blobs = [
            for (final name in columns)
              (table.columnsByName[name] ?? (throw const CopyVersionException())).type == DriftSqlType.blob
          ];
          final sql = 'INSERT INTO "${table.actualTableName}" (${columns.map((c) => '"$c"').join(', ')}) '
              'VALUES (${List.filled(columns.length, '?').join(', ')})';
          await db.batch((b) {
            for (final row in (part['rows']! as List<Object?>).cast<List<Object?>>()) {
              b.customStatement(sql, [for (final (i, value) in row.indexed) blobs[i] ? Uint8List(0) : value]);
            }
          });
        }
        // The pages about money expect the office's own two boxes.
        final finance = Finance(db, AuditTrail(db));
        await finance.mainBox();
        await finance.bankBox();
        for (final r in await db.select(db.representatives).get()) {
          await finance.custodyBox(r.id);
        }
        for (final t in triggers) {
          await db.customStatement(t.read<String>('sql'));
        }
      });
    } finally {
      await db.customStatement('PRAGMA foreign_keys = ON');
      await readOnly(db);
    }
  }

  /// Leaves nothing of anyone's in [db].
  static Future<void> clear(DesktopDatabase db) =>
      put(db, const {'schema': desktopSchemaVersion, 'tables': <Object?>[]});

  /// Nothing may be written on the phone but what [PhoneQueue] will send: the
  /// next copy would wipe it out.
  static Future<void> readOnly(DesktopDatabase db) => db.customStatement('PRAGMA query_only = ON');
}

/// [as] gives a column another value than its own. [from] is rows made in place
/// of the table's, with `written` to order them by.
class _Part {
  const _Part(this.table, this.when, {this.where, this.from, this.as = const {}});
  final String table;
  final bool when;
  final String? where;
  final String? from;
  final Map<String, String> as;
}
