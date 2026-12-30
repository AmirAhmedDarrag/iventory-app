import 'dart:convert';
import 'dart:io' show Directory;

import 'package:drift/drift.dart' show BooleanExpressionOperators;

import 'accounts.dart';
import 'approvals.dart';
import 'audit.dart';
import 'catalog.dart';
import 'customers.dart';
import 'desktop_database.dart';
import 'distribution.dart';
import 'entry_review.dart';
import 'finance.dart';
import 'inbox.dart' show Inbox;
import 'inventory.dart';
import 'office_invoices.dart';
import 'office_papers.dart';
import 'phone_queue.dart';
import 'records.dart';
import 'running_entry.dart';
import 'settlement.dart';

/// Everything an office user may enter from a phone as well as at the desktop:
/// invoices and returns, money, customers, suppliers, products, the stock, trips
/// and what is decided on Approvals. The pages enter all of it through here.
///
/// Each is a kind and its arguments as plain JSON, which [perform] carries out.
/// At the desktop that is all. On a phone [queue] keeps them, and the desktop
/// carries out the very same ones when they reach it.
class Entering {
  Entering(
      {required this.catalog,
      required this.customers,
      required this.office,
      required this.approvals,
      required this.settlements});

  factory Entering.over(DesktopDatabase db, AuditTrail audit, {DateTime Function()? clock}) {
    final catalog = Catalog(db, audit, clock: clock);
    final inventory = Inventory(db, audit, catalog, clock: clock);
    final finance = Finance(db, audit, clock: clock);
    return Entering(
        catalog: catalog,
        customers: CustomerBook(db, audit, clock: clock),
        office: OfficeInvoices(db, audit,
            distribution: Distribution(db, audit, inventory, clock: clock), finance: finance, clock: clock),
        approvals: Approvals(db, audit,
            // Nothing entered here touches the photos.
            inbox: Inbox(db, audit, inventory, attachments: Directory(''), clock: clock),
            inventory: inventory,
            finance: finance,
            clock: clock),
        settlements: Settlements(db, audit, inventory: inventory, finance: finance, clock: clock));
  }

  final Catalog catalog;
  final CustomerBook customers;
  final OfficeInvoices office;
  final Approvals approvals;
  final Settlements settlements;
  Distribution get distribution => office.distribution;
  Inventory get inventory => office.inventory;
  Finance get finance => office.finance;

  /// What others entered on their phones and somebody has to decide.
  late final review = EntryReview(this);

  /// Set on a phone.
  PhoneQueue? queue;

  /// Raised when the arguments of a kind change, so that a desktop never guesses
  /// at what a newer phone means.
  static const version = 1;

  Future<T> _do<T>(Actor actor, String kind, Map<String, Object?> args) async =>
      await (queue?.enter(actor, kind, args) ?? perform(actor, kind, args)) as T;

  // ---------------------------------------------------------------- Invoices and returns

  Future<String> sell(Actor actor,
          {required String warehouseId,
          required String customerId,
          required List<OfficeLineInput> lines,
          required int? paid,
          String method = 'cash',
          String? reference,
          String? note,
          int? issuedAt}) async =>
      _do(actor, 'sale.new', {
        'warehouse': warehouseId,
        'party': customerId,
        'lines': await _priced(customerId, lines),
        'paid': paid,
        'method': method,
        'reference': reference,
        'note': note,
        'at': issuedAt,
      });

  Future<String> replaceSale(Actor actor, String id,
          {required String warehouseId,
          required String customerId,
          required List<OfficeLineInput> lines,
          required int? paid,
          String method = 'cash',
          String? reference,
          String? note}) async =>
      _do(actor, 'sale.replace', {
        'id': id,
        'warehouse': warehouseId,
        'party': customerId,
        'lines': await _priced(customerId, lines),
        'paid': paid,
        'method': method,
        'reference': reference,
        'note': note,
      });

  /// One sold here, or by a representative with [office] false.
  Future<void> undoSale(Actor actor, String id, String reason, {bool office = true}) =>
      _do(actor, 'sale.undo', {'id': id, 'reason': reason, 'office': office});

  /// The customer was told these prices: the desktop must not find others when
  /// the entry gets there.
  Future<List<Object?>> _priced(String customerId, List<OfficeLineInput> lines) async => [
        for (final l in lines)
          {
            'unit': l.productUnitId,
            'quantity': l.quantity,
            'price': l.price ??
                (queue == null
                    ? null
                    : (await office.priceOf(l.productUnitId, customerId: customerId, quantity: l.quantity))?.amount),
            'discount': l.discount,
          }
      ];

  static List<Object?> _lines(List<PaperLineInput> lines) => [
        for (final l in lines)
          {
            'unit': l.productUnitId,
            'quantity': l.quantity,
            'price': l.price,
            'discount': l.discount,
            'condition': l.condition.name,
            'batch': l.batchNo,
            'expiry': l.expiryDate,
            'cost': l.unitCost,
          }
      ];

  Future<String> takeReturn(Actor actor,
          {required String warehouseId,
          required String customerId,
          required List<PaperLineInput> lines,
          int? paid = 0,
          String method = 'cash',
          String? reference,
          String? invoiceId,
          String? note,
          int? at}) =>
      _do(actor, 'return.new', {
        'warehouse': warehouseId,
        'party': customerId,
        'lines': _lines(lines),
        'paid': paid,
        'method': method,
        'reference': reference,
        'against': invoiceId,
        'note': note,
        'at': at,
      });

  Future<String> replaceReturn(Actor actor, String id,
          {required String warehouseId,
          required String customerId,
          required List<PaperLineInput> lines,
          int? paid = 0,
          String method = 'cash',
          String? reference,
          String? invoiceId,
          String? note}) =>
      _do(actor, 'return.replace', {
        'id': id,
        'warehouse': warehouseId,
        'party': customerId,
        'lines': _lines(lines),
        'paid': paid,
        'method': method,
        'reference': reference,
        'against': invoiceId,
        'note': note,
      });

  Future<void> undoReturn(Actor actor, String id, String reason) =>
      _do(actor, 'return.undo', {'id': id, 'reason': reason});

  Future<String> purchase(Actor actor,
          {required String warehouseId,
          required String supplierId,
          required List<PaperLineInput> lines,
          int? paid = 0,
          String method = 'cash',
          String? reference,
          String? note,
          int? at}) =>
      _do(actor, 'purchase.new', {
        'warehouse': warehouseId,
        'party': supplierId,
        'lines': _lines(lines),
        'paid': paid,
        'method': method,
        'reference': reference,
        'note': note,
        'at': at,
      });

  Future<String> replacePurchase(Actor actor, String number,
          {required String warehouseId,
          required String supplierId,
          required List<PaperLineInput> lines,
          String? note}) =>
      _do(actor, 'purchase.replace',
          {'id': number, 'warehouse': warehouseId, 'party': supplierId, 'lines': _lines(lines), 'note': note});

  Future<void> undoPurchase(Actor actor, String number, String reason) =>
      _do(actor, 'purchase.undo', {'id': number, 'reason': reason});

  Future<String> sendBack(Actor actor,
          {required String warehouseId,
          required String supplierId,
          required List<PaperLineInput> lines,
          int? paid = 0,
          String method = 'cash',
          String? reference,
          String? receipt,
          String? note,
          int? at}) =>
      _do(actor, 'sent_back.new', {
        'warehouse': warehouseId,
        'party': supplierId,
        'lines': _lines(lines),
        'paid': paid,
        'method': method,
        'reference': reference,
        'against': receipt,
        'note': note,
        'at': at,
      });

  Future<String> replaceSentBack(Actor actor, String number,
          {required String warehouseId,
          required String supplierId,
          required List<PaperLineInput> lines,
          String? receipt,
          String? note}) =>
      _do(actor, 'sent_back.replace', {
        'id': number,
        'warehouse': warehouseId,
        'party': supplierId,
        'lines': _lines(lines),
        'against': receipt,
        'note': note,
      });

  Future<void> undoSentBack(Actor actor, String number, String reason) =>
      _do(actor, 'sent_back.undo', {'id': number, 'reason': reason});

  // ---------------------------------------------------------------- Money

  Future<String> receive(Actor actor,
          {required String customerId, required int amount, String method = 'cash', String? reference}) =>
      _do(actor, 'collection.new',
          {'party': customerId, 'amount': amount, 'method': method, 'reference': reference});

  Future<String> replaceCollection(Actor actor, String id,
          {required String customerId, required int amount, String method = 'cash', String? reference}) =>
      _do(actor, 'collection.replace',
          {'id': id, 'party': customerId, 'amount': amount, 'method': method, 'reference': reference});

  Future<void> undoCollection(Actor actor, String id, String reason) =>
      _do(actor, 'collection.undo', {'id': id, 'reason': reason});

  Future<String> pay(Actor actor, {required String categoryId, required int amount, String? description}) =>
      _do(actor, 'expense.new', {'party': categoryId, 'amount': amount, 'note': description});

  Future<void> editExpense(Actor actor, String id, {required String categoryId, String? description}) =>
      _do(actor, 'expense.edit', {'id': id, 'party': categoryId, 'note': description});

  Future<String> replaceExpense(Actor actor, String id,
          {required String categoryId, required int amount, String? description}) =>
      _do(actor, 'expense.replace', {'id': id, 'party': categoryId, 'amount': amount, 'note': description});

  Future<void> undoExpense(Actor actor, String id, String reason) =>
      _do(actor, 'expense.undo', {'id': id, 'reason': reason});

  Future<String> voucher(Actor actor, VoucherKind kind,
          {required String forId,
          required int amount,
          String method = 'cash',
          String? reference,
          String? description}) =>
      _do(actor, 'voucher.new', {
        'kind': kind.code,
        'party': forId,
        'amount': amount,
        'method': method,
        'reference': reference,
        'note': description,
      });

  Future<String> replaceVoucher(Actor actor, String id,
          {required String forId,
          required int amount,
          String method = 'cash',
          String? reference,
          String? description}) =>
      _do(actor, 'voucher.replace', {
        'id': id,
        'party': forId,
        'amount': amount,
        'method': method,
        'reference': reference,
        'note': description,
      });

  Future<void> undoVoucher(Actor actor, String id, String reason) =>
      _do(actor, 'voucher.undo', {'id': id, 'reason': reason});

  Future<String> saveMoneyCategory(Actor actor, String name, {String? id}) =>
      _do(actor, 'money_category.save', {'id': id, 'name': name});
  Future<Removal> removeMoneyCategory(Actor actor, String id) => _do(actor, 'money_category.remove', {'id': id});
  Future<void> restoreMoneyCategory(Actor actor, String id) => _do(actor, 'money_category.restore', {'id': id});

  // ---------------------------------------------------------------- Customers and suppliers

  Future<String> saveCustomer(Actor actor, CustomerInput input, {String? id}) => _do(actor, 'customer.save', {
        'id': id,
        'name': input.name,
        'code': input.code,
        'category': input.category,
        'phone': input.phone,
        'phone2': input.phone2,
        'address': input.address,
        'latitude': input.latitude,
        'longitude': input.longitude,
        'representative': input.representativeId,
        'credit_limit': input.creditLimit,
      });

  Future<void> setCustomerStatus(Actor actor, String id, String status) =>
      _do(actor, 'customer.status', {'id': id, 'status': status});
  Future<Removal> removeCustomer(Actor actor, String id) => _do(actor, 'customer.remove', {'id': id});
  Future<void> customerOpening(Actor actor, String id, int amount) =>
      _do(actor, 'customer.opening', {'id': id, 'amount': amount});
  Future<void> addSupplierAsCustomer(Actor actor, String id) => _do(actor, 'customer.of_supplier', {'id': id});

  Future<String> saveSupplier(Actor actor, {required String name, String? phone, String? id}) =>
      _do(actor, 'supplier.save', {'id': id, 'name': name, 'phone': phone});
  Future<Removal> removeSupplier(Actor actor, String id) => _do(actor, 'supplier.remove', {'id': id});
  Future<void> restoreSupplier(Actor actor, String id) => _do(actor, 'supplier.restore', {'id': id});
  Future<void> supplierOpening(Actor actor, String id, int amount) =>
      _do(actor, 'supplier.opening', {'id': id, 'amount': amount});
  Future<void> addCustomerAsSupplier(Actor actor, String id) => _do(actor, 'supplier.of_customer', {'id': id});
  Future<void> joinSupplier(Actor actor, {required String customerId, required String supplierId}) =>
      _do(actor, 'supplier.join', {'id': customerId, 'supplier': supplierId});

  // ---------------------------------------------------------------- Products

  Future<String> saveProduct(Actor actor, ProductInput input, {String? id, bool changeUnits = false}) =>
      _do(actor, 'product.save', {
        'id': id,
        'change_units': changeUnits,
        'sku': input.sku,
        'name': input.nameAr,
        'name_en': input.nameEn,
        'category': input.categoryId,
        'brand': input.brandId,
        'tax': input.taxRateBp,
        'min_stock': input.minStock,
        'expires': input.tracksExpiry,
        'units': [
          for (final u in input.units)
            {
              'unit': u.unitId,
              'factor': u.factor,
              'barcode': u.barcode,
              'price': u.salePrice,
              'minimum': u.minSalePrice,
            }
        ],
      });

  Future<Removal> removeProduct(Actor actor, String id) => _do(actor, 'product.remove', {'id': id});
  Future<void> setProductArchived(Actor actor, String id, {required bool archived}) =>
      _do(actor, 'product.archive', {'id': id, 'archived': archived});

  Future<String> saveUnit(Actor actor,
          {required String nameAr, required String nameEn, required String symbol, String? id}) =>
      _do(actor, 'unit.save', {'id': id, 'name': nameAr, 'name_en': nameEn, 'symbol': symbol});
  Future<void> removeUnit(Actor actor, String id) => _do(actor, 'unit.remove', {'id': id});
  Future<String> saveCategory(Actor actor, String name, {String? id}) =>
      _do(actor, 'category.save', {'id': id, 'name': name});
  Future<void> removeCategory(Actor actor, String id) => _do(actor, 'category.remove', {'id': id});
  Future<String> saveBrand(Actor actor, String name, {String? id}) =>
      _do(actor, 'brand.save', {'id': id, 'name': name});
  Future<void> removeBrand(Actor actor, String id) => _do(actor, 'brand.remove', {'id': id});

  // ---------------------------------------------------------------- Warehouses and stock

  Future<String> saveWarehouse(Actor actor,
          {required String code, required String name, String? address, String? id}) =>
      _do(actor, 'warehouse.save', {'id': id, 'code': code, 'name': name, 'address': address});
  Future<Removal> removeWarehouse(Actor actor, String id) => _do(actor, 'warehouse.remove', {'id': id});
  Future<void> restoreWarehouse(Actor actor, String id) => _do(actor, 'warehouse.restore', {'id': id});

  Future<void> transfer(Actor actor,
          {required String fromWarehouseId,
          required String toWarehouseId,
          required String productId,
          required int quantity}) =>
      _do(actor, 'stock.transfer',
          {'warehouse': fromWarehouseId, 'to': toWarehouseId, 'product': productId, 'quantity': quantity});

  Future<void> reclassify(Actor actor,
          {required String warehouseId,
          required String productId,
          required String batchId,
          required Bucket from,
          required Bucket to,
          required int quantity,
          required String reason}) =>
      _do(actor, 'stock.set_aside', {
        'warehouse': warehouseId,
        'product': productId,
        'batch': batchId,
        'bucket': from.name,
        'to_bucket': to.name,
        'quantity': quantity,
        'reason': reason,
      });

  Future<void> writeOff(Actor actor,
          {required String warehouseId,
          required String productId,
          required String batchId,
          required Bucket bucket,
          required int quantity,
          required String reason}) =>
      _do(actor, 'stock.write_off', {
        'warehouse': warehouseId,
        'product': productId,
        'batch': batchId,
        'bucket': bucket.name,
        'quantity': quantity,
        'reason': reason,
      });

  /// From a phone, what it saw goes along, as with a count.
  Future<void> correctQuantity(Actor actor,
          {required String warehouseId,
          required String productId,
          String? batchId,
          required int quantity,
          required int seen,
          String? reason}) =>
      _do(actor, 'stock.correct', {
        'warehouse': warehouseId,
        'product': productId,
        'batch': batchId,
        'quantity': quantity,
        'expected': seen,
        'reason': reason,
      });

  Future<void> approveAdjustment(Actor actor, String id) => _do(actor, 'stock.approve', {'id': id});
  Future<void> rejectAdjustment(Actor actor, String id, String reason) =>
      _do(actor, 'stock.reject', {'id': id, 'reason': reason});

  /// From a phone, what it expected goes along: the count is against that, and
  /// not against what the desktop has by the time it arrives.
  Future<String> openCount(Actor actor, String warehouseId) async => _do(actor, 'count.open', {
        'warehouse': warehouseId,
        'expected': queue == null
            ? null
            : [
                for (final g in await inventory.expected(warehouseId))
                  {'product': g.productId, 'batch': g.batchId, 'quantity': g.quantity}
              ],
      });

  Future<void> postCount(Actor actor, String id, Map<String, int> countedByItem) =>
      _do(actor, 'count.post', {'id': id, 'counted': countedByItem});
  Future<void> cancelCount(Actor actor, String id) => _do(actor, 'count.cancel', {'id': id});
  Future<void> approveCount(Actor actor, String id) => _do(actor, 'count.approve', {'id': id});
  Future<void> rejectCount(Actor actor, String id, String reason) =>
      _do(actor, 'count.reject', {'id': id, 'reason': reason});

  // ---------------------------------------------------------------- Routes and trips

  Future<String> saveRoute(Actor actor, {required String name, required List<String> customerIds, String? id}) =>
      _do(actor, 'route.save', {'id': id, 'name': name, 'customers': customerIds});
  Future<Removal> removeRoute(Actor actor, String id) => _do(actor, 'route.remove', {'id': id});
  Future<void> restoreRoute(Actor actor, String id) => _do(actor, 'route.restore', {'id': id});

  Future<String> createTrip(Actor actor,
          {required String representativeId, required String warehouseId, required String date, String? routeId}) =>
      _do(actor, 'trip.new',
          {'representative': representativeId, 'warehouse': warehouseId, 'date': date, 'route': routeId});

  Future<void> updateTrip(Actor actor, String id,
          {required String representativeId, required String warehouseId, required String date, String? routeId}) =>
      _do(actor, 'trip.save',
          {'id': id, 'representative': representativeId, 'warehouse': warehouseId, 'date': date, 'route': routeId});

  Future<void> cancelTrip(Actor actor, String id) => _do(actor, 'trip.cancel', {'id': id});
  Future<void> markReturned(Actor actor, String id) => _do(actor, 'trip.returned', {'id': id});
  Future<void> closeTrip(Actor actor, String id) => _do(actor, 'trip.close', {'id': id});

  Future<void> takeBack(Actor actor,
          {required String tripId, required String productId, required String batchId, required int quantity}) =>
      _do(actor, 'trip.take_back', {'id': tripId, 'product': productId, 'batch': batchId, 'quantity': quantity});

  Future<String> settle(Actor actor, String tripId,
          {required int actualCash,
          required Map<String, int> counted,
          Map<String, Explanation> explained = const {},
          String? note}) =>
      _do(actor, 'trip.settle', {
        'id': tripId,
        'amount': actualCash,
        'counted': counted,
        'explained': [
          for (final MapEntry(key: about, value: e) in explained.entries)
            {'about': about, 'reason': e.text, 'how': e.resolution.code}
        ],
        'note': note,
      });

  /// Loads are named by their trip, which has one at a time: a phone need not
  /// know of the one that was begun at the desktop.
  Future<void> requestLoad(Actor actor,
          {required String tripId, required String productId, required int quantity}) =>
      _do(actor, 'load.request', {'trip': tripId, 'product': productId, 'quantity': quantity});

  /// Says how much of a product is on the car now, in base units.
  Future<void> setLoaded(Actor actor,
          {required String tripId, required String productId, required int quantity}) =>
      _do(actor, 'load.set', {'trip': tripId, 'product': productId, 'quantity': quantity});

  /// One scan loads one of that unit, on top of what others load meanwhile.
  /// Answers the product's name.
  Future<String> scan(Actor actor, {required String tripId, required String barcode}) async {
    final (:unit, :product) = await distribution.scanned(barcode);
    await _do<void>(actor, 'load.add', {'trip': tripId, 'product': unit.productId, 'quantity': unit.factor});
    return product;
  }

  Future<void> handOver(Actor actor,
          {required String tripId, required Confirmation confirmation, String? note, String? shortageNote}) =>
      _do(actor, 'load.hand_over',
          {'trip': tripId, 'confirmation': confirmation.code, 'note': note, 'reason': shortageNote});

  /// Makes out an invoice for a representative to take along, or changes it.
  Future<String> prepare(Actor actor,
          {required String tripId,
          required String customerId,
          required List<OfficeLineInput> lines,
          String? note,
          bool addToLoad = true,
          String? id}) async =>
      _do(actor, 'prepared.save', {
        'id': id,
        'trip': tripId,
        'party': customerId,
        'lines': await _priced(customerId, lines),
        'note': note,
        'add_to_load': addToLoad,
      });

  Future<void> cancelPrepared(Actor actor, String id) => _do(actor, 'prepared.cancel', {'id': id});

  // ---------------------------------------------------------------- Approvals

  /// What a representative sent.
  Future<void> approve(Actor actor, String opId, {Map<String, String> conditions = const {}}) =>
      _do(actor, 'field.approve', {'id': opId, 'conditions': conditions});
  Future<void> reject(Actor actor, String opId, String reason) =>
      _do(actor, 'field.reject', {'id': opId, 'reason': reason});
  Future<void> hold(Actor actor, String opId, {required bool flag, required String reason}) =>
      _do(actor, 'field.hold', {'id': opId, 'flag': flag, 'reason': reason});
  Future<void> release(Actor actor, String opId) => _do(actor, 'field.release', {'id': opId});

  /// Answers what still prevents it, or null.
  Future<String?> retryConflict(Actor actor, String opId) => _do(actor, 'field.retry', {'id': opId});
  Future<void> resolveException(Actor actor, String invoiceId, ExceptionResolution how, String reason) =>
      _do(actor, 'field.resolve', {'id': invoiceId, 'how': how.name, 'reason': reason});

  /// What an office user entered on a phone, called [name] in the list of what
  /// was decided. With [force] it takes the place of what others changed since.
  Future<void> approveEntry(Actor actor, String opId, {bool force = false, String? name}) =>
      _do(actor, 'entry.approve', {'id': opId, 'force': force, 'name': name});
  Future<void> rejectEntry(Actor actor, String opId, String reason, {String? name}) =>
      _do(actor, 'entry.reject', {'id': opId, 'reason': reason, 'name': name});

  /// Takes back what one entered oneself, while nobody has decided it.
  Future<void> withdrawEntry(Actor actor, String opId, {String? name}) =>
      _do(actor, 'entry.withdraw', {'id': opId, 'name': name});

  // ---------------------------------------------------------------- Two at the same record

  /// The record that [kind] changes, as it is here now, under the names its
  /// arguments have. Null for what changes none, or cannot be done to a record
  /// that somebody else has changed meanwhile.
  Future<Map<String, Object?>?> asItIs(String kind, Map<String, Object?> args) async {
    final a = _Args(args);
    if (kind.endsWith('.save') && a.maybe<String>('id') == null) return null;
    final db = catalog.db;
    String id() => a.get('id');
    Future<Map<String, int>> onLoad(int Function(LoadLine) of) async {
      final order = await distribution.openOrder(a.get('trip'));
      return {
        if (order != null)
          for (final l in await distribution.lines(order.id)) l.productId: of(l)
      };
    }

    final now = switch (kind) {
      'customer.save' => await () async {
          final c = await (db.select(db.customers)..where((c) => c.id.equals(id()))).getSingle();
          final at = await (db.select(db.customerAddresses)
                ..where((x) => x.customerId.equals(id()) & x.isPrimary.equals(1)))
              .getSingleOrNull();
          return {
            'name': c.name,
            'category': c.category,
            'phone': c.phone,
            'phone2': c.phone2,
            'address': at?.address,
            'latitude': at?.latitude,
            'longitude': at?.longitude,
            'representative': c.representativeId,
            'credit_limit': c.creditLimit,
          };
        }(),
      'customer.status' => {
          'status': (await (db.select(db.customers)..where((c) => c.id.equals(id()))).getSingle()).status
        },
      'customer.opening' => {'amount': await customers.openingBalance(id()) ?? 0},
      'supplier.save' || 'supplier.opening' => await () async {
          final x = await (db.select(db.suppliers)..where((x) => x.id.equals(id()))).getSingle();
          return kind == 'supplier.save' ? {'name': x.name, 'phone': x.phone} : {'amount': x.openingBalance};
        }(),
      'product.save' => await () async {
          final p = await (db.select(db.products)..where((p) => p.id.equals(id()))).getSingle();
          return {
            'sku': p.sku,
            'name': p.nameAr,
            'name_en': p.nameEn,
            'category': p.categoryId,
            'brand': p.brandId,
            'tax': p.taxRateBp,
            'min_stock': p.minStock,
            'expires': p.tracksExpiry == 1,
            'units': [
              for (final u in await catalog.unitsOf(p.id))
                {
                  'unit': u.unit.unitId,
                  'factor': u.unit.factor,
                  'barcode': u.unit.barcode,
                  'price': u.salePrice,
                  'minimum': u.minSalePrice,
                }
            ],
          };
        }(),
      'unit.save' => await () async {
          final u = await (db.select(db.units)..where((u) => u.id.equals(id()))).getSingle();
          return {'name': u.nameAr, 'name_en': u.nameEn, 'symbol': u.symbol};
        }(),
      'category.save' => {
          'name': (await (db.select(db.categories)..where((c) => c.id.equals(id()))).getSingle()).nameAr
        },
      'brand.save' => {'name': (await (db.select(db.brands)..where((b) => b.id.equals(id()))).getSingle()).nameAr},
      'money_category.save' => {
          'name': (await (db.select(db.expenseCategories)..where((c) => c.id.equals(id()))).getSingle()).nameAr
        },
      'expense.edit' => await () async {
          final e = await (db.select(db.expenses)..where((e) => e.id.equals(id()))).getSingle();
          return {'party': e.categoryId, 'note': e.description};
        }(),
      'warehouse.save' => await () async {
          final w = await (db.select(db.warehouses)..where((w) => w.id.equals(id()))).getSingle();
          return {'code': w.code, 'name': w.name, 'address': w.address};
        }(),
      'route.save' => await () async {
          final r = await (db.select(db.routes)..where((r) => r.id.equals(id()))).getSingle();
          return {'name': r.name, 'customers': [for (final c in await distribution.routeCustomers(r.id)) c.id]};
        }(),
      'trip.save' => await () async {
          final t = await (db.select(db.trips)..where((t) => t.id.equals(id()))).getSingle();
          return {
            'representative': t.representativeId,
            'warehouse': t.warehouseId,
            'date': t.scheduledDate,
            'route': t.routeId,
          };
        }(),
      'trip.settle' => await () async {
          final p = await settlements.preview(id());
          return {'due': p.expectedCash, 'with_them': {for (final l in p.lines) l.batchId: l.expected}};
        }(),
      'load.request' => {'quantity': (await onLoad((l) => l.requested))[a.get<String>('product')] ?? 0},
      'load.set' => {'quantity': (await onLoad((l) => l.loaded))[a.get<String>('product')] ?? 0},
      'load.hand_over' => {'loaded': await onLoad((l) => l.loaded)},
      'prepared.save' => await () async {
          final v = await (db.select(db.preparedInvoices)..where((v) => v.id.equals(id()))).getSingle();
          return {
            'party': v.customerId,
            'lines': [
              for (final i in await office.itemsOf(v.id))
                {'unit': i.productUnitId, 'quantity': i.unitQty, 'price': i.unitPrice, 'discount': i.discount}
            ],
            'note': v.note,
          };
        }(),
      _ => null,
    };
    return now == null ? null : jsonDecode(jsonEncode(now)) as Map<String, Object?>;
  }

  /// The arguments to carry [kind] out with, now that the record it changes is
  /// [now] and no longer as it [was] when they were entered. What only somebody
  /// else changed is left as they made it. The same thing changed by both, to
  /// different ends, is a conflict; with [force] the entry has its way.
  static Map<String, Object?> together(
      Map<String, Object?> args, Map<String, Object?> was, Map<String, Object?> now, {bool force = false}) {
    final result = {...args}, conflicts = <String>[];
    for (final field in was.keys) {
      final before = plain(was[field]), here = plain(now[field]);
      if (here == before) continue;
      if (args.containsKey(field)) {
        final wanted = plain(args[field]);
        if (wanted == before) result[field] = now[field];
        if (wanted == before || wanted == here) continue;
      }
      conflicts.add(field);
    }
    if (conflicts.isNotEmpty && !force) throw EntryConflict(conflicts);
    return result;
  }

  /// To compare by: an empty box is nothing, and lines are the same in any order.
  static String plain(Object? value) {
    if (value is List<Object?> && value.every((v) => v is Map)) return '${[for (final v in value) plain(v)]..sort()}';
    if (value is Map<String, Object?>) {
      return '${[for (final k in value.keys.toList()..sort()) if (plain(value[k]) != '') '$k=${plain(value[k])}']}';
    }
    if (value is List<Object?>) return '${[for (final v in value) plain(v)]}';
    if (value is double && value == value.roundToDouble()) return '${value.toInt()}';
    return value == null ? '' : '$value'.trim();
  }

  // ---------------------------------------------------------------- Carrying out

  /// Does what [kind] says with [args], by the rules and the permissions of the
  /// place this runs in. [at] is when a phone entered it; another day chosen on
  /// a paper comes before it.
  Future<dynamic> perform(Actor actor, String kind, Map<String, Object?> args, {int? at}) async {
    final a = _Args(args);
    final when = a.maybe<int>('at') ?? at;
    String party() => a.get('party');
    String id() => a.get('id');
    switch (kind) {
      case 'sale.new':
        return office.sell(actor,
            warehouseId: a.get('warehouse'),
            customerId: party(),
            lines: a.saleLines(),
            paid: a.maybe('paid'),
            method: a.get('method'),
            reference: a.maybe('reference'),
            note: a.maybe('note'),
            issuedAt: when);
      case 'sale.replace':
        return office.replace(actor, id(),
            warehouseId: a.get('warehouse'),
            customerId: party(),
            lines: a.saleLines(),
            paid: a.maybe('paid'),
            method: a.get('method'),
            reference: a.maybe('reference'),
            note: a.maybe('note'));
      case 'sale.undo':
        return a.get<bool>('office')
            ? office.undo(actor, id(), a.get('reason'))
            : finance.reverseInvoice(actor, id(), a.get('reason'));
      case 'return.new':
        return office.takeReturn(actor,
            warehouseId: a.get('warehouse'),
            customerId: party(),
            lines: a.paperLines(),
            paid: a.maybe('paid'),
            method: a.get('method'),
            reference: a.maybe('reference'),
            invoiceId: a.maybe('against'),
            note: a.maybe('note'),
            at: when);
      case 'return.replace':
        return office.replaceReturn(actor, id(),
            warehouseId: a.get('warehouse'),
            customerId: party(),
            lines: a.paperLines(),
            paid: a.maybe('paid'),
            method: a.get('method'),
            reference: a.maybe('reference'),
            invoiceId: a.maybe('against'),
            note: a.maybe('note'));
      case 'return.undo':
        return office.undoReturn(actor, id(), a.get('reason'));
      case 'purchase.new':
        return office.purchase(actor,
            warehouseId: a.get('warehouse'),
            supplierId: party(),
            lines: a.paperLines(),
            paid: a.maybe('paid'),
            method: a.get('method'),
            reference: a.maybe('reference'),
            note: a.maybe('note'),
            at: when);
      case 'purchase.replace':
        return office.replacePurchase(actor, id(),
            warehouseId: a.get('warehouse'), supplierId: party(), lines: a.paperLines(), note: a.maybe('note'));
      case 'purchase.undo':
        return inventory.cancelReceipt(actor, id(), a.get('reason'));
      case 'sent_back.new':
        return office.sendBack(actor,
            warehouseId: a.get('warehouse'),
            supplierId: party(),
            lines: a.paperLines(),
            paid: a.maybe('paid'),
            method: a.get('method'),
            reference: a.maybe('reference'),
            receipt: a.maybe('against'),
            note: a.maybe('note'),
            at: when);
      case 'sent_back.replace':
        return office.replaceSentBack(actor, id(),
            warehouseId: a.get('warehouse'),
            supplierId: party(),
            lines: a.paperLines(),
            receipt: a.maybe('against'),
            note: a.maybe('note'));
      case 'sent_back.undo':
        return office.undoSentBack(actor, id(), a.get('reason'));

      case 'collection.new':
        return finance.receive(actor,
            customerId: party(),
            amount: a.get('amount'),
            method: a.get('method'),
            reference: a.maybe('reference'),
            at: when);
      case 'collection.replace':
        return finance.replaceCollection(actor, id(),
            customerId: party(),
            amount: a.get('amount'),
            method: a.get('method'),
            reference: a.maybe('reference'));
      case 'collection.undo':
        return finance.reverseCollection(actor, id(), a.get('reason'));
      case 'expense.new':
        return finance.pay(actor,
            categoryId: party(), amount: a.get('amount'), description: a.maybe('note'), at: when);
      case 'expense.edit':
        return finance.editExpense(actor, id(), categoryId: party(), description: a.maybe('note'));
      case 'expense.replace':
        return finance.replaceExpense(actor, id(),
            categoryId: party(), amount: a.get('amount'), description: a.maybe('note'));
      case 'expense.undo':
        return finance.reverseExpense(actor, id(), a.get('reason'));
      case 'voucher.new':
        final code = a.get<String>('kind');
        return finance.voucher(
            actor,
            VoucherKind.values.where((k) => k.code == code).firstOrNull ?? (throw const MalformedEntry('kind')),
            forId: party(),
            amount: a.get('amount'),
            method: a.get('method'),
            reference: a.maybe('reference'),
            description: a.maybe('note'),
            at: when);
      case 'voucher.replace':
        return finance.replaceVoucher(actor, id(),
            forId: party(),
            amount: a.get('amount'),
            method: a.get('method'),
            reference: a.maybe('reference'),
            description: a.maybe('note'));
      case 'voucher.undo':
        return finance.reverseVoucher(actor, id(), a.get('reason'));
      case 'money_category.save':
        return finance.saveCategory(actor, a.get('name'), id: a.maybe('id'));
      case 'money_category.remove':
        return finance.removeCategory(actor, id());
      case 'money_category.restore':
        return finance.restoreCategory(actor, id());

      case 'customer.save':
        return customers.save(
            actor,
            CustomerInput(
                name: a.get('name'),
                code: a.maybe('code'),
                category: a.maybe('category'),
                phone: a.maybe('phone'),
                phone2: a.maybe('phone2'),
                address: a.maybe('address'),
                latitude: a.maybe<num>('latitude')?.toDouble(),
                longitude: a.maybe<num>('longitude')?.toDouble(),
                representativeId: a.maybe('representative'),
                creditLimit: a.get('credit_limit')),
            id: a.maybe('id'));
      case 'customer.status':
        return customers.setStatus(actor, id(), a.get('status'));
      case 'customer.remove':
        return customers.remove(actor, id());
      case 'customer.opening':
        return customers.changeOpeningBalance(actor, id(), a.get('amount'));
      case 'customer.of_supplier':
        return customers.addSupplierAsCustomer(actor, id());
      case 'supplier.save':
        return inventory.saveSupplier(actor, name: a.get('name'), phone: a.maybe('phone'), id: a.maybe('id'));
      case 'supplier.remove':
        return inventory.removeSupplier(actor, id());
      case 'supplier.restore':
        return inventory.restoreSupplier(actor, id());
      case 'supplier.opening':
        return inventory.setSupplierOpening(actor, id(), a.get('amount'));
      case 'supplier.of_customer':
        return inventory.addCustomerAsSupplier(actor, id());
      case 'supplier.join':
        return inventory.joinSupplier(actor, customerId: id(), supplierId: a.get('supplier'));

      case 'product.save':
        return catalog.saveProduct(
            actor,
            ProductInput(
                sku: a.get('sku'),
                nameAr: a.get('name'),
                nameEn: a.maybe('name_en'),
                categoryId: a.maybe('category'),
                brandId: a.maybe('brand'),
                taxRateBp: a.get('tax'),
                minStock: a.get('min_stock'),
                tracksExpiry: a.get('expires'),
                units: [
                  for (final u in a.list('units'))
                    UnitInput(
                        unitId: u.get('unit'),
                        factor: u.get('factor'),
                        barcode: u.maybe('barcode'),
                        salePrice: u.maybe('price'),
                        minSalePrice: u.maybe('minimum'))
                ]),
            id: a.maybe('id'),
            changeUnits: a.get('change_units'));
      case 'product.remove':
        return catalog.removeProduct(actor, id());
      case 'product.archive':
        return catalog.setArchived(actor, id(), archived: a.get('archived'));
      case 'unit.save':
        return catalog.saveUnit(actor,
            nameAr: a.get('name'), nameEn: a.get('name_en'), symbol: a.get('symbol'), id: a.maybe('id'));
      case 'unit.remove':
        return catalog.removeUnit(actor, id());
      case 'category.save':
        return catalog.saveCategory(actor, a.get('name'), id: a.maybe('id'));
      case 'category.remove':
        return catalog.removeCategory(actor, id());
      case 'brand.save':
        return catalog.saveBrand(actor, a.get('name'), id: a.maybe('id'));
      case 'brand.remove':
        return catalog.removeBrand(actor, id());
      case 'warehouse.save':
        return inventory.saveWarehouse(actor,
            code: a.get('code'), name: a.get('name'), address: a.maybe('address'), id: a.maybe('id'));
      case 'warehouse.remove':
        return inventory.removeWarehouse(actor, id());
      case 'warehouse.restore':
        return inventory.restoreWarehouse(actor, id());
      case 'stock.transfer':
        return inventory.transfer(actor,
            fromWarehouseId: a.get('warehouse'),
            toWarehouseId: a.get('to'),
            productId: a.get('product'),
            quantity: a.get('quantity'));
      case 'stock.set_aside':
        return inventory.reclassify(actor,
            warehouseId: a.get('warehouse'),
            productId: a.get('product'),
            batchId: a.get('batch'),
            from: a.bucket('bucket'),
            to: a.bucket('to_bucket'),
            quantity: a.get('quantity'),
            reason: a.get('reason'));
      case 'stock.write_off':
        return inventory.writeOff(actor,
            warehouseId: a.get('warehouse'),
            productId: a.get('product'),
            batchId: a.get('batch'),
            bucket: a.bucket('bucket'),
            quantity: a.get('quantity'),
            reason: a.get('reason'));
      case 'stock.correct':
        return inventory.correctQuantity(actor,
            warehouseId: a.get('warehouse'),
            productId: a.get('product'),
            batchId: a.maybe('batch'),
            quantity: a.get('quantity'),
            seen: a.get('expected'),
            reason: a.maybe('reason'));
      case 'stock.approve':
        return inventory.approveAdjustment(actor, id());
      case 'stock.reject':
        return inventory.rejectAdjustment(actor, id(), a.get('reason'));
      case 'count.open':
        return inventory.openCount(actor, a.get('warehouse'),
            seen: a.maybe<List<Object?>>('expected') == null
                ? null
                : [
                    for (final g in a.list('expected'))
                      (productId: g.get('product'), batchId: g.get('batch'), quantity: g.get('quantity'))
                  ]);
      case 'count.post':
        return inventory.postCount(actor, id(), a.table<int>('counted'));
      case 'count.cancel':
        return inventory.cancelCount(actor, id());
      case 'count.approve':
        return inventory.approveCount(actor, id());
      case 'count.reject':
        return inventory.rejectCount(actor, id(), a.get('reason'));

      case 'route.save':
        return distribution.saveRoute(actor,
            name: a.get('name'),
            customerIds: [
              for (final c in a.get<List<Object?>>('customers')) c is String ? c : throw const MalformedEntry('customers')
            ],
            id: a.maybe('id'));
      case 'route.remove':
        return distribution.removeRoute(actor, id());
      case 'route.restore':
        return distribution.restoreRoute(actor, id());
      case 'trip.new':
        return distribution.createTrip(actor,
            representativeId: a.get('representative'),
            warehouseId: a.get('warehouse'),
            date: a.get('date'),
            routeId: a.maybe('route'));
      case 'trip.save':
        return distribution.updateTrip(actor, id(),
            representativeId: a.get('representative'),
            warehouseId: a.get('warehouse'),
            date: a.get('date'),
            routeId: a.maybe('route'));
      case 'trip.cancel':
        return distribution.cancelTrip(actor, id());
      case 'trip.returned':
        return distribution.markReturned(actor, id());
      case 'trip.close':
        return distribution.closeTrip(actor, id());
      case 'trip.take_back':
        return distribution.takeBack(actor,
            tripId: id(), productId: a.get('product'), batchId: a.get('batch'), quantity: a.get('quantity'));
      case 'trip.settle':
        return settlements.settle(actor, id(),
            actualCash: a.get('amount'),
            counted: a.table<int>('counted'),
            explained: {
              for (final e in a.list('explained'))
                e.get<String>('about'): (
                  text: e.get<String>('reason'),
                  resolution: Resolution.values.where((r) => r.code == e.get<String>('how')).firstOrNull ??
                      (throw const MalformedEntry('how'))
                )
            },
            note: a.maybe('note'));
      case 'load.request':
        return distribution.requestLoad(actor,
            tripId: a.get('trip'), productId: a.get('product'), quantity: a.get('quantity'));
      case 'load.add':
        return distribution.load(actor,
            orderId: (await _load(a)).id, productId: a.get('product'), quantity: a.get('quantity'));
      case 'load.set':
        final order = await _load(a), product = a.get<String>('product');
        final line = (await distribution.lines(order.id)).where((l) => l.productId == product).firstOrNull;
        return distribution.load(actor,
            orderId: order.id, productId: product, quantity: a.get<int>('quantity') - (line?.loaded ?? 0));
      case 'load.hand_over':
        return distribution.handOver(actor,
            orderId: (await _load(a)).id,
            confirmation: Confirmation.values.where((c) => c.code == a.get<String>('confirmation')).firstOrNull ??
                (throw const MalformedEntry('confirmation')),
            note: a.maybe('note'),
            shortageNote: a.maybe('reason'));
      case 'prepared.save':
        return office.save(actor,
            tripId: a.get('trip'),
            customerId: party(),
            lines: a.saleLines(),
            note: a.maybe('note'),
            addToLoad: a.get('add_to_load'),
            id: a.maybe('id'));
      case 'prepared.cancel':
        return office.cancel(actor, id());

      case 'field.approve':
        return approvals.approve(actor, id(), conditions: a.table<String>('conditions'));
      case 'field.reject':
        return approvals.reject(actor, id(), a.get('reason'));
      case 'field.hold':
        return approvals.hold(actor, id(), flag: a.get('flag'), reason: a.get('reason'));
      case 'field.release':
        return approvals.release(actor, id());
      case 'field.retry':
        return approvals.retryConflict(actor, id());
      case 'field.resolve':
        return approvals.resolveException(
            actor,
            id(),
            ExceptionResolution.values.asNameMap()[a.get<String>('how')] ?? (throw const MalformedEntry('how')),
            a.get('reason'));
      case 'entry.approve':
        return review.approve(actor, id(), force: a.get('force'));
      case 'entry.reject':
        return review.reject(actor, id(), a.get('reason'));
      case 'entry.withdraw':
        return review.withdraw(actor, id());
      default:
        throw MalformedEntry(kind);
    }
  }

  Future<DispatchOrder> _load(_Args a) async =>
      await distribution.openOrder(a.get('trip')) ?? (throw const RecordException(RecordError.notFound, 'load'));
}

/// The arguments of one entry. They may have come over the network, so nothing
/// is taken to be of the right type.
class _Args {
  const _Args(this._values);
  final Map<String, Object?> _values;

  T? maybe<T extends Object>(String name) => switch (_values[name]) {
        null => null,
        final T value => value,
        _ => throw MalformedEntry(name),
      };

  T get<T extends Object>(String name) => maybe<T>(name) ?? (throw MalformedEntry(name));

  List<_Args> list(String name) => [
        for (final item in get<List<Object?>>(name))
          _Args(item is Map<String, Object?> ? item : throw MalformedEntry(name))
      ];

  Map<String, T> table<T extends Object>(String name) => {
        for (final e in get<Map<String, Object?>>(name).entries)
          e.key: switch (e.value) { final T value => value, _ => throw MalformedEntry(name) }
      };

  Bucket bucket(String name) => Bucket.values.asNameMap()[get<String>(name)] ?? (throw MalformedEntry(name));

  List<OfficeLineInput> saleLines() => [
        for (final l in list('lines'))
          OfficeLineInput(
              productUnitId: l.get('unit'),
              quantity: l.get('quantity'),
              price: l.maybe('price'),
              discount: l.get('discount'))
      ];

  List<PaperLineInput> paperLines() => [
        for (final l in list('lines'))
          PaperLineInput(
              productUnitId: l.get('unit'),
              quantity: l.get('quantity'),
              price: l.get('price'),
              discount: l.get('discount'),
              condition: l.bucket('condition'),
              batchNo: l.maybe('batch'),
              expiryDate: l.maybe('expiry'),
              unitCost: l.maybe('cost'))
      ];
}
