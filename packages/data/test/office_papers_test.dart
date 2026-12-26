import 'package:drift/native.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:test/test.dart';

/// Purchases with their papers, and returns both ways, entered at the office.
void main() {
  useBundledSqlite();
  late DesktopDatabase db;
  late Catalog catalog;
  late Inventory inventory;
  late Finance finance;
  late OfficeInvoices office;
  late Reports reports;
  late Actor owner;
  late String warehouse, supplier, shop, tea, teaPiece, teaCarton, milk, milkPiece;
  var now = DateTime(2026, 6, 15, 10);

  Matcher fails(RecordError error, [String? field]) =>
      throwsA(isA<RecordException>().having((e) => e.error, 'error', error).having((e) => e.field, 'field', field ?? anything));
  Future<int> held(String product, [Bucket bucket = Bucket.sellable]) async =>
      (await inventory.availableIn(warehouse, bucket))[product] ?? 0;
  Future<int> cash() => finance.balance(Finance.mainBoxId);
  Future<int> owed() async => (await inventory.supplierBalances())[supplier]!;
  Future<int> owes() => finance.customerBalance(shop);
  PaperLineInput line(String unit, int quantity, int price,
          {int discount = 0, Bucket condition = Bucket.sellable, String? batch, String? expiry}) =>
      PaperLineInput(
          productUnitId: unit,
          quantity: quantity,
          price: price,
          discount: discount,
          condition: condition,
          batchNo: batch,
          expiryDate: expiry);

  setUp(() async {
    now = DateTime(2026, 6, 15, 10);
    DateTime clock() => now;
    db = DesktopDatabase(NativeDatabase.memory());
    final audit = AuditTrail(db);
    catalog = Catalog(db, audit, clock: clock);
    inventory = Inventory(db, audit, catalog, clock: clock);
    finance = Finance(db, audit, clock: clock);
    final distribution = Distribution(db, audit, inventory, clock: clock);
    office = OfficeInvoices(db, audit, distribution: distribution, finance: finance, clock: clock);
    reports = Reports(db, clock: clock);
    owner = await Accounts(db, audit, hasher: const PasswordHasher(memoryKiB: 1024, iterations: 1))
        .createOwner(username: 'boss', displayName: 'Boss', password: 'correct horse');
    final piece = await catalog.saveUnit(owner, nameAr: 'قطعة', nameEn: 'Piece', symbol: 'pc');
    final carton = await catalog.saveUnit(owner, nameAr: 'كرتونة', nameEn: 'Carton', symbol: 'ct');
    warehouse = await inventory.saveWarehouse(owner, code: 'main', name: 'الرئيسي');
    supplier = await inventory.saveSupplier(owner, name: 'المورد');
    shop = await CustomerBook(db, audit, clock: clock).save(owner, const CustomerInput(name: 'محل'));
    tea = await catalog.saveProduct(
        owner,
        ProductInput(
            sku: 'TEA', nameAr: 'شاي', units: [UnitInput(unitId: piece, factor: 1), UnitInput(unitId: carton, factor: 12)]));
    milk = await catalog.saveProduct(owner,
        ProductInput(sku: 'MLK', nameAr: 'لبن', tracksExpiry: true, units: [UnitInput(unitId: piece, factor: 1)]));
    final units = await catalog.unitsOf(tea);
    teaPiece = units.first.unit.id;
    teaCarton = units.last.unit.id;
    milkPiece = (await catalog.unitsOf(milk)).single.unit.id;
    final till = await finance.saveCategory(owner, 'رصيد');
    await finance.voucher(owner, VoucherKind.generalIn, forId: till, amount: 1000000);
  });
  tearDown(() => db.close());

  Future<String> buyTea({int cartons = 10, int price = 12000, int discount = 0, int? paid = 0}) =>
      office.purchase(owner,
          warehouseId: warehouse,
          supplierId: supplier,
          paid: paid,
          note: 'ملاحظة',
          lines: [line(teaCarton, cartons, price, discount: discount)]);
  Future<String> sellTea(int quantity, int price, {int? paid = 0, int discount = 0}) => office.sell(owner,
      warehouseId: warehouse,
      customerId: shop,
      paid: paid,
      note: 'سلم بسرعة',
      lines: [OfficeLineInput(productUnitId: teaPiece, quantity: quantity, price: price, discount: discount)]);

  test('a purchase is read back as it was entered, and corrected', () async {
    final number = await buyTea(discount: 6000, paid: 50000);
    var paper = await office.open(PaperKind.purchase, number);
    expect((paper.party, paper.note, paper.paid, paper.status, paper.before), ('المورد', 'ملاحظة', 50000, 'posted', 0));
    final l = paper.lines.single;
    expect((l.unit, l.quantity, l.price, l.discount, l.total), ('كرتونة', 10, 12000, 6000, 114000));
    expect(await owed(), 64000);
    expect(await inventory.averageCost(warehouse, tea), 950 * 10000);
    now = now.add(const Duration(days: 2));
    final fresh = await office.replacePurchase(owner, number,
        warehouseId: warehouse, supplierId: supplier, lines: [line(teaCarton, 9, 12000)]);
    paper = await office.open(PaperKind.purchase, fresh);
    // On the old day, still paid what was paid.
    expect((paper.total, paper.paid, paper.at), (108000, 50000, DateTime(2026, 6, 15, 10).millisecondsSinceEpoch));
    expect((await office.open(PaperKind.purchase, number)).status, 'reversed');
    expect((await owed(), await held(tea)), (58000, 108));
    expect([for (final p in await office.papers(PaperKind.purchase)) (p.number, p.total, p.status)],
        [(fresh, 108000, 'posted'), (number, 114000, 'reversed')]);
    expect(await office.papers(PaperKind.purchase, search: 'مش موجود'), isEmpty);
  });

  test('a receipt of an earlier version opens too', () async {
    final number = await inventory.receive(owner,
        warehouseId: warehouse,
        supplierId: supplier,
        lines: [ReceiptLine(productId: tea, quantity: 24, unitCost: divideRounded(10000 * 10000, 12))]);
    final paper = await office.open(PaperKind.purchase, number);
    final l = paper.lines.single;
    expect((l.unit, l.quantity, l.price, l.total, paper.paid), ('كرتونة', 2, 10000, 20000, 0));
    expect((await office.lastDeal(buying: true, partyId: supplier, productId: tea))?.price, 833);
  });

  test('a customer returns part of an invoice, for credit and for cash', () async {
    await buyTea();
    final sale = await sellTea(30, 1500, discount: 3000);
    expect((await office.open(PaperKind.sale, sale)).note, 'سلم بسرعة');
    expect((await held(tea), await owes()), (90, 42000));
    // Bought for more since: what comes back is worth what it cost then.
    now = now.add(const Duration(days: 1));
    await buyTea(cartons: 10, price: 24000);
    final left = await office.returnable(await office.open(PaperKind.sale, sale));
    expect((left.single.quantity, left.single.discount), (30, 3000));
    Future<String> back(int quantity, {int? paid = 0, String? invoice, Bucket condition = Bucket.sellable}) =>
        office.takeReturn(owner,
            warehouseId: warehouse,
            customerId: shop,
            invoiceId: invoice,
            paid: paid,
            lines: [line(teaPiece, quantity, 1400, condition: condition)]);
    await expectLater(back(31, invoice: sale), fails(RecordError.invalid, 'returned'));
    final money = await cash();
    final first = await back(10, invoice: sale, paid: 4000);
    expect((await owes(), await cash(), await held(tea)), (42000 - 14000 + 4000, money - 4000, 220));
    final moved = (await db.customSelect("SELECT unit_cost_u AS c FROM inventory_movements WHERE type = 'customer_return'").getSingle())
        .read<int>('c');
    expect(moved, 1000 * 10000);
    await expectLater(back(21, invoice: sale), fails(RecordError.invalid, 'returned'));
    await expectLater(office.undo(owner, sale, 'x'), fails(RecordError.inUse, 'returned'));
    await expectLater(
        office.replace(owner, sale,
            warehouseId: warehouse, customerId: shop, paid: 0, lines: [OfficeLineInput(productUnitId: teaPiece, quantity: 1, price: 1)]),
        fails(RecordError.inUse, 'returned'));
    expect((await office.returnable(await office.open(PaperKind.sale, sale))).single.quantity, 20);

    final paper = await office.open(PaperKind.saleReturn, first);
    expect((paper.total, paper.paid, paper.before, paper.against, paper.tax, paper.office),
        (14000, 4000, 42000, sale, 0, true));
    expect((paper.lines.single.unit, paper.lines.single.quantity, paper.lines.single.price), ('قطعة', 10, 1400));

    // Damaged goods come in, and are not for sale.
    final second = await back(5, condition: Bucket.damaged);
    expect((await held(tea), await held(tea, Bucket.damaged)), (220, 5));
    final account = await finance.customerStatement(shop);
    expect(account.balance, await owes());
    expect(account.lines.map((l) => (l.entry, l.debit, l.credit)), [
      (StatementEntry.invoice, 42000, 0),
      (StatementEntry.returned, 4000, 14000),
      (StatementEntry.returned, 0, 7000),
    ]);
    expect(account.lines[1].items.single,
        (product: 'شاي', unit: 'قطعة', quantity: 10, price: 1400, discount: 0, total: 14000));
    final moves = await inventory.productMovement(tea);
    expect(moves.lines.map((l) => (l.entry, l.change, l.value)), [
      (ProductEntry.purchase, 120, 120000),
      (ProductEntry.sale, -30, 42000),
      (ProductEntry.purchase, 120, 240000),
      (ProductEntry.returned, 10, 14000),
      (ProductEntry.returned, 5, 7000),
    ]);
    expect(moves.balance, 225);
    final profit = (await reports.run(owner, ReportKind.profit)).rows.single;
    // 42000 less 21000, at 30 less 10 at 1000 each, and 5 at the average since.
    expect((profit[1], profit[2]), (15, 21000));
    expect((await reports.run(owner, ReportKind.returns)).rows, hasLength(2));

    await office.undoReturn(owner, second, 'غلط');
    expect((await held(tea, Bucket.damaged), await owes()), (0, 32000));
    await expectLater(office.undoReturn(owner, second, 'غلط'), fails(RecordError.inUse));
    final fixed = await office.replaceReturn(owner, first,
        warehouseId: warehouse,
        customerId: shop,
        invoiceId: sale,
        paid: null,
        lines: [line(teaPiece, 30, 1400)]);
    expect((await held(tea), await owes(), await cash()), (240, 42000, money - 42000));
    expect((await office.open(PaperKind.saleReturn, fixed)).at, (await office.open(PaperKind.saleReturn, first)).at);
    expect((await finance.customerStatement(shop)).lines, hasLength(2));
    await office.undoReturn(owner, fixed, 'x');
    // One paid back in full leaves nothing on the account, and nothing on the statement.
    expect((await finance.customerStatement(shop)).lines, hasLength(1));
    await office.undo(owner, sale, 'x');
    expect((await owes(), await held(tea), await cash()), (0, 240, money));
  });

  test('a return is corrected after its goods were sold again, and never pays what is not there', () async {
    await buyTea(cartons: 1);
    final sale = await sellTea(12, 1500);
    Future<String> back(int quantity, {int? paid = 0, String method = 'cash', String? reference}) => office.takeReturn(owner,
        warehouseId: warehouse,
        customerId: shop,
        paid: paid,
        method: method,
        reference: reference,
        lines: [line(teaPiece, quantity, 1500)]);
    final wrong = await back(5);
    await sellTea(5, 1500);
    await expectLater(office.undoReturn(owner, wrong, 'x'), fails(RecordError.insufficientStock));
    expect((await office.open(PaperKind.saleReturn, wrong)).status, 'posted', reason: 'all of it or nothing');
    await office.replaceReturn(owner, wrong,
        warehouseId: warehouse, customerId: shop, lines: [line(teaPiece, 6, 1500)]);
    expect(await held(tea), 1);
    await expectLater(back(1, paid: null, method: 'instapay'), fails(RecordError.required, 'reference'));
    await expectLater(back(1, paid: null, method: 'instapay', reference: '77'), fails(RecordError.invalid, 'balance'));
    await expectLater(back(1, paid: 1501), fails(RecordError.invalid, 'paid'));
    await expectLater(back(0), fails(RecordError.invalid, 'quantity'));
    expect((await office.papers(PaperKind.saleReturn)).length, 2);
    // Another customer has nothing on that invoice.
    final other = await CustomerBook(db, AuditTrail(db)).save(owner, const CustomerInput(name: 'تاني'));
    await expectLater(
        office.takeReturn(owner,
            warehouseId: warehouse, customerId: other, invoiceId: sale, lines: [line(teaPiece, 1, 1500)]),
        fails(RecordError.invalid, 'against'));
  });

  test('goods go back to a supplier, out of what they came in', () async {
    final receipt = await buyTea(discount: 0);
    now = now.add(const Duration(minutes: 1));
    await office.takeReturn(owner,
        warehouseId: warehouse, customerId: shop, lines: [line(teaPiece, 3, 1500, condition: Bucket.damaged)]);
    Future<String> send(int cartons, {String? of, int? paid = 0}) => office.sendBack(owner,
        warehouseId: warehouse,
        supplierId: supplier,
        receipt: of,
        paid: paid,
        note: 'تالف',
        lines: [line(teaCarton, cartons, 12000)]);
    await expectLater(send(11, of: receipt), fails(RecordError.invalid, 'returned'));
    await expectLater(send(11), fails(RecordError.insufficientStock));
    final money = await cash();
    final first = await send(2, of: receipt, paid: 4000);
    expect((await held(tea), await owed(), await cash()), (96, 120000 - 24000 + 4000, money + 4000));
    await expectLater(inventory.cancelReceipt(owner, receipt, 'x'), fails(RecordError.inUse, 'returned'));
    await expectLater(send(9, of: receipt), fails(RecordError.invalid, 'returned'));
    expect((await office.returnable(await office.open(PaperKind.purchase, receipt))).single.quantity, 8);
    final paper = await office.open(PaperKind.purchaseReturn, first);
    expect((paper.total, paper.paid, paper.against, paper.before, paper.note), (24000, 4000, receipt, -120000, 'تالف'));

    // What customers brought back damaged goes to whoever made it.
    now = now.add(const Duration(minutes: 1));
    await office.sendBack(owner,
        warehouseId: warehouse, supplierId: supplier, lines: [line(teaPiece, 3, 500, condition: Bucket.damaged)]);
    expect(await held(tea, Bucket.damaged), 0);

    final account = await finance.supplierStatement(supplier);
    expect(-account.balance, await owed());
    expect(account.lines.map((l) => (l.entry, l.debit, l.credit)), [
      (StatementEntry.receipt, 0, 120000),
      (StatementEntry.sentBack, 24000, 0),
      (StatementEntry.supplierRefund, 0, 4000),
      (StatementEntry.sentBack, 1500, 0),
    ]);
    final bought = await reports.run(owner, ReportKind.purchases);
    expect(bought.totals!.last, 120000 - 24000 - 1500);
    expect((await reports.run(owner, ReportKind.movements)).rows.where((r) => r[1] == 'supplier_return'), hasLength(2));
    final moves = await inventory.productMovement(tea);
    expect(moves.lines.map((l) => (l.entry, l.change, l.value)), [
      (ProductEntry.purchase, 120, 120000),
      (ProductEntry.returned, 3, 4500),
      (ProductEntry.sentBack, -24, 24000),
      (ProductEntry.sentBack, -3, 1500),
    ]);

    final fixed = await office.replaceSentBack(owner, first,
        warehouseId: warehouse, supplierId: supplier, receipt: receipt, lines: [line(teaCarton, 10, 12000)]);
    expect((await office.open(PaperKind.purchaseReturn, fixed)).paid, 4000);
    expect(await held(tea), 0);
    await office.undoSentBack(owner, fixed, 'x');
    await expectLater(office.undoSentBack(owner, fixed, 'x'), fails(RecordError.inUse));
    expect((await held(tea), await owed()), (120, 120000 + 4000 - 1500));
    await inventory.cancelReceipt(owner, receipt, 'x');
    expect(await held(tea), 0);
  });

  test('what expires goes back out of the batch it was in', () async {
    Future<String> buy(String batch, String expiry) => office.purchase(owner,
        warehouseId: warehouse, supplierId: supplier, lines: [line(milkPiece, 10, 500, batch: batch, expiry: expiry)]);
    await buy('A', '2026-08-01');
    final second = await buy('B', '2026-09-01');
    expect((await office.open(PaperKind.purchase, second)).lines.single.batchNo, 'B');
    final sale = await office.sell(owner,
        warehouseId: warehouse,
        customerId: shop,
        paid: 0,
        lines: [OfficeLineInput(productUnitId: milkPiece, quantity: 15, price: 700, discount: 100)]);
    final id = await office.takeReturn(owner,
        warehouseId: warehouse, customerId: shop, invoiceId: sale, lines: [line(milkPiece, 12, 700, discount: 100)]);
    final paper = await office.open(PaperKind.saleReturn, id);
    expect((paper.lines.single.quantity, paper.lines.single.discount, paper.total), (12, 100, 8300));
    Future<Map<String, int>> batches() async => {
          for (final b in await inventory.available(warehouse, milk))
            (await (db.select(db.batches)..where((x) => x.id.equals(b.batchId))).getSingle()).batchNo: b.available
        };
    expect(await batches(), {'A': 10, 'B': 7});
    await office.sendBack(owner,
        warehouseId: warehouse, supplierId: supplier, receipt: second, lines: [line(milkPiece, 7, 500)]);
    expect(await batches(), {'A': 10});
    await expectLater(
        office.sendBack(owner,
            warehouseId: warehouse, supplierId: supplier, receipt: second, lines: [line(milkPiece, 1, 500)]),
        fails(RecordError.insufficientStock));
  });

  test('an old unit is given in one there is today, and only whoever may enters returns', () async {
    final product = (await catalog.forInvoices()).firstWhere((p) => p.product.id == tea);
    final number = await buyTea(cartons: 1);
    final l = (await office.open(PaperKind.purchase, number)).lines.single;
    expect(lineToday(product, l).productUnitId, teaCarton);
    final plain = (product: product.product, units: [product.units.first]);
    expect(lineToday(plain, l), (productUnitId: teaPiece, quantity: 12, price: 1000, discount: 0));
    final reader = Actor(
        userId: owner.userId,
        displayName: 'x',
        role: Role.seller,
        chosen: const {Permission.salesView, Permission.purchasesView});
    await expectLater(
        office.takeReturn(reader, warehouseId: warehouse, customerId: shop, lines: [line(teaPiece, 1, 1)]),
        throwsA(isA<AccessDenied>()));
    await expectLater(
        office.sendBack(reader, warehouseId: warehouse, supplierId: supplier, lines: [line(teaPiece, 1, 1)]),
        throwsA(isA<AccessDenied>()));
  });
}
