import 'dart:convert';

import 'package:drift/drift.dart';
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
}
