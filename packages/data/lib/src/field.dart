/// The representative's working day on the phone, without the desktop.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'representative_database.dart';
import 'payment.dart';

enum FieldError {
  required,
  invalid,
  noPrice,
  outOfStock,

  /// Enough pieces, but no batch holds the whole cartons asked for.
  outOfWholeUnits,
  discountLimit,
  belowMinimum,
  creditNotAllowed,
  creditLimit,
  priceNotAllowed,
  customerNotActive,
  tooMuchReturned,
  notSetUp,

  /// The phone's location is switched off.
  locationOff,

  /// The application may not use the location, or only roughly.
  locationDenied,

  /// It is on and allowed, and the phone could not tell where it is.
  locationUnknown,
}

class FieldException implements Exception {
  const FieldException(this.error, [this.detail]);
  final FieldError error;
  final String? detail;
  @override
  String toString() => 'FieldException(${error.name}${detail == null ? '' : ': $detail'})';
}

/// The signed part of an outbox row.
typedef OperationHeader = ({
  String opId,
  String deviceId,
  String representativeId,
  String? tripId,
  int deviceSeq,
  String type,
  int schemaVersion,
  int createdAt,
  String payloadSha256,
});

typedef OperationSigner = Future<List<int>> Function(OperationHeader header);

/// Where the phone was, how many metres it may be off, and when it was measured.
/// [mock] when another application made the place up.
typedef Place = ({double latitude, double longitude, double accuracy, int at, bool mock});

/// Finds the place, or throws a [FieldException] that says what is in the way.
typedef Locator = Future<Place> Function();

typedef FieldCustomer = ({
  LocalCustomer customer,
  int balance,
  bool visited,
  int? visitOrder,

  /// An invoice from the office waits to be delivered here.
  bool hasInvoice,
});
typedef SaleUnit = ({String id, String name, int factor, String? barcode, bool isDefault});

/// Something that can be sold. [available] is in base units, expired batches excluded.
typedef SaleProduct = ({String id, String sku, String name, int taxRateBp, int available, List<SaleUnit> units});

class SaleLine {
  const SaleLine(
      {required this.productId,
      required this.unitId,
      required this.quantity,
      this.price,
      this.discount = 0,
      this.office});
  final String productId;

  /// The product unit, not the unit of measure.
  final String unitId;
  final int quantity;

  /// Set only to override the price the rules give.
  final int? price;
  final int discount;

  /// The line of an invoice the office prepared: its price and discount stand,
  /// and [price] and [discount] are not used.
  final OfficeLine? office;
}

typedef OfficeLine = ({String productId, String unitId, int quantity, int listPrice, int unitPrice, String source, int discount});

/// An invoice printed at the office that this representative is to deliver.
typedef OfficeInvoice = ({String id, String number, String customerId, int total, String? note, List<OfficeLine> lines});

typedef PricedLine = ({Price price, int unitPrice, LineAmounts amounts, SaleProduct product, SaleUnit unit});

typedef ReturnLine = ({String productId, int quantity, String reason, String condition});

typedef CustodyLine = ({String productId, String batchId, String name, String batchNo, int quantity});

typedef ReturnedLine = ({String name, int quantity, int credit, String reason});

typedef StockLine = ({
  String productId,
  String name,
  int sellable,
  int quarantine,
  int damaged,
  int received,
  int sold,
  int returned,
});

typedef Activity = ({String kind, String number, String customer, int amount, int at, String state, String id, String opId,
  String? reason,
});

typedef DayFigures = ({
  int sales,
  int collections,
  int monthSales,
  int monthCollections,
  int returns,
  int expenses,
  int pending,
  int stockPieces,
  int customers,
  int visited,
  int? salesTarget,
  int? collectionTarget,
  LocalTrip? trip,
  int? downloadedAt,
});

class FieldBook {
  FieldBook(this.db, {required OperationSigner sign, required Locator locate, DateTime Function()? clock})
      : _sign = sign,
        _locate = locate,
        _clock = clock ?? DateTime.now;

  final RepresentativeDatabase db;
  final OperationSigner _sign;
  final Locator _locate;
  final DateTime Function() _clock;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;
  static String _id() => const Uuid().v7();

  String get _today => _clock().toIso8601String().substring(0, 10);
  int get _midnight {
    final now = _clock();
    return DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
  }

  Future<List<Map<String, Object?>>> _rows(String sql, [List<Object?> args = const []]) async => [
        for (final row in await db.customSelect(sql, variables: [for (final a in args) Variable(a)]).get())
          row.data
      ];

  Future<int> _sum(String sql, [List<Object?> args = const []]) async =>
      (await _rows(sql, args)).single.values.first as int? ?? 0;

  Future<void> _insert(String table, Map<String, Object?> row) => db.customInsert(
      'INSERT INTO $table (${row.keys.map((k) => '"$k"').join(',')}) '
      'VALUES (${List.filled(row.length, '?').join(',')})',
      variables: [for (final v in row.values) Variable(v)]);

  // ---------------------------------------------------------------- Download

  static const _tables = {
    'units': ('local_units', ['id', 'name_ar', 'name_en', 'symbol']),
    'categories': ('local_categories', ['id', 'parent_id', 'name_ar', 'name_en']),
    'products': (
      'local_products',
      ['id', 'sku', 'name_ar', 'name_en', 'category_id', 'base_unit_id', 'tax_rate_bp', 'tracks_batches', 'status']
    ),
    'productUnits': ('local_product_units', ['id', 'product_id', 'unit_id', 'factor', 'barcode', 'is_default_sale']),
    'batches': ('local_batches', ['id', 'product_id', 'batch_no', 'expiry_date']),
    'prices': (
      'local_prices',
      ['id', 'product_unit_id', 'customer_id', 'kind', 'amount', 'min_qty', 'valid_from', 'valid_to']
    ),
    'customers': (
      'local_customers',
      ['id', 'code', 'name', 'category', 'phone', 'address', 'latitude', 'longitude', 'credit_limit', 'status']
    ),
    'balances': ('local_customer_balances', ['customer_id', 'posted_balance', 'as_of']),
    'history': ('local_customer_history', ['id', 'customer_id', 'kind', 'number', 'amount', 'occurred_at']),
    'expenseCategories': ('local_expense_categories', ['id', 'name_ar', 'name_en']),
  };

  /// Goods the desktop's ledger does not show as gone: not received yet, or
  /// received but impossible to record there.
  static const _stockPending =
      "(SELECT op_id FROM sync_outbox WHERE transfer_state <> 'received' OR review_state = 'conflict')";

  /// Money the desktop has not posted: everything not yet decided.
  static const _moneyPending =
      "(SELECT op_id FROM sync_outbox WHERE review_state IS NULL OR review_state NOT IN ('approved','rejected'))";

  /// Replaces the reference data, then puts back the effect of everything the
  /// desktop has not received yet, so nothing sold is sellable again.
  Future<void> applySnapshot(Map<String, Object?> data) => db.transaction(() async {
        List<Map<String, Object?>> list(Object? value) => (value! as List).cast<Map<String, Object?>>();

        // New customers requested here are unknown to the desktop until it receives them.
        final requested = await _rows("SELECT * FROM local_customers WHERE status = 'pending_approval' "
            'AND id IN (SELECT entity FROM (SELECT json_extract(payload, \'\$.id\') AS entity FROM sync_outbox '
            "WHERE type = 'customer_request' AND transfer_state <> 'received'))");

        for (final op in list(data['operations'])) {
          await db.customStatement(
              'UPDATE sync_outbox SET review_state = ?, review_reason = ? WHERE op_id = ?',
              [op['state'], op['reason'], op['op_id']]);
        }

        final confirmed = {
          for (final row in await _rows('SELECT id, confirmed_at FROM local_dispatch_orders WHERE confirmed_at IS NOT NULL'))
            row['id']! as String: row['confirmed_at']! as int
        };
        await db.customStatement('DELETE FROM local_dispatch_orders');
        for (final load in list(data['loads'])) {
          await _insert('local_dispatch_orders', {
            for (final c in ['id', 'number', 'trip_id', 'status']) c: load[c],
            'items_json': jsonEncode(load['items']),
            'confirmed_at': confirmed[load['id']] ?? (load['confirmed'] == true ? _now : null),
          });
        }

        for (final MapEntry(key: key, value: (table, columns)) in _tables.entries) {
          await db.customStatement('DELETE FROM $table');
          for (final row in list(data[key])) {
            await _insert(table, {for (final c in columns) c: row[c]});
          }
        }
        for (final row in requested) {
          await db.customStatement('DELETE FROM local_customers WHERE id = ?', [row['id']]);
          await _insert('local_customers', row);
        }

        await db.customStatement('DELETE FROM local_trips');
        if (data['trip'] case final Map<String, Object?> trip) {
          await _insert('local_trips', {
            for (final c in ['id', 'number', 'route_id', 'scheduled_date', 'status']) c: trip[c],
            'customers_json': jsonEncode(trip['customers']),
          });
        }

        await db.customStatement("DELETE FROM local_inventory_movements WHERE origin = 'server'");
        for (final row in list(data['movements'])) {
          await _insert('local_inventory_movements', {...row, 'origin': 'server'});
        }
        await db.customStatement('DELETE FROM local_stock');
        for (final row in list(data['stock'])) {
          await _insert('local_stock', row);
        }
        for (final m in await _rows(
            "SELECT * FROM local_inventory_movements WHERE origin = 'device' AND source_id IN $_stockPending "
            'ORDER BY occurred_at, id')) {
          // The desktop may have taken goods back that it did not know were sold.
          await _adjust(m['product_id']! as String, m['batch_id']! as String, m['bucket']! as String,
              m['qty_delta']! as int,
              clamp: true);
        }

        final terms = data['terms']! as Map<String, Object?>;
        await db.update(db.localUser).write(LocalUserCompanion(
              maxDiscountBp: Value(terms['max_discount_bp']! as int),
              mayOverridePrice: Value(terms['may_override_price']! as int),
              maySellOnCredit: Value(terms['may_sell_on_credit']! as int),
            ));
        for (final key in ['sales_target', 'collection_target']) {
          await db.setSetting(key, '${terms[key] ?? ''}');
        }
        // An older desktop does not send it; keep what is known.
        if (data['business'] case final String name) await db.setSetting('business_name', name);
        if (data['paper'] case final Map<String, Object?> paper) {
          for (final key in ['line', 'logo', 'warehouse']) {
            await db.setSetting('paper_$key', '${paper[key] ?? ''}');
          }
        }
        // An older desktop has none.
        await db.setSetting(_preparedKey, jsonEncode(data['prepared'] ?? const <Object?>[]));
        await db.setSetting('downloaded_at', '${data['takenAt']}');
      });

  /// What stands at the top of a receipt. The logo is empty or a PNG as base64.
  Future<({String? business, String line, String logo, String warehouse})> paperHead() async => (
        business: await businessName(),
        line: await db.setting('paper_line') ?? '',
        logo: await db.setting('paper_logo') ?? '',
        warehouse: await db.setting('paper_warehouse') ?? '',
      );

  static const _preparedKey = 'prepared_invoices';

  /// Invoices from the office not delivered yet, for one customer or for all.
  Future<List<OfficeInvoice>> prepared({String? customerId}) async {
    final stored = await db.setting(_preparedKey);
    if (stored == null) return const [];
    final delivered = {
      for (final row in await _rows("SELECT json_extract(payload, '\$.preparedId') AS id FROM sync_outbox "
          "WHERE type = 'sales_invoice'"))
        row['id']
    };
    return [
      for (final v in (jsonDecode(stored) as List).cast<Map<String, Object?>>())
        if (!delivered.contains(v['id']) && (customerId == null || v['customer_id'] == customerId))
          (
            id: v['id']! as String,
            number: v['number']! as String,
            customerId: v['customer_id']! as String,
            total: v['total']! as int,
            note: v['note'] as String?,
            lines: [
              for (final i in (v['items']! as List).cast<Map<String, Object?>>())
                (
                  productId: i['product_id']! as String,
                  unitId: i['product_unit_id']! as String,
                  quantity: i['unit_qty']! as int,
                  listPrice: i['list_price']! as int,
                  unitPrice: i['unit_price']! as int,
                  source: i['price_source']! as String,
                  discount: i['discount']! as int,
                )
            ],
          )
    ];
  }

  /// Whose name stands on a receipt, if the desktop has said.
  Future<String?> businessName() => db.setting('business_name');

  Future<void> _adjust(String productId, String batchId, String bucket, int delta, {bool clamp = false}) async {
    final held = await _sum('SELECT sum(qty) FROM local_stock WHERE product_id = ? AND batch_id = ? AND bucket = ?',
        [productId, batchId, bucket]);
    var next = held + delta;
    if (next < 0) {
      if (!clamp) throw const FieldException(FieldError.outOfStock);
      next = 0;
    }
    await db.customStatement(
        'INSERT OR REPLACE INTO local_stock (product_id, batch_id, bucket, qty) VALUES (?,?,?,?)',
        [productId, batchId, bucket, next]);
  }

  Future<void> _move(
      String type, String productId, String batchId, String bucket, int delta, String opId) async {
    await _adjust(productId, batchId, bucket, delta);
    await _insert('local_inventory_movements', {
      'id': _id(),
      'type': type,
      'product_id': productId,
      'batch_id': batchId,
      'bucket': bucket,
      'qty_delta': delta,
      'source_type': type,
      'source_id': opId,
      'origin': 'device',
      'occurred_at': _now,
    });
  }

  // ---------------------------------------------------------------- Outbox

  Future<LocalUserData> _user() async =>
      await db.select(db.localUser).getSingleOrNull() ?? (throw const FieldException(FieldError.notSetUp));

  Future<LocalTrip?> currentTrip() => db.select(db.localTrips).getSingleOrNull();

  Future<String> _number(String type) async {
    final next = int.parse(await db.setting('seq_$type') ?? '1');
    await db.setSetting('seq_$type', '${next + 1}');
    final rep = await db.setting('representative_code');
    final device = await db.setting('device_code');
    return '$rep-$device-$type-${'$next'.padLeft(6, '0')}';
  }

  /// Reads the photos so the operation can name and fingerprint them.
  Future<List<Map<String, Object?>>> _attach(String opId, String kind, List<String> paths) async {
    final attached = <Map<String, Object?>>[];
    for (final path in paths) {
      final bytes = await File(path).readAsBytes();
      final row = {
        'id': _id(),
        'op_id': opId,
        'kind': kind,
        'path': p.normalize(path),
        'sha256': sha256.convert(bytes).toString(),
        'size_bytes': bytes.length,
        'uploaded_bytes': 0,
        'state': 'pending',
      };
      await _insert('local_attachments', row);
      attached.add({'id': row['id'], 'kind': kind, 'sha256': row['sha256'], 'size': bytes.length});
    }
    return attached;
  }

  /// Runs what the representative records, with where they are. Nothing is
  /// recorded without it. The place is found first: it may take a while, and the
  /// database is not held meanwhile.
  Future<T> _record<T>(Future<T> Function(Place here) action) async {
    final here = await _locate();
    return db.transaction(() => action(here));
  }

  /// Must run inside the transaction that writes the business rows. [here] is
  /// signed with the rest, so it cannot be changed on the way.
  Future<void> _enqueue(String opId, String type, Map<String, Object?> payload, Place? here) async {
    final user = await _user();
    final deviceId = await db.setting('device_id') ?? (throw const FieldException(FieldError.notSetUp));
    final trip = await currentTrip();
    final text = jsonEncode({
      ...payload,
      if (here != null)
        'location': {
          'latitude': here.latitude,
          'longitude': here.longitude,
          'accuracy': here.accuracy,
          'at': here.at,
          if (here.mock) 'mock': true,
        },
    });
    final header = (
      opId: opId,
      deviceId: deviceId,
      representativeId: user.representativeId,
      tripId: trip?.id,
      deviceSeq: 1 + await _sum('SELECT max(device_seq) FROM sync_outbox'),
      type: type,
      schemaVersion: 1,
      createdAt: _now,
      payloadSha256: sha256.convert(utf8.encode(text)).toString(),
    );
    await db.into(db.syncOutbox).insert(SyncOutboxCompanion.insert(
          opId: opId,
          deviceSeq: header.deviceSeq,
          type: type,
          schemaVersion: header.schemaVersion,
          tripId: Value(header.tripId),
          payload: text,
          payloadSha256: header.payloadSha256,
          signature: Uint8List.fromList(await _sign(header)),
          createdAt: header.createdAt,
          transferState: 'pending',
        ));
  }

  // ---------------------------------------------------------------- Lookups

  /// What the customer owes: what the desktop posted, plus what happened here since.
  Future<int> balanceOf(String customerId) => _sum(
      'SELECT ifnull((SELECT posted_balance FROM local_customer_balances WHERE customer_id = ?1), 0) '
      '+ ifnull((SELECT sum(total - paid) FROM local_invoices WHERE customer_id = ?1 AND op_id IN $_moneyPending), 0) '
      '- ifnull((SELECT sum(amount) FROM local_collections WHERE customer_id = ?1 AND op_id IN $_moneyPending), 0)',
      [customerId]);

  /// What the customer owed just before the invoice or collection [documentId]
  /// was made here; null for one made before this was kept.
  Future<int?> balanceBefore(String documentId) async =>
      int.tryParse(await db.setting('before:$documentId') ?? '');

  /// The trip's customers first, in visit order.
  Future<List<FieldCustomer>> customers({String search = ''}) async {
    final trip = await currentTrip();
    final order = {
      if (trip != null)
        for (final row in (jsonDecode(trip.customersJson) as List).cast<Map<String, Object?>>())
          row['customer_id']! as String: row['visit_order']! as int
    };
    final visited = {
      for (final row in await _rows(
          'SELECT customer_id FROM local_visits WHERE checked_out_at >= ?', [_midnight]))
        row['customer_id']! as String
    };
    final invoiced = {for (final v in await prepared()) v.customerId};
    final term = search.trim().toLowerCase();
    final result = <FieldCustomer>[
      for (final c in await db.select(db.localCustomers).get())
        if (term.isEmpty || '${c.name} ${c.code ?? ''} ${c.phone ?? ''}'.toLowerCase().contains(term))
          (
            customer: c,
            balance: await balanceOf(c.id),
            visited: visited.contains(c.id),
            visitOrder: order[c.id],
            hasInvoice: invoiced.contains(c.id),
          )
    ];
    const last = 1 << 30;
    result.sort((a, b) {
      final byOrder = (a.visitOrder ?? last).compareTo(b.visitOrder ?? last);
      return byOrder != 0 ? byOrder : a.customer.name.compareTo(b.customer.name);
    });
    return result;
  }

  /// Sellable batches of a product, earliest expiry first.
  Future<List<({String batchId, int qty})>> _batches(String productId) async => [
        for (final row in await _rows(
            'SELECT s.batch_id, s.qty FROM local_stock s LEFT JOIN local_batches b ON b.id = s.batch_id '
            "WHERE s.product_id = ? AND s.bucket = 'sellable' AND s.qty > 0 "
            'AND (b.expiry_date IS NULL OR b.expiry_date >= ?) '
            'ORDER BY b.expiry_date IS NULL, b.expiry_date, s.batch_id',
            [productId, _today]))
          (batchId: row['batch_id']! as String, qty: row['qty']! as int)
      ];

  /// [search] matches name, SKU or a unit's barcode.
  Future<List<SaleProduct>> products({String search = '', bool inStockOnly = true}) async {
    final term = search.trim().toLowerCase();
    final units = <String, List<SaleUnit>>{};
    for (final row in await _rows('SELECT pu.*, u.name_ar AS unit_name FROM local_product_units pu '
        'JOIN local_units u ON u.id = pu.unit_id ORDER BY pu.factor')) {
      units.putIfAbsent(row['product_id']! as String, () => []).add((
        id: row['id']! as String,
        name: row['unit_name']! as String,
        factor: row['factor']! as int,
        barcode: row['barcode'] as String?,
        isDefault: row['is_default_sale'] == 1,
      ));
    }
    final result = <SaleProduct>[];
    for (final product in await db.select(db.localProducts).get()) {
      final own = units[product.id] ?? const <SaleUnit>[];
      final matches = term.isEmpty ||
          '${product.nameAr} ${product.nameEn ?? ''} ${product.sku}'.toLowerCase().contains(term) ||
          own.any((u) => u.barcode?.toLowerCase() == term);
      if (!matches || product.status != 'active') continue;
      final available = (await _batches(product.id)).fold(0, (s, b) => s + b.qty);
      if (inStockOnly && available == 0) continue;
      result.add((
        id: product.id,
        sku: product.sku,
        name: product.nameAr,
        taxRateBp: product.taxRateBp,
        available: available,
        units: own,
      ));
    }
    return result..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<Price> priceOf(String productUnitId, {required String customerId, required int quantity}) async {
    final rows = await _rows(
        'SELECT kind, customer_id, amount, min_qty FROM local_prices '
        'WHERE product_unit_id = ? AND valid_from <= ? AND (valid_to IS NULL OR valid_to > ?)',
        [productUnitId, _now, _now]);
    return resolvePrice([
          for (final r in rows)
            (
              kind: r['kind']! as String,
              customerId: r['customer_id'] as String?,
              amount: r['amount']! as int,
              minQuantity: r['min_qty']! as int,
            )
        ], customerId: customerId, quantity: quantity) ??
        (throw const FieldException(FieldError.noPrice));
  }

  /// Applies the price and discount rules to one line.
  Future<PricedLine> price(String customerId, SaleLine line) async {
    if (line.quantity <= 0) throw const FieldException(FieldError.invalid);
    final user = await _user();
    final product = (await products(inStockOnly: false)).where((p) => p.id == line.productId).firstOrNull;
    final unit = product?.units.where((u) => u.id == line.unitId).firstOrNull;
    if (product == null || unit == null) throw const FieldException(FieldError.required);
    if (line.office case final office?) {
      // Fewer or more than printed: the discount goes with the quantity.
      final discount = office.discount * line.quantity ~/ office.quantity;
      return (
        price: (amount: office.unitPrice, list: office.listPrice, minimum: 0, source: office.source),
        unitPrice: office.unitPrice,
        amounts: LineAmounts.of(
            unitPrice: office.unitPrice, quantity: line.quantity, discount: discount, taxRateBp: product.taxRateBp),
        product: product,
        unit: unit,
      );
    }
    final price = await priceOf(unit.id, customerId: customerId, quantity: line.quantity);
    final unitPrice = line.price ?? price.amount;
    if (unitPrice != price.amount && user.mayOverridePrice != 1) {
      throw const FieldException(FieldError.priceNotAllowed);
    }
    final gross = unitPrice * line.quantity;
    if (line.discount < 0 || !isDiscountAllowed(gross: gross, discount: line.discount, maxBp: user.maxDiscountBp)) {
      throw FieldException(FieldError.discountLimit, product.name);
    }
    if (gross - line.discount < price.minimum * line.quantity) {
      throw FieldException(FieldError.belowMinimum, product.name);
    }
    return (
      price: price,
      unitPrice: unitPrice,
      amounts: LineAmounts.of(
          unitPrice: unitPrice, quantity: line.quantity, discount: line.discount, taxRateBp: product.taxRateBp),
      product: product,
      unit: unit,
    );
  }

  // ---------------------------------------------------------------- Operations

  Future<LocalCustomer> _customer(String id) async =>
      await (db.select(db.localCustomers)..where((c) => c.id.equals(id))).getSingleOrNull() ??
      (throw const FieldException(FieldError.required));

  /// [paid] is the cash handed over now; the rest goes on the customer's account.
  /// Delivering an invoice from the office keeps the number printed on it.
  Future<String> sell(
          {required String customerId, required List<SaleLine> lines, required int paid, String? preparedId}) =>
      _record((here) async {
        final office = preparedId == null
            ? null
            : (await prepared(customerId: customerId)).where((v) => v.id == preparedId).firstOrNull ??
                (throw const FieldException(FieldError.invalid, 'prepared'));
        if (lines.any((l) => l.office != null && !(office?.lines.contains(l.office) ?? false))) {
          throw const FieldException(FieldError.priceNotAllowed);
        }
        if (lines.isEmpty) throw const FieldException(FieldError.required);
        final customer = await _customer(customerId);
        final before = await balanceOf(customerId);
        final priced = [for (final line in lines) (line, await price(customerId, line))];
        final totals = InvoiceTotals(priced.map((l) => l.$2.amounts));
        if (paid < 0 || paid > totals.total) throw const FieldException(FieldError.invalid, 'paid');
        final credit = totals.total - paid;
        if (customer.status != 'active' && !(customer.status == 'pending_approval' && credit == 0)) {
          throw const FieldException(FieldError.customerNotActive);
        }

        final opId = _id(), invoiceId = _id(), number = office?.number ?? await _number('INV');
        final terms = credit == 0 ? 'cash' : (paid == 0 ? 'credit' : 'partial');
        final issuedAt = _now;
        final trip = await currentTrip();
        await db.into(db.localInvoices).insert(LocalInvoicesCompanion.insert(
              id: invoiceId,
              number: number,
              opId: opId,
              customerId: customerId,
              tripId: Value(trip?.id),
              paymentTerms: terms,
              subtotal: totals.subtotal,
              discountTotal: totals.discount,
              taxTotal: totals.tax,
              total: totals.total,
              paid: paid,
              issuedAt: issuedAt,
            ));

        final items = <Map<String, Object?>>[];
        var lineNo = 0;
        for (final (line, p) in priced) {
          // Whole units from each batch, earliest expiry first.
          var left = line.quantity;
          final lineDiscount = p.amounts.discount;
          var discountLeft = lineDiscount;
          for (final batch in await _batches(line.productId)) {
            final take = (batch.qty ~/ p.unit.factor).clamp(0, left);
            if (take == 0) continue;
            left -= take;
            final discount = left == 0 ? discountLeft : lineDiscount * take ~/ line.quantity;
            discountLeft -= discount;
            final amounts = LineAmounts.of(
                unitPrice: p.unitPrice, quantity: take, discount: discount, taxRateBp: p.product.taxRateBp);
            final base = toBaseQuantity(take, p.unit.factor);
            final item = {
              'id': _id(),
              'invoice_id': invoiceId,
              'line_no': ++lineNo,
              'product_id': line.productId,
              'batch_id': batch.batchId,
              'product_name_snapshot': p.product.name,
              'unit_id': await _unitOf(p.unit.id),
              'unit_factor': p.unit.factor,
              'unit_qty': take,
              'base_qty': base,
              'list_price': p.price.list,
              'unit_price': p.unitPrice,
              'price_source': p.unitPrice == p.price.amount ? p.price.source : 'override',
              'discount': discount,
              'tax_rate_bp': p.product.taxRateBp,
              'tax': amounts.tax,
              'line_total': amounts.total,
              'is_free': 0,
            };
            await _insert('local_invoice_items', item);
            items.add(item);
            await _move('sale', line.productId, batch.batchId, 'sellable', -base, opId);
            if (left == 0) break;
          }
          if (left > 0) {
            // Read again: what is left after this and the earlier lines took theirs.
            final pieces = (await _batches(line.productId)).fold<int>(0, (sum, b) => sum + b.qty);
            final enough = pieces >= toBaseQuantity(left, p.unit.factor);
            throw FieldException(enough ? FieldError.outOfWholeUnits : FieldError.outOfStock, p.product.name);
          }
        }
        // Splitting across batches rounds each part, so the lines are the truth.
        final total = items.fold(0, (s, i) => s + (i['line_total']! as int));
        final tax = items.fold(0, (s, i) => s + (i['tax']! as int));
        final settled = credit == 0 ? total : paid;
        await db.customStatement('UPDATE local_invoices SET total = ?, tax_total = ?, paid = ? WHERE id = ?',
            [total, tax, settled, invoiceId]);
        await _enqueue(opId, 'sales_invoice', {
          'id': invoiceId,
          'number': number,
          'customerId': customerId,
          'paymentTerms': terms,
          'total': total,
          'paid': settled,
          'issuedAt': issuedAt,
          if (office?.id != null) 'preparedId': office!.id,
          'items': items,
        }, here);
        await db.setSetting('before:$invoiceId', '$before');
        return invoiceId;
      });

  Future<String> _unitOf(String productUnitId) async =>
      (await _rows('SELECT unit_id FROM local_product_units WHERE id = ?', [productUnitId])).single['unit_id']!
          as String;

  Future<String> collect(
          {required String customerId, required int amount, required String method, String? reference}) =>
      _record((here) async {
        await _customer(customerId);
        if (amount <= 0 || !paymentMethods.contains(method)) {
          throw const FieldException(FieldError.invalid);
        }
        final bank = reference?.trim() ?? '';
        if (method != 'cash' && bank.isEmpty) throw const FieldException(FieldError.required, 'reference');
        final opId = _id(), id = _id(), number = await _number('COL');
        final row = {
          'id': id,
          'number': number,
          'op_id': opId,
          'customer_id': customerId,
          'amount': amount,
          'method': method,
          'bank_reference': bank.isEmpty ? null : bank,
          'collected_at': _now,
        };
        final before = await balanceOf(customerId);
        await _insert('local_collections', row);
        await _enqueue(opId, 'collection', row, here);
        await db.setSetting('before:$id', '$before');
        return id;
      });

  /// With [invoiceId] the credit is what was charged; without it, today's price.
  /// Returned goods wait in quarantine until the desktop approves.
  Future<String> takeReturn(
          {required String customerId,
          String? invoiceId,
          required List<ReturnLine> lines,
          List<String> photos = const []}) =>
      _record((here) async {
        await _customer(customerId);
        if (lines.isEmpty) throw const FieldException(FieldError.required);
        final opId = _id(), id = _id(), number = await _number('RET');
        final items = <Map<String, Object?>>[];
        for (final line in lines) {
          if (line.quantity <= 0 || !const {'sellable', 'damaged', 'expired'}.contains(line.condition)) {
            throw const FieldException(FieldError.invalid);
          }
          if (line.reason.trim().isEmpty) throw const FieldException(FieldError.required, 'reason');
          for (final (batchId, quantity, credit) in await _returnable(customerId, invoiceId, line)) {
            final item = {
              'id': _id(),
              'return_id': id,
              'product_id': line.productId,
              'batch_id': batchId,
              'base_qty': quantity,
              'credit': credit,
              'reason': line.reason.trim(),
              'declared_condition': line.condition,
            };
            items.add(item);
          }
        }
        final total = items.fold(0, (s, i) => s + (i['credit']! as int));
        final header = {
          'id': id,
          'number': number,
          'op_id': opId,
          'customer_id': customerId,
          'invoice_ref': invoiceId,
          'credit_total': total,
          'returned_at': _now,
        };
        await _insert('local_returns', header);
        for (final item in items) {
          await _insert('local_return_items', item);
          await _move('customer_return', item['product_id']! as String, item['batch_id']! as String,
              'quarantine', item['base_qty']! as int, opId);
        }
        await _enqueue(opId, 'customer_return',
            {...header, 'items': items, 'attachments': await _attach(opId, 'return', photos)}, here);
        return id;
      });

  /// Splits a returned quantity into (batch, pieces, credit).
  Future<List<(String, int, int)>> _returnable(String customerId, String? invoiceId, ReturnLine line) async {
    if (invoiceId == null) {
      final product = (await products(inStockOnly: false)).where((p) => p.id == line.productId).firstOrNull;
      final base = product?.units.where((u) => u.factor == 1).firstOrNull;
      final batch = await _rows(
          'SELECT id FROM local_batches WHERE product_id = ? ORDER BY expiry_date DESC, id LIMIT 1',
          [line.productId]);
      if (base == null || batch.isEmpty) throw const FieldException(FieldError.required);
      final price = await priceOf(base.id, customerId: customerId, quantity: line.quantity);
      final amounts =
          LineAmounts.of(unitPrice: price.amount, quantity: line.quantity, taxRateBp: product!.taxRateBp);
      return [(batch.single['id']! as String, line.quantity, amounts.total)];
    }

    final sold = await _rows(
        'SELECT i.batch_id, sum(i.base_qty) AS qty, sum(i.line_total) AS total, '
        'ifnull((SELECT sum(r.base_qty) FROM local_return_items r JOIN local_returns h ON h.id = r.return_id '
        'WHERE h.invoice_ref = ?1 AND r.product_id = ?2 AND r.batch_id = i.batch_id), 0) AS back '
        'FROM local_invoice_items i JOIN local_invoices v ON v.id = i.invoice_id '
        'WHERE v.id = ?1 AND v.customer_id = ?3 AND i.product_id = ?2 GROUP BY i.batch_id ORDER BY i.batch_id',
        [invoiceId, line.productId, customerId]);
    var left = line.quantity;
    final parts = <(String, int, int)>[];
    for (final row in sold) {
      final quantity = row['qty']! as int, back = row['back']! as int, total = row['total']! as int;
      final take = (quantity - back).clamp(0, left);
      if (take == 0) continue;
      left -= take;
      // Cumulative shares, so returning everything credits exactly what was charged.
      final credit = (total * (back + take) / quantity).round() - (total * back / quantity).round();
      parts.add((row['batch_id']! as String, take, credit));
    }
    if (left > 0) throw const FieldException(FieldError.tooMuchReturned);
    return parts;
  }

  Future<String> addExpense(
          {required String categoryId, required int amount, String? description, List<String> photos = const []}) =>
      _record((here) async {
        if (amount <= 0) throw const FieldException(FieldError.invalid, 'amount');
        final opId = _id(), id = _id(), number = await _number('EXP');
        final note = description?.trim() ?? '';
        final row = {
          'id': id,
          'number': number,
          'op_id': opId,
          'category_id': categoryId,
          'amount': amount,
          'description': note.isEmpty ? null : note,
          'spent_at': _now,
        };
        await _insert('local_expenses', row);
        await _enqueue(opId, 'expense', {...row, 'attachments': await _attach(opId, 'expense', photos)}, here);
        return id;
      });

  /// The visit the representative is in now, if any.
  Future<LocalVisit?> openVisit() =>
      (db.select(db.localVisits)..where((v) => v.checkedOutAt.isNull())).getSingleOrNull();

  Future<String> checkIn(String customerId) => db.transaction(() async {
        await _customer(customerId);
        final open = await openVisit();
        if (open != null) {
          if (open.customerId == customerId) return open.id;
          throw const FieldException(FieldError.invalid, 'visit');
        }
        final id = _id();
        await _insert('local_visits', {
          'id': id,
          'customer_id': customerId,
          'trip_id': (await currentTrip())?.id,
          'checked_in_at': _now,
        });
        return id;
      });

  /// Anything but a sale needs a reason.
  Future<void> checkOut(String visitId,
          {required String outcome, String? reason, String? note, List<String> photos = const []}) =>
      _record((here) async {
        final visit = await openVisit();
        if (visit == null || visit.id != visitId) throw const FieldException(FieldError.invalid, 'visit');
        if (!const {'sale', 'no_sale', 'closed', 'not_visited'}.contains(outcome)) {
          throw const FieldException(FieldError.invalid);
        }
        final why = reason?.trim() ?? '';
        if (outcome != 'sale' && why.isEmpty) throw const FieldException(FieldError.required, 'reason');
        final opId = _id();
        await (db.update(db.localVisits)..where((v) => v.id.equals(visitId))).write(LocalVisitsCompanion(
            opId: Value(opId),
            checkedOutAt: Value(_now),
            outcome: Value(outcome),
            reason: Value(why.isEmpty ? null : why),
            note: Value((note?.trim().isEmpty ?? true) ? null : note!.trim())));
        final row = (await _rows('SELECT * FROM local_visits WHERE id = ?', [visitId])).single;
        await _enqueue(opId, 'visit', {...row, 'attachments': await _attach(opId, 'visit', photos)}, here);
      });

  /// A customer the desktop has to approve; until then, cash sales only.
  Future<String> requestCustomer({required String name, String? phone, String? address}) =>
      _record((here) async {
        if (name.trim().isEmpty) throw const FieldException(FieldError.required, 'name');
        String? optional(String? v) => (v?.trim().isEmpty ?? true) ? null : v!.trim();
        final opId = _id(), id = _id();
        final row = {
          'id': id,
          'name': name.trim(),
          'phone': optional(phone),
          'address': optional(address),
          'credit_limit': 0,
          'status': 'pending_approval',
        };
        await _insert('local_customers', row);
        await _enqueue(opId, 'customer_request', row, here);
        return id;
      });

  // ---------------------------------------------------------------- Loads

  Future<List<LocalDispatchOrder>> unconfirmedLoads() => (db.select(db.localDispatchOrders)
        ..where((o) => o.confirmedAt.isNull())
        ..orderBy([(o) => OrderingTerm.asc(o.number)]))
      .get();

  /// The representative's own word that the load is with them. A difference is
  /// described in [note] for the warehouse to check.
  Future<void> confirmLoad(String orderId, {String? note}) => _record((here) async {
        final order = await (db.select(db.localDispatchOrders)..where((o) => o.id.equals(orderId)))
            .getSingle();
        if (order.confirmedAt != null) return;
        await (db.update(db.localDispatchOrders)..where((o) => o.id.equals(orderId)))
            .write(LocalDispatchOrdersCompanion(confirmedAt: Value(_now)));
        final text = note?.trim() ?? '';
        await _enqueue(_id(), 'load_confirmation', {
          'dispatchOrderId': orderId,
          'number': order.number,
          'items': jsonDecode(order.itemsJson),
          'note': text.isEmpty ? null : text,
          'confirmedAt': _now,
        }, here);
      });

  Future<List<ReturnedLine>> returnedLines(String returnId) async => [
        for (final r in await _rows(
            'SELECT p.name_ar, i.base_qty, i.credit, i.reason FROM local_return_items i '
            'JOIN local_products p ON p.id = i.product_id WHERE i.return_id = ? ORDER BY p.name_ar',
            [returnId]))
          (
            name: r['name_ar']! as String,
            quantity: r['base_qty']! as int,
            credit: r['credit']! as int,
            reason: r['reason']! as String,
          )
      ];

  // ---------------------------------------------------------------- End of trip

  /// What this phone believes the representative holds, by batch.
  Future<List<CustodyLine>> custody() async => [
        for (final r in await _rows(
            'SELECT s.product_id, s.batch_id, p.name_ar, b.batch_no, sum(s.qty) AS qty FROM local_stock s '
            'JOIN local_products p ON p.id = s.product_id JOIN local_batches b ON b.id = s.batch_id '
            'GROUP BY s.product_id, s.batch_id HAVING sum(s.qty) > 0 ORDER BY p.name_ar, b.batch_no'))
          (
            productId: r['product_id']! as String,
            batchId: r['batch_id']! as String,
            name: r['name_ar']! as String,
            batchNo: r['batch_no']! as String,
            quantity: r['qty']! as int,
          )
      ];

  /// Cash by this phone's records since the last count it sent.
  Future<int> cashHeld() => _sum(
      'WITH since(at) AS (SELECT ifnull(max(submitted_at), 0) FROM local_settlements x JOIN sync_outbox o '
      "ON o.op_id = x.op_id WHERE ifnull(o.review_state, '') <> 'rejected') "
      'SELECT ifnull((SELECT sum(paid) FROM local_invoices WHERE issued_at > (SELECT at FROM since)), 0) '
      "+ ifnull((SELECT sum(amount) FROM local_collections WHERE method = 'cash' AND collected_at > (SELECT at FROM since)), 0) "
      '- ifnull((SELECT sum(amount) FROM local_expenses WHERE spent_at > (SELECT at FROM since)), 0)');

  /// Sends the count for the current trip to the office, which decides on it.
  /// [counted] is pieces by batch id and must cover everything held.
  Future<String> submitSettlement(
          {required int actualCash, required Map<String, int> counted, String? note}) =>
      _record((here) async {
        final trip = await currentTrip();
        if (trip == null) throw const FieldException(FieldError.required, 'trip');
        final waiting = await _sum(
            'SELECT count(*) FROM local_settlements x JOIN sync_outbox o ON o.op_id = x.op_id '
            "WHERE x.trip_id = ?1 AND ifnull(o.review_state, '') <> 'rejected'",
            [trip.id]);
        if (waiting > 0) throw const FieldException(FieldError.invalid, 'submitted');
        if (actualCash < 0) throw const FieldException(FieldError.invalid, 'cash');
        final items = <Map<String, Object?>>[];
        for (final line in await custody()) {
          final quantity = counted[line.batchId];
          if (quantity == null || quantity < 0) throw const FieldException(FieldError.required, 'count');
          items.add({'product_id': line.productId, 'batch_id': line.batchId, 'qty': quantity});
        }
        final opId = _id(), id = _id();
        final expected = await cashHeld();
        final text = note?.trim() ?? '';
        await _insert('local_settlements', {
          'id': id,
          'op_id': opId,
          'trip_id': trip.id,
          'expected_cash': expected,
          'actual_cash': actualCash,
          'items_json': jsonEncode(items),
          'note': text.isEmpty ? null : text,
          'submitted_at': _now,
        });
        await _enqueue(opId, 'settlement', {
          'id': id,
          'tripId': trip.id,
          'expectedCash': expected,
          'actualCash': actualCash,
          'items': items,
          'note': text.isEmpty ? null : text,
        }, here);
        return id;
      });

  /// Answers the office's question about an operation.
  Future<void> replyClarification(String opId, String text) => db.transaction(() async {
        final answer = text.trim();
        if (answer.isEmpty) throw const FieldException(FieldError.required, 'reason');
        await _enqueue(_id(), 'clarification_reply', {'opId': opId, 'text': answer}, null);
        // The office will say so too, once it has the answer.
        await db.customStatement(
            "UPDATE sync_outbox SET review_state = 'under_review' WHERE op_id = ?", [opId]);
      });

  // ---------------------------------------------------------------- Sending

  /// The next operations to send, in the order they happened, within the
  /// protocol's batch limits.
  Future<List<SyncOutboxData>> outboxAfter(int deviceSeq, {required int maxCount, required int maxBytes}) async {
    final rows = await (db.select(db.syncOutbox)
          ..where((o) => o.transferState.isNotValue('received') & o.deviceSeq.isBiggerThanValue(deviceSeq))
          ..orderBy([(o) => OrderingTerm.asc(o.deviceSeq)])
          ..limit(maxCount))
        .get();
    var size = 0;
    return rows.takeWhile((r) => (size += r.payload.length) <= maxBytes || size == r.payload.length).toList();
  }

  Future<void> markSent(String opId, {required bool received, String? error}) =>
      (db.update(db.syncOutbox)..where((o) => o.opId.equals(opId))).write(SyncOutboxCompanion(
          transferState: Value(received ? 'received' : 'failed'),
          lastError: Value(error),
          receivedAt: Value(received ? _now : null)));

  Future<void> noteRetry() => db.customStatement(
      "UPDATE sync_outbox SET retry_count = retry_count + 1 WHERE transfer_state <> 'received'");

  /// A desktop restored from a backup has a new epoch and has lost what it
  /// received after that backup, so everything kept here is offered again.
  Future<void> adoptEpoch(String epoch) => db.transaction(() async {
        final known = await db.setting('server_epoch');
        if (known == epoch) return;
        if (known != null) {
          await db.customStatement(
              "UPDATE sync_outbox SET transfer_state = 'pending', review_state = NULL, received_at = NULL");
          await db.customStatement("UPDATE local_attachments SET state = 'pending', uploaded_bytes = 0");
        }
        await db.setSetting('server_epoch', epoch);
      });

  /// Photos whose operation the desktop has, but which it has not confirmed.
  Future<List<LocalAttachment>> attachmentsToSend() async {
    final ids = [
      for (final r in await _rows(
          'SELECT a.id FROM local_attachments a JOIN sync_outbox o ON o.op_id = a.op_id '
          "WHERE a.state <> 'received' AND o.transfer_state = 'received' ORDER BY o.device_seq"))
        r['id']! as String
    ];
    return (db.select(db.localAttachments)..where((a) => a.id.isIn(ids))).get();
  }

  Future<void> markAttachment(String id, {required String state, required int uploaded}) =>
      (db.update(db.localAttachments)..where((a) => a.id.equals(id)))
          .write(LocalAttachmentsCompanion(state: Value(state), uploadedBytes: Value(uploaded)));

  // ---------------------------------------------------------------- Reports

  Future<List<StockLine>> stock() async => [
        for (final r in await _rows(
            'SELECT p.id, p.name_ar, '
            "ifnull((SELECT sum(qty) FROM local_stock WHERE product_id = p.id AND bucket = 'sellable'), 0) AS sellable, "
            "ifnull((SELECT sum(qty) FROM local_stock WHERE product_id = p.id AND bucket = 'quarantine'), 0) AS quarantine, "
            "ifnull((SELECT sum(qty) FROM local_stock WHERE product_id = p.id AND bucket IN ('damaged','expired')), 0) AS damaged, "
            "ifnull((SELECT sum(qty_delta) FROM local_inventory_movements WHERE product_id = p.id AND type = 'handover'), 0) AS received, "
            "ifnull((SELECT -sum(qty_delta) FROM local_inventory_movements WHERE product_id = p.id AND type = 'sale'), 0) AS sold, "
            "ifnull((SELECT sum(qty_delta) FROM local_inventory_movements WHERE product_id = p.id AND type = 'customer_return'), 0) AS returned "
            'FROM local_products p WHERE p.id IN (SELECT product_id FROM local_stock UNION '
            'SELECT product_id FROM local_inventory_movements) ORDER BY p.name_ar'))
          (
            productId: r['id']! as String,
            name: r['name_ar']! as String,
            sellable: r['sellable']! as int,
            quarantine: r['quarantine']! as int,
            damaged: r['damaged']! as int,
            received: r['received']! as int,
            sold: r['sold']! as int,
            returned: r['returned']! as int,
          )
      ];

  Future<List<LocalInventoryMovement>> movements(String productId) => (db.select(db.localInventoryMovements)
        ..where((m) => m.productId.equals(productId))
        ..orderBy([(m) => OrderingTerm.desc(m.occurredAt), (m) => OrderingTerm.desc(m.id)]))
      .get();

  /// What was recorded on this phone, newest first.
  Future<List<Activity>> activity({String? customerId}) async {
    // The desktop's decision, once there is one, matters more than the sending.
    const reason = '(SELECT o.review_reason FROM sync_outbox o WHERE o.op_id = x.op_id) AS reason, x.op_id';
    const state = "(SELECT CASE WHEN o.review_state IN ('conflict','approved','rejected','clarification','flagged') "
        'THEN o.review_state ELSE o.transfer_state END '
        'FROM sync_outbox o WHERE o.op_id = x.op_id)';
    final where = customerId == null ? '' : 'WHERE x.customer_id = ?1';
    const name = "ifnull((SELECT name FROM local_customers c WHERE c.id = x.customer_id), '')";
    final rows = await _rows(
        "SELECT 'invoice' AS kind, x.id, x.number, $name AS customer, x.total AS amount, x.issued_at AS at, "
        '$state AS state, $reason FROM local_invoices x $where '
        "UNION ALL SELECT 'collection', x.id, x.number, $name, x.amount, x.collected_at, $state, $reason "
        'FROM local_collections x $where '
        "UNION ALL SELECT 'return', x.id, x.number, $name, x.credit_total, x.returned_at, $state, $reason "
        'FROM local_returns x $where '
        "${customerId == null ? "UNION ALL SELECT 'expense', x.id, x.number, '', x.amount, x.spent_at, $state, $reason FROM local_expenses x " : ''}"
        "${customerId == null ? "UNION ALL SELECT 'settlement', x.id, ifnull((SELECT number FROM local_trips t WHERE t.id = x.trip_id), ''), '', x.actual_cash, x.submitted_at, $state, $reason FROM local_settlements x " : ''}"
        'ORDER BY at DESC',
        [if (customerId != null) customerId]);
    return [
      for (final r in rows)
        (
          kind: r['kind']! as String,
          id: r['id']! as String,
          number: r['number']! as String,
          customer: r['customer']! as String,
          amount: r['amount']! as int,
          at: r['at']! as int,
          state: r['state']! as String,
          opId: r['op_id']! as String,
          reason: r['reason'] as String?,
        )
    ];
  }

  Future<({LocalInvoice invoice, List<LocalInvoiceItem> items, LocalCustomer customer, String unitNames})> invoice(
      String id) async {
    final invoice = await (db.select(db.localInvoices)..where((v) => v.id.equals(id))).getSingle();
    final items = await (db.select(db.localInvoiceItems)
          ..where((i) => i.invoiceId.equals(id))
          ..orderBy([(i) => OrderingTerm.asc(i.lineNo)]))
        .get();
    final names = {for (final u in await db.select(db.localUnits).get()) u.id: u.nameAr};
    return (
      invoice: invoice,
      items: items,
      customer: await _customer(invoice.customerId),
      unitNames: jsonEncode(names),
    );
  }

  Future<List<LocalExpenseCategory>> expenseCategories() => db.select(db.localExpenseCategories).get();

  Future<int> pendingCount() =>
      _sum("SELECT count(*) FROM sync_outbox WHERE transfer_state <> 'received'");

  Future<DayFigures> today() async {
    final from = _midnight;
    // Targets are monthly.
    final now = _clock();
    final month = DateTime(now.year, now.month).millisecondsSinceEpoch;
    Future<int> soldSince(int at) => _sum('SELECT sum(total) FROM local_invoices WHERE issued_at >= ?', [at]);
    // Money taken: cash on invoices and collections.
    Future<int> takenSince(int at) => _sum(
        'SELECT ifnull((SELECT sum(paid) FROM local_invoices WHERE issued_at >= ?1), 0) + '
        'ifnull((SELECT sum(amount) FROM local_collections WHERE collected_at >= ?1), 0)',
        [at]);
    final customers = await this.customers();
    final onTrip = customers.where((c) => c.visitOrder != null);
    return (
      sales: await soldSince(from),
      collections: await takenSince(from),
      monthSales: await soldSince(month),
      monthCollections: await takenSince(month),
      returns: await _sum('SELECT sum(credit_total) FROM local_returns WHERE returned_at >= ?', [from]),
      expenses: await _sum('SELECT sum(amount) FROM local_expenses WHERE spent_at >= ?', [from]),
      pending: await pendingCount(),
      stockPieces: await _sum("SELECT sum(qty) FROM local_stock WHERE bucket = 'sellable'"),
      customers: onTrip.length,
      visited: onTrip.where((c) => c.visited).length,
      salesTarget: int.tryParse(await db.setting('sales_target') ?? ''),
      collectionTarget: int.tryParse(await db.setting('collection_target') ?? ''),
      trip: await currentTrip(),
      downloadedAt: int.tryParse(await db.setting('downloaded_at') ?? ''),
    );
  }
}
