import 'package:drift/native.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:test/test.dart';

void main() {
  useBundledSqlite();
  late DesktopDatabase db;
  late Catalog catalog;
  late Inventory inventory;
  late CustomerBook customers;
  late Dashboard dashboard;
  late Actor owner;
  late Actor accountant;
  late String piece, carton, main_, side, supplier;
  final today = DateTime(2026, 6, 15, 12);

  setUp(() async {
    db = DesktopDatabase(NativeDatabase.memory());
    final audit = AuditTrail(db);
    DateTime clock() => today;
    catalog = Catalog(db, audit, clock: clock);
    inventory = Inventory(db, audit, catalog, clock: clock);
    customers = CustomerBook(db, audit, clock: clock);
    dashboard = Dashboard(db, clock: clock);
    owner = await Accounts(db, audit, hasher: const PasswordHasher(memoryKiB: 1024, iterations: 1))
        .createOwner(username: 'boss', displayName: 'Boss', password: 'correct horse');
    accountant = Actor(userId: owner.userId, displayName: 'A', role: Role.accountant);
    piece = await catalog.saveUnit(owner, nameAr: 'قطعة', nameEn: 'Piece', symbol: 'pc');
    carton = await catalog.saveUnit(owner, nameAr: 'كرتونة', nameEn: 'Carton', symbol: 'ctn');
    main_ = await inventory.saveWarehouse(owner, code: 'main', name: 'الرئيسي');
    side = await inventory.saveWarehouse(owner, code: 'b2', name: 'الفرعي');
    supplier = await inventory.saveSupplier(owner, name: 'المورد');
  });
  tearDown(() async {
    // Whatever a test did, the balances must still equal the ledger.
    expect(await inventory.mismatchedBalances(), 0);
    await db.close();
  });

  Future<String> product(String sku, {bool expiry = false, int minStock = 0, String? barcode}) =>
      catalog.saveProduct(
          owner,
          ProductInput(sku: sku, nameAr: 'منتج $sku', tracksExpiry: expiry, minStock: minStock, units: [
            UnitInput(unitId: piece, factor: 1, barcode: barcode, salePrice: 600),
            UnitInput(unitId: carton, factor: 24, salePrice: 13000),
          ]));

  Future<int> held(String warehouse, String productId, [Bucket bucket = Bucket.sellable]) async =>
      (await inventory.stock(warehouse))
          .where((r) => r.productId == productId && r.bucket == bucket)
          .fold<int>(0, (sum, r) => sum + r.quantity);

  Future<void> receive(String productId, int quantity, int piasters,
          {String? batch, String? expiry, String? warehouse}) =>
      inventory.receive(owner, warehouseId: warehouse ?? main_, supplierId: supplier, lines: [
        ReceiptLine(
            productId: productId, quantity: quantity, unitCost: piasters * 10000, batchNo: batch, expiryDate: expiry)
      ]);

  Matcher fails(RecordError error) => throwsA(isA<RecordException>().having((e) => e.error, 'error', error));

  test('what was saved can be saved again with the same id, and a code stays unique', () async {
    expect(await inventory.saveWarehouse(owner, code: 'MAIN', name: 'الأول', address: 'شارع', id: main_), main_);
    final renamed = (await inventory.warehouses()).singleWhere((w) => w.id == main_);
    expect((renamed.name, renamed.address), ('الأول', 'شارع'));
    // Another warehouse's code is still taken.
    await expectLater(inventory.saveWarehouse(owner, code: 'b2', name: 'x', id: main_), fails(RecordError.duplicate));
    expect(await inventory.saveSupplier(owner, name: 'مورد جديد', phone: '012', id: supplier), supplier);
    expect((await inventory.suppliers()).singleWhere((x) => x.id == supplier).phone, '012');
    expect(await catalog.saveUnit(owner, nameAr: 'علبة', nameEn: 'Box', symbol: 'bx', id: piece), piece);
    expect((await catalog.units()).singleWhere((u) => u.id == piece).nameAr, 'علبة');
    final category = await catalog.saveCategory(owner, 'مشروبات');
    await catalog.saveCategory(owner, 'عصائر', id: category);
    expect((await catalog.categories()).single.nameAr, 'عصائر');
  });

  test('products keep unique codes, price history and their base unit', () async {
    final id = await product('A1', barcode: '622000');
    await expectLater(product('A1'), fails(RecordError.duplicate));
    await expectLater(product('A2', barcode: '622000'), fails(RecordError.duplicate));
    expect((await catalog.products(search: '622000')).single.id, id);
    expect((await catalog.unitsOf(id)).map((u) => (u.unit.factor, u.salePrice)), [(1, 600), (24, 13000)]);

    await catalog.saveProduct(owner,
        ProductInput(sku: 'A1', nameAr: 'جديد', units: [UnitInput(unitId: piece, factor: 1, salePrice: 650)]),
        id: id);
    final prices = await db.select(db.productPrices).get();
    expect(prices.where((p) => p.validTo != null), isNotEmpty);
    expect((await catalog.unitsOf(id)).single.salePrice, 650);

    await receive(id, 5, 400);
    await expectLater(
        catalog.saveProduct(owner,
            ProductInput(sku: 'A1', nameAr: 'x', units: [UnitInput(unitId: carton, factor: 1)]),
            id: id),
        fails(RecordError.inUse));
  });

  test('receiving averages cost and transfers carry it', () async {
    final id = await product('A1');
    await receive(id, 10, 400);
    await receive(id, 30, 600);
    expect(await inventory.averageCost(main_, id), 550 * 10000);

    await inventory.transfer(owner, fromWarehouseId: main_, toWarehouseId: side, productId: id, quantity: 20);
    expect([await held(main_, id), await held(side, id)], [20, 20]);
    expect(await inventory.averageCost(side, id), 550 * 10000);
    expect((await dashboard.load()).inventoryValue, 40 * 550);
  });

  test('stock never goes below zero and a failed transfer changes nothing', () async {
    final id = await product('A1');
    await receive(id, 10, 100);
    await expectLater(
        inventory.transfer(owner, fromWarehouseId: main_, toWarehouseId: side, productId: id, quantity: 11),
        fails(RecordError.insufficientStock));
    expect([await held(main_, id), await held(side, id)], [10, 0]);
    expect((await inventory.history()).length, 1);
  });

  test('batches leave first expiry first', () async {
    final id = await product('A1', expiry: true);
    await expectLater(receive(id, 5, 100), fails(RecordError.required));
    await receive(id, 5, 100, batch: 'LATE', expiry: '2027-01-01');
    await receive(id, 5, 100, batch: 'SOON', expiry: '2026-07-01');
    await inventory.transfer(owner, fromWarehouseId: main_, toWarehouseId: side, productId: id, quantity: 7);
    expect((await inventory.stock(side)).map((r) => (r.batchNo, r.quantity)).toSet(), {('SOON', 5), ('LATE', 2)});

    final figures = await dashboard.load();
    expect(figures.expiring.map((e) => (e.batchNo, e.quantity)), [('SOON', 5)]);
  });

  test('damaged goods leave sellable stock and can be written off', () async {
    final id = await product('A1', minStock: 9);
    await receive(id, 10, 100);
    final batch = (await inventory.stock(main_)).single.batchId;
    Future<void> damage(int quantity, String reason) => inventory.reclassify(owner,
        warehouseId: main_,
        productId: id,
        batchId: batch,
        from: Bucket.sellable,
        to: Bucket.damaged,
        quantity: quantity,
        reason: reason);
    await expectLater(damage(2, '  '), fails(RecordError.required));
    await damage(2, 'كسر');
    expect([await held(main_, id), await held(main_, id, Bucket.damaged)], [8, 2]);
    expect((await dashboard.load()).lowStock.single.quantity, 8);

    await inventory.writeOff(owner,
        warehouseId: main_, productId: id, batchId: batch, bucket: Bucket.damaged, quantity: 2, reason: 'إتلاف');
    expect(await held(main_, id, Bucket.damaged), 0);
    expect((await dashboard.load()).inventoryValue, 8 * 100);
  });

  test('a count posts only the differences, keeping later movements', () async {
    final a = await product('A1');
    final b = await product('B1');
    await receive(a, 10, 100);
    await receive(b, 10, 100);
    final count = await inventory.openCount(owner, main_);
    await expectLater(inventory.openCount(owner, main_), fails(RecordError.inUse));
    // Goods keep arriving while the shelves are being counted.
    await receive(a, 5, 100);
    final lines = await inventory.countLines(count);
    final counted = {for (final l in lines) l.item.id: l.item.productId == a ? 9 : 12};
    await inventory.postCount(owner, count, counted);
    expect([await held(main_, a), await held(main_, b)], [14, 12]);
    await expectLater(inventory.postCount(owner, count, counted), fails(RecordError.inUse));
  });

  test('the quantity of one product is put right by itself', () async {
    final a = await product('A1'), b = await product('B1');
    await receive(a, 60, 100);
    await receive(b, 10, 100);
    Future<void> correct(Actor who, String id, int quantity, {String? warehouse, int? seen}) =>
        inventory.correctQuantity(who,
            warehouseId: warehouse ?? main_, productId: id, quantity: quantity, seen: seen);
    // Down, up, away, and where there was none; nothing else moves.
    await correct(owner, a, 6);
    expect([await held(main_, a), await held(main_, b)], [6, 10]);
    await correct(owner, a, 45);
    expect(await held(main_, a), 45);
    await correct(owner, a, 7, warehouse: side);
    expect([await held(main_, a), await held(side, a)], [45, 7]);
    await correct(owner, b, 0);
    expect(await held(main_, b), 0);
    final rows = await inventory.quantitiesOf(b);
    expect([for (final r in rows) (r.warehouseId, r.quantity)], unorderedEquals([(main_, 0), (side, 0)]));
    await expectLater(correct(owner, a, -1), fails(RecordError.invalid));
    await correct(owner, a, 45); // The same again records nothing.
    expect(await inventory.counts(), hasLength(4));

    // What is held for a load stays.
    await inventory.reserve(owner, warehouseId: main_, productId: a, quantity: 40, sourceId: 'load');
    await expectLater(correct(owner, a, 39), fails(RecordError.insufficientStock));
    await correct(owner, a, 40);

    // Someone who may not approve asks for it, and until then no other count opens.
    final storekeeper = Actor(userId: owner.userId, displayName: 'S', role: Role.storekeeper);
    await correct(storekeeper, a, 9, warehouse: side);
    expect(await held(side, a), 7);
    await expectLater(correct(owner, a, 8, warehouse: side), fails(RecordError.inUse));
    final waiting = (await inventory.counts()).singleWhere((c) => c.status == 'counted');
    expect((await inventory.countLines(waiting.id)).single.item.countedQty, 9);
    await inventory.approveCount(owner, waiting.id);
    expect(await held(side, a), 9);

    // Entered on a phone that saw less than there is now: somebody has to look.
    await correct(owner, a, 5, warehouse: side, seen: 8);
    expect(await held(side, a), 9);

    // Goods with a date come in with one, and are then corrected by batch.
    final milk = await product('M1', expiry: true);
    expect(await inventory.quantitiesOf(milk), isEmpty);
    await expectLater(correct(owner, milk, 5), fails(RecordError.required));
    await receive(milk, 5, 100, batch: 'L1', expiry: '2027-01-01');
    final batch = (await inventory.quantitiesOf(milk)).single;
    await inventory.correctQuantity(owner,
        warehouseId: main_, productId: milk, batchId: batch.batchId, quantity: 3);
    expect(await held(main_, milk), 3);
  });

  test('permissions are enforced below the screens', () async {
    await expectLater(inventory.saveWarehouse(accountant, code: 'x', name: 'x'), throwsA(isA<AccessDenied>()));
    final storekeeper = Actor(userId: owner.userId, displayName: 'S', role: Role.storekeeper);
    await expectLater(customers.save(storekeeper, const CustomerInput(name: 'x')), throwsA(isA<AccessDenied>()));
  });

  test('customers get numbers and one opening balance', () async {
    final first = await customers.save(accountant, const CustomerInput(name: 'بقالة النور', address: 'طنطا'));
    await customers.save(accountant, const CustomerInput(name: 'سوبر ماركت'));
    await customers.setOpeningBalance(accountant, first, 15000);
    await expectLater(customers.setOpeningBalance(accountant, first, 1), fails(RecordError.duplicate));
    final list = await customers.list(search: 'النور');
    expect((list.single.customer.code, list.single.balance, list.single.address), (list.single.customer.code, 15000, 'طنطا'));
    // Whom goods were bought from is a customer, numbered before them.
    expect(list.single.customer.code, 'CUS-000002');
    expect((await customers.statement(first)).single.type, 'opening');
  });

  group('an invoice sold from the office', () {
    late Finance finance;
    late OfficeInvoices office;
    late String shop, tea, pieces, cartons;

    setUp(() async {
      final audit = AuditTrail(db);
      DateTime clock() => today;
      finance = Finance(db, audit, clock: clock);
      office = OfficeInvoices(db, audit,
          distribution: Distribution(db, audit, inventory, clock: clock), finance: finance, clock: clock);
      tea = await product('TEA');
      final units = await catalog.unitsOf(tea);
      pieces = units.first.unit.id;
      cartons = units.last.unit.id;
      await receive(tea, 50, 400);
      shop = await customers.save(owner, const CustomerInput(name: 'محل', creditLimit: 10000));
    });

    Future<String> sell(List<OfficeLineInput> lines, int paid, {String method = 'cash', String? reference}) =>
        office.sell(owner,
            warehouseId: main_, customerId: shop, lines: lines, paid: paid, method: method, reference: reference);

    test('may be paid by wallet or InstaPay, with a reference, into the bank box', () async {
      final line = [OfficeLineInput(productUnitId: pieces, quantity: 1)];
      await expectLater(sell(line, 600, method: 'wallet'), fails(RecordError.required));
      await expectLater(sell(line, 600, method: 'cheque', reference: 'x'), fails(RecordError.invalid));
      await sell(line, 300, method: 'wallet', reference: '01000000000');
      await sell(line, 300, method: 'instapay', reference: 'name@instapay');
      expect(await finance.balance('cash-main'), 0);
      expect(await finance.balance(await finance.bankBox()), 600);
      await finance.receive(owner, customerId: shop, amount: 100, method: 'wallet', reference: 'v-1');
      expect(await finance.balance(await finance.bankBox()), 700);
    });

    test('a supplier receipt is taken back once, and only while the goods are still there', () async {
      final number = (await inventory.receipts()).first.number;
      final sold = await sell([OfficeLineInput(productUnitId: cartons, quantity: 1)], 0);
      await expectLater(inventory.cancelReceipt(owner, number, 'خطأ'), fails(RecordError.insufficientStock));
      await office.undo(owner, sold, 'خطأ');
      expect(await held(main_, tea), 50);
      await inventory.cancelReceipt(owner, number, 'خطأ');
      expect(await held(main_, tea), 0);
      expect((await inventory.receipts()).first.cancelled, isTrue);
      await expectLater(inventory.cancelReceipt(owner, number, 'مرة أخرى'), fails(RecordError.inUse));
    });

    test('takes the goods, fills the box and leaves the rest on the account', () async {
      final id = await sell([
        OfficeLineInput(productUnitId: cartons, quantity: 1),
        OfficeLineInput(productUnitId: pieces, quantity: 2, discount: 100),
      ], 5000);
      // 130.00 and 2 x 6.00 less 1.00.
      expect(await held(main_, tea), 50 - 26);
      expect(await finance.balance('cash-main'), 5000);
      expect(await finance.customerBalance(shop), 14100 - 5000);
      final paper = await office.paper(id);
      expect((paper.invoice.number, paper.invoice.total, paper.paid, paper.warehouse, paper.representative),
          ('INV-000001', 14100, 5000, 'الرئيسي', null));
      expect(paper.items.map((i) => (i.unit, i.item.unitQty)), [('كرتونة', 1), ('قطعة', 2)]);
      // The paper says what was owed before it, and a later invoice starts from where this one ended.
      expect(paper.before, 0);
      final next = await sell([OfficeLineInput(productUnitId: pieces, quantity: 1)], 0);
      expect((await office.paper(next)).before, 14100 - 5000);
      expect((await office.paper(id)).before, 0);
      await office.undo(owner, next, 'خطأ');
      final profit = await Reports(db).run(owner, ReportKind.profit,
          from: today.subtract(const Duration(days: 1)), to: today.add(const Duration(days: 1)));
      expect(profit.rows.single.sublist(1), [26, 14100, 26 * 400, 14100 - 26 * 400]);

      await office.undo(owner, id, 'خطأ');
      expect(await held(main_, tea), 50);
      expect(await finance.balance('cash-main'), 0);
      expect(await finance.customerBalance(shop), 0);
      await expectLater(office.undo(owner, id, 'مرة أخرى'), fails(RecordError.inUse));
    });

    test('is refused whole: no stock, too much paid, a transfer without its reference', () async {
      await expectLater(sell([OfficeLineInput(productUnitId: pieces, quantity: 51)], 0),
          fails(RecordError.insufficientStock));
      Matcher field(String name) => throwsA(isA<RecordException>().having((e) => e.field, 'field', name));
      await expectLater(sell([OfficeLineInput(productUnitId: pieces, quantity: 1)], 601), field('paid'));
      await expectLater(
          sell([OfficeLineInput(productUnitId: pieces, quantity: 1)], 600, method: 'bank_transfer'), field('reference'));
      expect(await held(main_, tea), 50);
      expect(await finance.invoiceList(), isEmpty);
      // The numbers of refused invoices are not lost.
      await sell([OfficeLineInput(productUnitId: pieces, quantity: 1)], 600, method: 'bank_transfer', reference: '77');
      expect((await finance.invoiceList()).single.invoice.number, 'INV-000001');
      expect(await finance.balance(Finance.bankBoxId), 600);
    });

    test('a carton is not made up from two batches', () async {
      final milk = await product('MILK', expiry: true);
      await receive(milk, 20, 100, batch: 'A', expiry: '2026-07-01');
      await receive(milk, 30, 100, batch: 'B', expiry: '2026-08-01');
      final carton = (await catalog.unitsOf(milk)).last.unit.id;
      await sell([OfficeLineInput(productUnitId: carton, quantity: 1)], 13000);
      expect((await inventory.stock(main_)).where((r) => r.productId == milk).map((r) => (r.batchNo, r.quantity)).toSet(),
          {('A', 20), ('B', 6)});
      await expectLater(sell([OfficeLineInput(productUnitId: carton, quantity: 1)], 13000),
          throwsA(isA<RecordException>().having((e) => e.field, 'field', 'whole_units')));
    });
  });
}
