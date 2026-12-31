import 'dart:io';

import 'package:drift/native.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:test/test.dart';

/// Correcting and removing what was entered, and a shop that both buys and sells.
void main() {
  useBundledSqlite();

  // The application keeps its database on another isolate, where errors arrive
  // wrapped; both ways must refuse and undo alike.
  for (final background in [false, true]) {
    group(background ? 'in the background' : 'in memory', () {
      late DesktopDatabase db;
      late Directory folder;
      late Accounts accounts;
      late Catalog catalog;
      late Inventory inventory;
      late CustomerBook customers;
      late Distribution distribution;
      late Finance finance;
      late OfficeInvoices office;
      late Reports reports;
      late Actor owner;
      late String piece, tea, teaUnit, warehouse, supplier, shop;
      var now = DateTime(2026, 6, 15, 12);

      setUp(() async {
        now = DateTime(2026, 6, 15, 12);
        folder = Directory.systemTemp.createTempSync('khazanti_manage');
        db = DesktopDatabase(background
            ? NativeDatabase.createInBackground(File('${folder.path}/x.db'), isolateSetup: useBundledSqlite)
            : NativeDatabase.memory());
        final audit = AuditTrail(db);
        DateTime clock() => now;
        accounts = Accounts(db, audit, hasher: const PasswordHasher(memoryKiB: 1024, iterations: 1));
        catalog = Catalog(db, audit, clock: clock);
        inventory = Inventory(db, audit, catalog, clock: clock);
        customers = CustomerBook(db, audit, clock: clock);
        distribution = Distribution(db, audit, inventory, clock: clock);
        finance = Finance(db, audit, clock: clock);
        office = OfficeInvoices(db, audit, distribution: distribution, finance: finance, clock: clock);
        reports = Reports(db, clock: clock);
        owner = await accounts.createOwner(username: 'boss', displayName: 'Boss', password: 'correct horse');
        piece = await catalog.saveUnit(owner, nameAr: 'قطعة', nameEn: 'Piece', symbol: 'pc');
        tea = await catalog.saveProduct(
            owner,
            ProductInput(
                sku: 'TEA', nameAr: 'شاي', units: [UnitInput(unitId: piece, factor: 1, salePrice: 1000)]));
        teaUnit = (await catalog.unitsOf(tea)).single.unit.id;
        warehouse = await inventory.saveWarehouse(owner, code: 'main', name: 'الرئيسي');
        supplier = await inventory.saveSupplier(owner, name: 'المورد', phone: '010');
        shop = await customers.save(owner, const CustomerInput(name: 'محل', address: 'شارع'));
      });
      tearDown(() async {
        expect(await inventory.mismatchedBalances(), 0);
        await db.close();
        // The background isolate may still hold the file for a moment on Windows.
        for (var tries = 0; folder.existsSync(); tries++) {
          try {
            folder.deleteSync(recursive: true);
          } on FileSystemException {
            if (tries == 50) rethrow;
            await Future<void>.delayed(const Duration(milliseconds: 100));
          }
        }
      });

      Matcher fails(RecordError error) => throwsA(isA<RecordException>().having((e) => e.error, 'error', error));
      ReceiptLine line(int quantity, int piasters) =>
          ReceiptLine(productId: tea, quantity: quantity, unitCost: piasters * 10000);
      Future<String> receive([int quantity = 100, int cost = 500, String? from]) => inventory
          .receive(owner, warehouseId: warehouse, supplierId: from ?? supplier, lines: [line(quantity, cost)]);
      Future<int> held() async =>
          (await inventory.stock(warehouse)).fold<int>(0, (sum, r) => sum + r.quantity);
      Future<int> total(ReportKind kind) async => (await reports.run(owner, kind)).totals?.last ?? 0;

      test('purchases follow receipts: taken back, corrected, and by day', () async {
        final first = await receive();
        expect((await reports.run(owner, ReportKind.purchases)).rows.single,
            [first, now.millisecondsSinceEpoch, 'المورد', 'الرئيسي', 'شاي', 100, 50000]);
        expect((await reports.run(owner, ReportKind.purchases, from: DateTime(2026, 5), to: DateTime(2026, 5, 31))).rows,
            isEmpty);
        // Corrected two days later, it still counts on its own day.
        final day = now;
        now = now.add(const Duration(days: 2));
        final second = await inventory.replaceReceipt(owner, first,
            warehouseId: warehouse, supplierId: supplier, lines: [line(80, 600)]);
        final corrected = await reports.run(owner, ReportKind.purchases);
        expect(corrected.rows.single.take(2), [second, day.millisecondsSinceEpoch]);
        expect(corrected.totals!.last, 48000);
        expect(await held(), 80);
        expect(
            Reports.dailyTotals(corrected, from: DateTime(2026, 6, 14), to: DateTime(2026, 6, 16))
                .map((d) => d.total),
            [0, 48000, 0]);
        await inventory.cancelReceipt(owner, second, 'x');
        expect((await reports.run(owner, ReportKind.purchases)).rows, isEmpty);
        expect(await held(), 0);
        await expectLater(
            inventory.replaceReceipt(owner, second, warehouseId: warehouse, supplierId: supplier, lines: [line(1, 1)]),
            fails(RecordError.inUse));
        expect(await held(), 0);
      });

      test('a receipt partly sold can be corrected down to what was sold', () async {
        final number = await receive(10);
        await office.sell(owner,
            warehouseId: warehouse, customerId: shop, paid: 0, lines: [OfficeLineInput(productUnitId: teaUnit, quantity: 6)]);
        await expectLater(
            inventory.replaceReceipt(owner, number, warehouseId: warehouse, supplierId: supplier, lines: [line(5, 500)]),
            fails(RecordError.insufficientStock));
        expect(await held(), 4);
        await inventory
            .replaceReceipt(owner, number, warehouseId: warehouse, supplierId: supplier, lines: [line(6, 500)]);
        expect(await held(), 0);
      });

      test('one shop buys and sells under one name', () async {
        expect((await inventory.sellers()).map((p) => p.name), ['المورد', 'محل']);
        expect((await customers.buyers()).map((p) => p.name), ['المورد', 'محل']);

        // The customer delivers goods, and the supplier buys some of them.
        await receive(100, 500, shop);
        await office.sell(owner,
            warehouseId: warehouse, customerId: supplier, paid: 0, lines: [OfficeLineInput(productUnitId: teaUnit, quantity: 2)]);
        expect(await finance.customerBalance(supplier), 2000);
        expect(await finance.customerBalance(shop), -50000);
        expect((await customers.list()).map((c) => (c.customer.name, c.balance)), [('المورد', 2000), ('محل', -50000)]);

        await customers.save(owner, const CustomerInput(name: 'محل الهدى', phone: '011'), id: shop);
        expect((await inventory.suppliers()).singleWhere((x) => x.id == shop).name, 'محل الهدى');
        await inventory.saveSupplier(owner, name: 'مورد الشاي', phone: '012', id: supplier);
        expect((await customers.list(search: 'مورد الشاي')).single.customer.phone, '012');

        // Both sides leave the lists together and come back together.
        expect(await customers.remove(owner, shop), Removal.archived);
        expect((await inventory.sellers()).map((p) => p.name), ['مورد الشاي']);
        expect((await inventory.suppliers()).map((x) => x.name), ['مورد الشاي']);
        await customers.setStatus(owner, shop, 'active');
        expect(await inventory.suppliers(), hasLength(2));
      });

      test('a customer and a supplier entered twice become one', () async {
        await receive();
        await inventory.joinSupplier(owner, customerId: shop, supplierId: supplier);
        expect((await inventory.suppliers()).single.id, shop);
        expect((await reports.run(owner, ReportKind.purchases)).rows.single[2], 'محل');
        // A second one cannot be joined to them as well.
        final other = await inventory.saveSupplier(owner, name: 'آخر');
        await receive(5, 500, other);
        await expectLater(
            inventory.joinSupplier(owner, customerId: shop, supplierId: other), fails(RecordError.inUse));
        expect(await inventory.suppliers(), hasLength(2));
      });

      test('the same person written twice is found, and joined with all of it', () async {
        await customers.save(owner, const CustomerInput(name: 'شركة الأهرام', phone: '010 1234 5678'));
        final mill = await inventory.saveSupplier(owner, name: 'شركه الاهرام');
        await inventory.saveSupplier(owner, name: 'اسم تاني', phone: '01012345678');
        final number = await receive(10, 500, mill);
        final found = await customers.duplicates();
        // One can go into the other only where nothing was sold to it.
        expect(found.map((t) => (t.kept.name, t.gone.name)), [('شركة الأهرام', 'شركه الاهرام')]);
        final kept = found.single.kept.id;
        await customers.changeAccountOpening(owner, kept, 300);
        await inventory.setSupplierOpening(owner, mill, 1000);
        await inventory.joinSupplier(owner, customerId: kept, supplierId: mill);
        expect(await customers.accountOpening(kept), 300 - 1000);
        expect(await finance.customerBalance(kept), 300 - 1000 - 5000);
        expect((await finance.customerStatement(kept)).lines.map((l) => (l.entry, l.number, l.balance)),
            [(StatementEntry.opening, '', -700), (StatementEntry.receipt, number, -5700)]);
        expect((await customers.list(search: 'الاهرام', includeArchived: true)), isEmpty);
        // One with nothing of their own goes into whoever goods came from.
        final bare = await customers.save(owner, const CustomerInput(name: 'الأهرام شركة', phone2: '0155'));
        await inventory.joinSupplier(owner, customerId: kept, supplierId: bare);
        expect(await finance.customerBalance(kept), 300 - 1000 - 5000);
        expect((await customers.list(search: 'شركة الأهرام')).single.customer.phone2, '0155');
        // Who was sold to stays as they are: neither can become the other.
        await office.sell(owner,
            warehouseId: warehouse, customerId: shop, paid: 0, lines: [OfficeLineInput(productUnitId: teaUnit, quantity: 1)]);
        await office.sell(owner,
            warehouseId: warehouse, customerId: kept, paid: 0, lines: [OfficeLineInput(productUnitId: teaUnit, quantity: 1)]);
        expect(await customers.twins(kept, shop), isNull);
        await expectLater(
            inventory.joinSupplier(owner, customerId: kept, supplierId: shop), fails(RecordError.inUse));
      });

      test('notes move the account, and no money', () async {
        final other = await finance.saveCategory(owner, 'رصيد');
        await finance.voucher(owner, VoucherKind.generalIn, forId: other, amount: 5000);
        // Owes 1000: a note from them of 100 makes it 1100, and one to them 900.
        await customers.changeAccountOpening(owner, shop, 1000);
        final from = await finance.voucher(owner, VoucherKind.noteFrom, forId: shop, amount: 100, description: 'فرق سعر');
        expect(await finance.customerBalance(shop), 1100);
        final id = (await finance.vouchers()).firstWhere((v) => v.number == from).id;
        await finance.reverseVoucher(owner, id, 'غلط');
        expect(await finance.customerBalance(shop), 1000);
        await finance.voucher(owner, VoucherKind.noteTo, forId: shop, amount: 100);
        expect(await finance.customerBalance(shop), 900);
        // Is owed 1000: the same notes make it 900 and 1100.
        await receive(2, 500, supplier);
        now = now.add(const Duration(minutes: 1));
        expect(await finance.customerBalance(supplier), -1000);
        await finance.voucher(owner, VoucherKind.noteFrom, forId: supplier, amount: 100);
        expect(await finance.customerBalance(supplier), -900);
        await finance.voucher(owner, VoucherKind.noteTo, forId: supplier, amount: 200);
        expect(await finance.customerBalance(supplier), -1100);
        // Corrected, it is the new figure alone.
        final note = (await finance.vouchers()).firstWhere((v) => v.kind == 'note_to' && v.customerId == supplier);
        await finance.replaceVoucher(owner, note.id, forId: supplier, amount: 50);
        expect(await finance.customerBalance(supplier), -950);
        expect((await finance.vouchers()).where((v) => v.kind.startsWith('note')).map((v) => v.method).toSet(), {'none'});
        expect(await finance.balance(Finance.mainBoxId), 5000);
        expect(await finance.balance(Finance.bankBoxId), 0);
        expect(await finance.paidToCustomers(from: DateTime(2026, 1), to: DateTime(2026, 12, 31)), 0);
        final account = await finance.customerStatement(supplier);
        expect(account.lines.map((l) => (l.entry, l.debit, l.credit)), [
          (StatementEntry.receipt, 0, 1000),
          (StatementEntry.noteFrom, 100, 0),
          (StatementEntry.noteTo, 0, 50),
        ]);
        // Who may not see purchases has their sum, and the same balance.
        final hidden = await finance.customerStatement(supplier, purchases: false);
        expect((hidden.lines.first.entry, hidden.lines.first.credit, hidden.balance),
            (StatementEntry.boughtSide, 1000, account.balance));
      });

      test('what was never used is deleted, what was is archived and can come back', () async {
        final empty = await inventory.saveWarehouse(owner, code: 'b2', name: 'فاضي');
        await inventory.available(empty, tea);
        expect(await inventory.removeWarehouse(owner, empty), Removal.deleted);
        final spare = await inventory.saveSupplier(owner, name: 'x');
        expect(await inventory.removeSupplier(owner, spare), Removal.deleted);
        final nobody = await customers.save(owner, const CustomerInput(name: 'y', address: 'z'));
        final route = await distribution.saveRoute(owner, name: 'خط', customerIds: [shop, nobody]);
        expect(await customers.remove(owner, nobody), Removal.deleted);
        expect((await distribution.routeCustomers(route)).single.id, shop);
        final sugar = await catalog.saveProduct(owner,
            ProductInput(sku: 'S', nameAr: 'سكر', units: [UnitInput(unitId: piece, factor: 1, salePrice: 5)]));
        expect(await catalog.removeProduct(owner, sugar), Removal.deleted);
        expect(await catalog.products(includeArchived: true), hasLength(1));

        await receive(10);
        await expectLater(inventory.removeWarehouse(owner, warehouse), fails(RecordError.inUse));
        final sale = await office.sell(owner,
            warehouseId: warehouse, customerId: shop, paid: null, lines: [OfficeLineInput(productUnitId: teaUnit, quantity: 10)]);
        expect(sale, isNotEmpty);
        expect(await inventory.removeWarehouse(owner, warehouse), Removal.archived);
        expect(await inventory.warehouses(), isEmpty);
        await inventory.restoreWarehouse(owner, warehouse);
        expect(await inventory.warehouses(), hasLength(1));
        expect(await inventory.removeSupplier(owner, supplier), Removal.archived);
        await inventory.restoreSupplier(owner, supplier);
        expect(await inventory.suppliers(), hasLength(1));
        expect(await customers.remove(owner, shop), Removal.archived);
        // Refused halfway, so the address deleted on the way is still there.
        expect((await customers.list(search: 'محل', includeArchived: true)).single.address, 'شارع');
        expect(await catalog.removeProduct(owner, tea), Removal.archived);
        expect((await catalog.unitsOf(tea)).single.salePrice, 1000);

        final bare = await distribution.saveRoute(owner, name: 'خط 2', customerIds: [shop]);
        expect(await distribution.removeRoute(owner, bare), Removal.deleted);
        final rep = await accounts.createRepresentative(owner,
            username: 'rep', displayName: 'محمود', password: 'long enough', code: 'R1');
        await distribution.createTrip(owner,
            representativeId: rep, warehouseId: warehouse, date: '2026-06-20', routeId: route);
        expect(await distribution.removeRoute(owner, route), Removal.archived);
        expect(await distribution.routes(), isEmpty);
        await distribution.restoreRoute(owner, route);
        expect(await distribution.routes(), hasLength(1));
      });

      test('units stay while used; products outlive their category and brand', () async {
        await expectLater(catalog.removeUnit(owner, piece), fails(RecordError.inUse));
        final box = await catalog.saveUnit(owner, nameAr: 'علبة', nameEn: 'Box', symbol: 'bx');
        await catalog.removeUnit(owner, box);
        expect(await catalog.units(), hasLength(1));
        final category = await catalog.saveCategory(owner, 'مشروبات'), brand = await catalog.saveBrand(owner, 'ب');
        await catalog.saveProduct(
            owner,
            ProductInput(
                sku: 'TEA', nameAr: 'شاي', categoryId: category, brandId: brand, units: [UnitInput(unitId: piece, factor: 1)]),
            id: tea);
        await catalog.removeCategory(owner, category);
        await catalog.removeBrand(owner, brand);
        expect(await catalog.categories(), isEmpty);
        final left = (await catalog.products()).single;
        expect((left.categoryId, left.brandId), (null, null));
      });

      test('an office sale is corrected with its goods, money and day', () async {
        await receive(10);
        final id = await office.sell(owner,
            warehouseId: warehouse, customerId: shop, paid: 3000, lines: [OfficeLineInput(productUnitId: teaUnit, quantity: 9, discount: 500)]);
        final entered = (await office.soldLines(id)).single;
        expect((entered.line.quantity, entered.line.price, entered.line.discount), (9, 1000, 500));
        final day = now.millisecondsSinceEpoch;
        now = now.add(const Duration(days: 1));
        // Its own goods are free again: ten of ten.
        final fresh = await office.replace(owner, id,
            warehouseId: warehouse, customerId: shop, paid: 4000, lines: [OfficeLineInput(productUnitId: teaUnit, quantity: 10)]);
        final sales = (await reports.run(owner, ReportKind.sales)).rows.single;
        expect((sales[1], sales[8]), (day, 10000));
        expect((await office.paper(fresh)).invoice.status, 'posted');
        expect(await held(), 0);
        expect(await finance.customerBalance(shop), 6000);
        expect(await finance.balance(Finance.mainBoxId), 4000);
        // The money was spent, so it cannot be taken out again; nothing changes.
        final rent = await finance.saveCategory(owner, 'إيجار');
        await finance.pay(owner, categoryId: rent, amount: 3500);
        await expectLater(
            office.replace(owner, fresh,
                warehouseId: warehouse, customerId: shop, paid: 0, lines: [OfficeLineInput(productUnitId: teaUnit, quantity: 1)]),
            fails(RecordError.invalid));
        expect(await held(), 0);
        expect(await finance.balance(Finance.mainBoxId), 500);
        // Leaving the paid part as it was needs nothing from the box.
        await office.replace(owner, fresh,
            warehouseId: warehouse, customerId: shop, paid: 4000, lines: [OfficeLineInput(productUnitId: teaUnit, quantity: 8)]);
        expect(await finance.balance(Finance.mainBoxId), 500);
        expect(await finance.customerBalance(shop), 4000);
        expect(await total(ReportKind.sales), 8000);
      });

      test('vouchers, expense categories and the opening balance are corrected', () async {
        await finance.receive(owner, customerId: shop, amount: 5000);
        final voucher = (await finance.collections()).single;
        await finance.replaceCollection(owner, voucher.id, customerId: shop, amount: 7000);
        expect(await finance.balance(Finance.mainBoxId), 7000);
        expect(await finance.customerBalance(shop), -7000);
        expect(await total(ReportKind.collections), 7000);

        final rent = await finance.saveCategory(owner, 'إيجار'), unused = await finance.saveCategory(owner, 'x');
        await finance.pay(owner, categoryId: rent, amount: 7000);
        await finance.replaceExpense(owner, (await finance.expenses()).single.id, categoryId: rent, amount: 6000);
        expect(await finance.balance(Finance.mainBoxId), 1000);
        expect(await total(ReportKind.expenses), 6000);
        expect(await finance.removeCategory(owner, unused), Removal.deleted);
        expect(await finance.removeCategory(owner, rent), Removal.archived);
        expect(await finance.categories(), isEmpty);
        await finance.restoreCategory(owner, rent);
        expect(await finance.categories(), hasLength(1));

        expect(await customers.openingBalance(shop), isNull);
        await customers.changeOpeningBalance(owner, shop, 1000);
        await customers.changeOpeningBalance(owner, shop, 1500);
        await customers.changeOpeningBalance(owner, shop, 0);
        expect(await customers.openingBalance(shop), 0);
        await customers.changeOpeningBalance(owner, shop, 700);
        expect(await customers.openingBalance(shop), 700);
        expect(await finance.customerBalance(shop), -7000 + 700);
      });

      test('a supplier is owed for goods, paid, and gives money back', () async {
        Future<int> owed(String id) async => -(await finance.customerBalance(id));
        final first = await receive(100, 500);
        expect(await owed(supplier), 50000);
        await inventory.setSupplierOpening(owner, supplier, 2000);
        // Nothing leaves an empty box.
        await expectLater(finance.voucher(owner, VoucherKind.supplierOut, forId: supplier, amount: 100),
            fails(RecordError.invalid));
        final other = await finance.saveCategory(owner, 'إيراد نثري');
        await finance.voucher(owner, VoucherKind.generalIn, forId: other, amount: 90000, description: 'بيع كرتون');
        expect(await finance.balance(Finance.mainBoxId), 90000);
        now = now.add(const Duration(days: 1));
        await finance.voucher(owner, VoucherKind.supplierOut, forId: supplier, amount: 30000);
        await finance.voucher(owner, VoucherKind.supplierIn, forId: supplier, amount: 1000);
        expect(await owed(supplier), 52000 - 30000 + 1000);
        expect(await finance.balance(Finance.mainBoxId), 61000);
        expect(await finance.paidToCustomers(from: now, to: now), 29000);
        expect(await finance.paidToCustomers(from: DateTime(2026, 5), to: DateTime(2026, 5, 31)), 0);

        // Corrected on a later day, it stays on its own; a cancelled receipt is owed no more.
        final paid = (await finance.vouchers()).firstWhere((v) => v.kind == 'supplier_out');
        now = now.add(const Duration(days: 3));
        await finance.replaceVoucher(owner, paid.id, forId: supplier, amount: 25000);
        expect(await finance.balance(Finance.mainBoxId), 66000);
        final account = await finance.customerStatement(supplier);
        expect(account.lines.map((l) => (l.entry, l.debit, l.credit, l.balance)), [
          (StatementEntry.opening, 0, 2000, -2000),
          (StatementEntry.receipt, 0, 50000, -52000),
          (StatementEntry.supplierPaid, 25000, 0, -27000),
          (StatementEntry.supplierRefund, 0, 1000, -28000),
        ]);
        expect(account.lines[1].items.single,
            (product: 'شاي', unit: 'قطعة', quantity: 100, price: 500, discount: 0, total: 50000));
        expect(account.lines[2].at, paid.paidAt);
        expect(-account.balance, await owed(supplier));
        final later = await finance.customerStatement(supplier, from: DateTime(2026, 6, 16));
        expect((later.before, later.lines.length, later.balance), (-52000, 2, -28000));
        await inventory.cancelReceipt(owner, first, 'x');
        expect(await owed(supplier), -22000);
        expect(await inventory.removeSupplier(owner, supplier), Removal.archived);

        // Joined to a customer, the account goes along; paying a customer who sells makes them a supplier.
        await inventory.restoreSupplier(owner, supplier);
        await inventory.joinSupplier(owner, customerId: shop, supplierId: supplier);
        expect(await owed(shop), -22000);
        final seller = await customers.save(owner, const CustomerInput(name: 'بياع'));
        await finance.voucher(owner, VoucherKind.supplierOut, forId: seller, amount: 500);
        expect(await owed(seller), -500);
      });

      test('a customer statement: every item, or values only, once for each paper', () async {
        await receive(100);
        await customers.setOpeningBalance(owner, shop, 1000);
        await customers.changeOpeningBalance(owner, shop, 1500);
        now = now.add(const Duration(days: 1));
        final sale = await office.sell(owner, warehouseId: warehouse, customerId: shop, paid: 3000, lines: [
          OfficeLineInput(productUnitId: teaUnit, quantity: 9, discount: 500),
          OfficeLineInput(productUnitId: teaUnit, quantity: 2),
        ]);
        final day = now.millisecondsSinceEpoch;
        now = now.add(const Duration(days: 5));
        await office.replace(owner, sale, warehouseId: warehouse, customerId: shop, paid: 3000, lines: [
          OfficeLineInput(productUnitId: teaUnit, quantity: 9, discount: 500),
          OfficeLineInput(productUnitId: teaUnit, quantity: 3),
        ]);
        await finance.receive(owner, customerId: shop, amount: 9000);
        await finance.voucher(owner, VoucherKind.customerOut, forId: shop, amount: 400);
        // Entered and taken back, all three leave no trace on the paper.
        await finance.receive(owner, customerId: shop, amount: 70);
        await finance.reverseCollection(owner, (await finance.collections()).firstWhere((c) => c.amount == 70).id, 'x');
        await finance.voucher(owner, VoucherKind.customerOut, forId: shop, amount: 60);
        await finance.reverseVoucher(owner, (await finance.vouchers()).firstWhere((v) => v.amount == 60).id, 'x');

        final account = await finance.customerStatement(shop);
        expect(account.lines.take(2).map((l) => l.entry), [StatementEntry.opening, StatementEntry.invoice]);
        expect(account.lines.skip(2).map((l) => l.entry),
            unorderedEquals([StatementEntry.collection, StatementEntry.paidOut]));
        expect(account.lines.first.debit, 1500);
        final invoice = account.lines[1];
        expect((invoice.at, invoice.debit, invoice.credit, invoice.balance), (day, 11500, 3000, 10000));
        expect(invoice.items.map((i) => (i.product, i.quantity, i.price, i.discount, i.total)),
            [('شاي', 9, 1000, 500, 8500), ('شاي', 3, 1000, 0, 3000)]);
        expect(account.lines, hasLength(4));
        expect(account.balance, 1500 + 11500 - 3000 - 9000 + 400);
        expect(account.balance, await finance.customerBalance(shop));
        expect(account.debit - account.credit, account.balance);
        final last = await finance.customerStatement(shop, from: DateTime(2026, 6, 20), to: DateTime(2026, 6, 30));
        expect((last.before, last.lines.length, last.balance), (10000, 2, account.balance));
      });

      test('a unit is changed after goods have moved, and old papers still open', () async {
        final box = await catalog.saveUnit(owner, nameAr: 'علبة', nameEn: 'Box', symbol: 'bx');
        final carton = await catalog.saveUnit(owner, nameAr: 'كرتونة', nameEn: 'Carton', symbol: 'ct');
        Future<void> units(List<UnitInput> units, {bool changeUnits = true}) => catalog.saveProduct(
            owner, ProductInput(sku: 'TEA', nameAr: 'شاي', units: units),
            id: tea, changeUnits: changeUnits);
        await units([
          UnitInput(unitId: piece, factor: 1, salePrice: 1000, barcode: '77'),
          UnitInput(unitId: carton, factor: 12, salePrice: 11000),
        ]);
        await receive(100);
        final cartonUnit = (await catalog.unitsOf(tea)).last.unit.id;
        final sale = await office.sell(owner, warehouseId: warehouse, customerId: shop, paid: 0, lines: [
          OfficeLineInput(productUnitId: cartonUnit, quantity: 2, price: 11005, discount: 10),
          OfficeLineInput(productUnitId: teaUnit, quantity: 3),
        ]);
        final changed = [
          UnitInput(unitId: box, factor: 1, salePrice: 1000, barcode: '77'),
          UnitInput(unitId: carton, factor: 24, salePrice: 20000),
        ];
        await expectLater(units(changed, changeUnits: false), fails(RecordError.inUse));
        await units(changed);
        expect(await held(), 73, reason: 'the count is the same number');
        final now = await catalog.forInvoices();
        expect(now.single.units.map((u) => (u.kind.nameAr, u.unit.factor, u.salePrice, u.unit.barcode)),
            [('علبة', 1, 1000, '77'), ('كرتونة', 24, 20000, null)]);
        expect((await inventory.availableIn(warehouse))[tea], 73);
        // The paper keeps its words; to be corrected it speaks today's units, for the same money.
        expect((await office.paper(sale)).items.map((i) => (i.unit, i.item.unitQty)), [('كرتونة', 2), ('قطعة', 3)]);
        final lines = await office.soldLines(sale);
        expect(lines.map((l) => (l.unit, l.line.quantity)), [('علبة', 24), ('علبة', 3)]);
        expect(lines.first.line.price! * 24 - lines.first.line.discount, 22000);
        final fresh = await office.replace(owner, sale,
            warehouseId: warehouse, customerId: shop, paid: 0, lines: [for (final l in lines) l.line]);
        expect((await office.paper(fresh)).invoice.total, 25000);
        expect(await held(), 73);
      });

      test('a purchase paid at once, below cost, and who took the product', () async {
        final till = await finance.saveCategory(owner, 'رصيد');
        await finance.voucher(owner, VoucherKind.generalIn, forId: till, amount: 60000);
        Future<String> buy(int? paid) => office.buy(owner,
            warehouseId: warehouse, supplierId: supplier, lines: [line(100, 500)], paid: paid);
        await expectLater(buy(50001), fails(RecordError.invalid));
        final receipt = await buy(null);
        expect((await inventory.receipts()).map((r) => r.number), [receipt], reason: 'the refused one left nothing');
        expect(await finance.balance(Finance.mainBoxId), 10000);
        expect(await finance.customerBalance(supplier), 0);
        await expectLater(buy(null), fails(RecordError.invalid));

        final other = await customers.save(owner, const CustomerInput(name: 'تاني'));
        Future<String> sell(String to, int quantity, int price) => office.sell(owner,
            warehouseId: warehouse,
            customerId: to,
            paid: 0,
            lines: [OfficeLineInput(productUnitId: teaUnit, quantity: quantity, price: price)]);
        now = now.add(const Duration(days: 1));
        // Less than it cost is the seller's own business.
        await sell(shop, 10, 400);
        final wrong = await sell(other, 3, 1000);
        now = now.add(const Duration(days: 1));
        await office.replace(owner, wrong,
            warehouseId: warehouse,
            customerId: other,
            paid: 0,
            lines: [OfficeLineInput(productUnitId: teaUnit, quantity: 5, price: 1000)]);
        await office.undo(owner, await sell(shop, 7, 1000), 'x');
        await sell(shop, 1, 900);
        final all = await inventory.productMovement(tea);
        expect(all.lines.map((l) => (l.entry, l.party, l.change, l.value, l.balance)), [
          (ProductEntry.purchase, 'المورد', 100, 50000, 100),
          (ProductEntry.sale, 'محل', -10, 4000, 90),
          (ProductEntry.sale, 'تاني', -5, 5000, 85),
          (ProductEntry.sale, 'محل', -1, 900, 84),
        ]);
        expect(all.balance, await held());
        expect(takersOf(all).map((t) => (t.party, t.papers, t.quantity, t.value)), [('محل', 2, 11, 4900), ('تاني', 1, 5, 5000)]);
        final worth = (await inventory.valuation()).single;
        expect((worth.quantity, worth.value, worth.average, worth.last, worth.price), (84, 42000, 500, 500, 1000));
        await inventory.receive(owner, warehouseId: warehouse, supplierId: supplier, lines: [line(84, 700)]);
        final mixed = (await inventory.valuation()).single;
        expect((mixed.quantity, mixed.average, mixed.last), (168, 600, 700));
        await inventory.cancelReceipt(owner, (await inventory.receipts()).first.number, 'x');
        expect((await inventory.valuation()).single.last, 500);
        final last = await inventory.productMovement(tea, from: now, to: now);
        expect((last.before, last.lines.length, last.balance), (85, 1, 84));
      });

      test('a trip is changed until loading starts, and people leave cleanly', () async {
        Future<String> hire(String code) => accounts.createRepresentative(owner,
            username: 'rep$code', displayName: code, password: 'long enough', code: code);
        final first = await hire('R1'), second = await hire('R2'), idle = await hire('R3');
        final other = await customers.save(owner, const CustomerInput(name: 'تاني'));
        final a = await distribution.saveRoute(owner, name: 'أ', customerIds: [shop]);
        final b = await distribution.saveRoute(owner, name: 'ب', customerIds: [other]);
        final trip = await distribution.createTrip(owner,
            representativeId: first, warehouseId: warehouse, date: '2026-06-20', routeId: a);
        await office.save(owner, tripId: trip, customerId: shop, addToLoad: false, lines: [OfficeLineInput(productUnitId: teaUnit, quantity: 1)]);
        Future<void> move() => distribution.updateTrip(owner, trip,
            representativeId: second, warehouseId: warehouse, date: '2026-06-21', routeId: b);
        await move();
        final changed = (await distribution.trips(id: trip)).single;
        expect((changed.trip.scheduledDate, changed.representative, changed.route), ('2026-06-21', 'R2', 'ب'));
        expect((await distribution.tripCustomers(trip)).map((c) => c.id), [other, shop]);
        await receive(5);
        await distribution.requestLoad(owner, tripId: trip, productId: tea, quantity: 2);
        await expectLater(move(), fails(RecordError.inUse));

        final users = {for (final r in await accounts.representatives()) r.representative.id: r.user.id};
        await inventory.representativeStock(idle);
        expect(await accounts.remove(owner, users[idle]!), Removal.deleted);
        await expectLater(accounts.remove(owner, users[second]!),
            throwsA(isA<AccountException>().having((e) => e.error, 'error', AccountError.openTrip)));
        await distribution.cancelTrip(owner, trip);
        expect(await accounts.remove(owner, users[second]!), Removal.archived);
        final left = await accounts.representatives();
        expect({for (final r in left) r.representative.code: r.user.isActive}, {'R1': 1, 'R2': 0});
        await expectLater(accounts.remove(owner, owner.userId), throwsA(isA<AccountException>()));
      });
    });
  }
}
