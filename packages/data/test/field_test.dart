import 'dart:convert';

import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:test/test.dart';

/// The desktop loads a representative, the phone takes the snapshot (through
/// JSON, as over the network) and works on its own.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late DesktopDatabase central;
  late RepresentativeDatabase local;
  late Inventory inventory;
  late Distribution distribution;
  late CustomerBook customers;
  late FieldSnapshot snapshots;
  late FieldBook phone;
  late Actor owner;
  late String representative, warehouse, trip, tea, pieceUnit, cartonUnit, shop;
  var signed = <OperationHeader>[];

  Future<void> download() async => phone.applySnapshot(
      jsonDecode(jsonEncode(await snapshots.forRepresentative(representative))) as Map<String, Object?>);

  setUp(() async {
    signed = [];
    central = DesktopDatabase(NativeDatabase.memory());
    local = RepresentativeDatabase(NativeDatabase.memory());
    final audit = AuditTrail(central);
    final catalog = Catalog(central, audit);
    inventory = Inventory(central, audit, catalog);
    distribution = Distribution(central, audit, inventory);
    customers = CustomerBook(central, audit);
    snapshots = FieldSnapshot(central);
    final accounts = Accounts(central, audit, hasher: const PasswordHasher(memoryKiB: 1024, iterations: 1));
    owner = await accounts.createOwner(username: 'boss', displayName: 'Boss', password: 'correct horse');
    representative = await accounts.createRepresentative(owner,
        username: 'ali', displayName: 'Ali', password: 'password-1', code: 'R1');
    await customers.setRepresentativeTerms(owner, representative,
        warehouseId: null,
        maxDiscountBp: 500,
        mayOverridePrice: false,
        maySellOnCredit: true,
        salesTarget: 100000,
        collectionTarget: null);
    final piece = await catalog.saveUnit(owner, nameAr: 'قطعة', nameEn: 'Piece', symbol: 'pc');
    final carton = await catalog.saveUnit(owner, nameAr: 'كرتونة', nameEn: 'Carton', symbol: 'ctn');
    warehouse = await inventory.saveWarehouse(owner, code: 'main', name: 'الرئيسي');
    final supplier = await inventory.saveSupplier(owner, name: 'المورد');
    tea = await catalog.saveProduct(
        owner,
        ProductInput(sku: 'TEA', nameAr: 'شاي', taxRateBp: 1400, units: [
          UnitInput(unitId: piece, factor: 1, barcode: '111', salePrice: 1000, minSalePrice: 900),
          UnitInput(unitId: carton, factor: 12, barcode: '112', salePrice: 11000),
        ]));
    await inventory.receive(owner,
        warehouseId: warehouse,
        supplierId: supplier,
        lines: [ReceiptLine(productId: tea, quantity: 100, unitCost: 500 * 10000)]);
    shop = await customers.save(
        owner, CustomerInput(name: 'بقالة النور', representativeId: representative, creditLimit: 50000));
    await customers.setOpeningBalance(owner, shop, 20000);
    trip = await distribution.createTrip(owner,
        representativeId: representative, warehouseId: warehouse, date: '2026-06-15');
    await distribution.requestLoad(owner, tripId: trip, productId: tea, quantity: 48);
    final order = (await distribution.openOrder(trip))!.id;
    await distribution.load(owner, orderId: order, productId: tea, quantity: 48);
    await distribution.handOver(owner, orderId: order, confirmation: Confirmation.paperSignature);

    await local.into(local.localUser).insert(LocalUserCompanion.insert(
        userId: 'u',
        representativeId: representative,
        username: 'ali',
        displayName: 'Ali',
        offlineVerifier: 'x',
        permissionsJson: '[]',
        maxDiscountBp: 0,
        mayOverridePrice: 0,
        maySellOnCredit: 0,
        serverCheckedAt: 0));
    await local.setSetting('device_id', 'device-1');
    await local.setSetting('device_code', 'D01');
    await local.setSetting('representative_code', 'R1');
    phone = FieldBook(local, sign: (header) async {
      signed.add(header);
      return List.filled(64, 1);
    });
    await download();
    final units = (await phone.products()).single.units;
    pieceUnit = units.firstWhere((u) => u.factor == 1).id;
    cartonUnit = units.firstWhere((u) => u.factor == 12).id;
  });
  tearDown(() async {
    await central.close();
    await local.close();
  });

  Matcher fails(FieldError error) => throwsA(isA<FieldException>().having((e) => e.error, 'error', error));
  SaleLine pieces(int quantity, {int discount = 0, int? price}) =>
      SaleLine(productId: tea, unitId: pieceUnit, quantity: quantity, discount: discount, price: price);
  Future<int> onHand([String bucket = 'sellable']) async {
    final rows = await (local.select(local.localStock)..where((s) => s.bucket.equals(bucket))).get();
    return rows.fold<int>(0, (s, r) => s + r.qty);
  }

  test('the download brings the trip, stock, terms and balance', () async {
    expect(await onHand(), 48);
    expect((await phone.currentTrip())!.status, 'in_progress');
    final customer = (await phone.customers()).single;
    expect((customer.customer.name, customer.balance), ('بقالة النور', 20000));
    expect((await phone.products(search: '112')).single.sku, 'TEA');
    expect((await phone.stock()).single.received, 48);
    expect((await local.select(local.localUser).getSingle()).maxDiscountBp, 500);
  });

  test('a sale takes stock, adds to the account and is signed once', () async {
    final id = await phone.sell(
        customerId: shop,
        lines: [SaleLine(productId: tea, unitId: cartonUnit, quantity: 2), pieces(3, discount: 100)],
        paid: 10000);
    final sale = await phone.invoice(id);
    // Two cartons and three pieces with 1.00 off, plus 14% tax per line.
    expect(sale.invoice.total, 25080 + 3306);
    expect(sale.invoice.number, 'R1-D01-INV-000001');
    expect(sale.invoice.paymentTerms, 'partial');
    expect(await onHand(), 48 - 27);
    expect(await phone.balanceOf(shop), 20000 + 28386 - 10000);
    expect(signed.map((h) => (h.type, h.deviceSeq)), [('sales_invoice', 1)]);
  });

  test('a carton that no batch holds whole is told apart from having too few pieces', () async {
    SaleLine cartons(int n) => SaleLine(productId: tea, unitId: cartonUnit, quantity: n);
    // Two batches of 30 and 18 pieces: forty-eight in all, but three whole cartons.
    await local.customStatement(
        "INSERT INTO local_batches (id, product_id, batch_no, expiry_date) SELECT 'second', product_id, 'B2', NULL FROM local_batches LIMIT 1");
    await local.customStatement('UPDATE local_stock SET qty = 30');
    await local.customStatement(
        "INSERT INTO local_stock (product_id, batch_id, bucket, qty) VALUES (?, 'second', 'sellable', 18)", [tea]);
    final total = (await phone.price(shop, cartons(4))).amounts.total;
    await expectLater(
        phone.sell(customerId: shop, lines: [cartons(4)], paid: total), fails(FieldError.outOfWholeUnits));
    expect(await onHand(), 48);
    await phone.sell(
        customerId: shop,
        lines: [cartons(3)],
        paid: (await phone.price(shop, cartons(3))).amounts.total);
    expect(await onHand(), 12);
  });

  test('refuses what the rules forbid, leaving nothing behind', () async {
    await expectLater(phone.sell(customerId: shop, lines: [pieces(49)], paid: 0), fails(FieldError.creditLimit));
    await expectLater(phone.sell(customerId: shop, lines: [pieces(30), pieces(19)], paid: 55860),
        fails(FieldError.outOfStock));
    await expectLater(phone.price(shop, pieces(1, discount: 51)), fails(FieldError.discountLimit));
    await expectLater(phone.price(shop, pieces(1, price: 800)), fails(FieldError.priceNotAllowed));
    expect((await onHand(), await phone.pendingCount()), (48, 0));
    expect(await local.select(local.localInvoices).get(), isEmpty);
  });

  test('a return credits what was charged, once, and is not resold', () async {
    final id = await phone.sell(customerId: shop, lines: [pieces(3)], paid: 0);
    ReturnLine back(int quantity) =>
        (productId: tea, quantity: quantity, reason: 'تالف', condition: 'damaged');
    await phone.takeReturn(customerId: shop, invoiceId: id, lines: [back(1)]);
    await phone.takeReturn(customerId: shop, invoiceId: id, lines: [back(2)]);
    await expectLater(
        phone.takeReturn(customerId: shop, invoiceId: id, lines: [back(1)]), fails(FieldError.tooMuchReturned));
    final returns = await local.select(local.localReturns).get();
    expect(returns.fold<int>(0, (s, r) => s + r.creditTotal), (await phone.invoice(id)).invoice.total);
    expect((await onHand(), await onHand('quarantine')), (45, 3));
  });

  test('downloading again does not give back what was sold offline', () async {
    await phone.sell(customerId: shop, lines: [pieces(10)], paid: 11400);
    await phone.collect(customerId: shop, amount: 5000, method: 'cash');
    final visit = await phone.checkIn(shop);
    await expectLater(phone.checkOut(visit, outcome: 'closed'), fails(FieldError.required));
    await phone.checkOut(visit, outcome: 'sale');
    final added = await phone.requestCustomer(name: 'محل جديد');
    await phone.addExpense(categoryId: 'exp-fuel', amount: 7500);

    await download();

    expect(await onHand(), 38);
    expect((await phone.stock()).single.sold, 10);
    expect(await phone.balanceOf(shop), 15000);
    expect((await phone.customers()).map((c) => c.customer.id), containsAll([shop, added]));
    final day = await phone.today();
    expect((day.sales, day.collections, day.expenses, day.pending), (11400, 16400, 7500, 5));
    expect(signed.map((h) => h.deviceSeq), [1, 2, 3, 4, 5]);
  });

  group('at the office', () {
    late Finance finance;
    late Approvals approvals;
    late Inbox inbox;
    late Directory photos;
    late Submitter sender;

    /// Hands over everything the phone has signed, as the server does.
    Future<void> send() async {
      for (final op in await phone.outboxAfter(0, maxCount: 100, maxBytes: 1 << 20)) {
        await inbox.accept(sender, (
          opId: op.opId,
          deviceSeq: op.deviceSeq,
          tripId: op.tripId,
          type: op.type,
          schemaVersion: op.schemaVersion,
          createdAt: op.createdAt,
          payload: op.payload,
          payloadSha256: op.payloadSha256,
          signature: Uint8List(64),
        ));
      }
    }

    setUp(() async {
      final audit = AuditTrail(central);
      photos = Directory.systemTemp.createTempSync('khazanti-test');
      inbox = Inbox(central, audit, inventory, attachments: photos);
      finance = Finance(central, audit);
      approvals = Approvals(central, audit, inbox: inbox, inventory: inventory, finance: finance);
      final device = await DeviceRegistry(central, audit).registerPending(
          representativeId: representative, publicKey: Uint8List(32), platform: 'android', name: 'Phone');
      sender = (deviceId: device.id, representativeId: representative, userId: owner.userId);
    });
    tearDown(() => photos.deleteSync(recursive: true));

    test('an approved sale is listed, found, opened line by line and reversed', () async {
      await phone.sell(
          customerId: shop,
          lines: [SaleLine(productId: tea, unitId: cartonUnit, quantity: 2), pieces(3, discount: 100)],
          paid: 0);
      await send();
      await approvals.approve(owner, (await approvals.queue()).single.incoming.operation.opId);
      expect(await finance.customerBalance(shop), 20000 + 28386);

      final listed = (await finance.invoiceList()).single;
      expect((listed.invoice.number, listed.customer, listed.representative),
          ('R1-D01-INV-000001', 'بقالة النور', 'Ali'));
      expect(await finance.invoiceList(search: 'النور'), hasLength(1));
      expect(await finance.invoiceList(search: 'INV-000001'), hasLength(1));
      expect(await finance.invoiceList(search: 'لا أحد'), isEmpty);

      final lines = await finance.invoiceLines(listed.invoice.id);
      expect(lines.map((l) => (l.product, l.unit, l.quantity, l.price, l.discount, l.total)),
          [('شاي', 'كرتونة', 2, 11000, 0, 25080), ('شاي', 'قطعة', 3, 1000, 100, 3306)]);

      await finance.reverseInvoice(owner, listed.invoice.id, 'خطأ');
      expect((await finance.invoiceList()).single.invoice.status, 'reversed');
      expect(await finance.customerBalance(shop), 20000);
    });

    test('paying more than the cash box holds is refused by name and leaves nothing', () async {
      final fuel = await finance.saveCategory(owner, 'وقود');
      await finance.receive(owner, customerId: shop, amount: 5000);
      await expectLater(finance.pay(owner, categoryId: fuel, amount: 5001),
          throwsA(isA<RecordException>().having((e) => e.field, 'field', 'balance')));
      expect(await finance.balance('cash-main'), 5000);
      await finance.pay(owner, categoryId: fuel, amount: 5000);
      expect(await finance.balance('cash-main'), 0);
    });

    test('the audit log names who acted and can be searched', () async {
      final audit = AuditTrail(central);
      await finance.receive(owner, customerId: shop, amount: 5000);
      final last = (await audit.entries()).first;
      expect((last.entry.action, last.user), ('finance.receipt', 'Boss'));
      expect(await audit.entries(search: 'Boss'), isNotEmpty);
      expect((await audit.entries(search: 'سند', actions: ['finance.receipt'])).map((l) => l.entry.action),
          ['finance.receipt']);
      expect(await audit.entries(search: 'لا شيء كهذا'), isEmpty);
    });

    test('an archived customer can still be found and brought back', () async {
      final empty = await customers.save(owner, const CustomerInput(name: 'مغلق'));
      await customers.setStatus(owner, empty, 'archived');
      expect((await customers.list()).map((c) => c.customer.id), isNot(contains(empty)));
      expect((await customers.list(includeArchived: true)).map((c) => c.customer.id), contains(empty));
    });
  });

  test('the phone learns the business name, and keeps it if an older desktop is silent', () async {
    expect(await phone.businessName(), isNull);
    await AppSettings(central).write(AppSettings.businessNameKey, 'شركة النور');
    await download();
    expect(await phone.businessName(), 'شركة النور');
    final older = jsonDecode(jsonEncode(await snapshots.forRepresentative(representative))) as Map<String, Object?>;
    await phone.applySnapshot(older..remove('business'));
    expect(await phone.businessName(), 'شركة النور');
  });
}
