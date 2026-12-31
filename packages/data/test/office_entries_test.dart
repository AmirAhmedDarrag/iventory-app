import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:test/test.dart';

import 'office_world.dart';

void main() {
  useBundledSqlite();
  // A desktop and a phone, each with its own.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late World w;
  Future<void> open([Role? role]) async {
    w = await World.open(role: role);
    addTearDown(w.close);
  }

  Future<String> warehouse() async => (await w.entering.inventory.warehouses()).first.id;
  Future<InvoiceProduct> stocked() async {
    final held = await w.entering.inventory.availableIn(await warehouse());
    return (await w.entering.catalog.forInvoices())
        .firstWhere((p) => (held[p.product.id] ?? 0) >= 20 && p.product.tracksExpiry == 0 && p.units.first.salePrice != null);
  }

  Future<String> customer() async => (await w.entering.customers.list()).first.customer.id;

  test('everything entered on the phone comes out the same on the desktop', () async {
    await open();
    final e = w.entering, me = w.actor, at = await warehouse();
    // Products, with a new category, brand and unit.
    final unit = await e.saveUnit(me, nameAr: 'دستة', nameEn: 'Dozen', symbol: 'dz');
    await e.saveUnit(me, nameAr: 'دستة ١٢', nameEn: 'Dozen', symbol: 'dz', id: unit);
    final spare = await e.saveUnit(me, nameAr: 'زيادة', nameEn: 'Spare', symbol: 'sp');
    await e.removeUnit(me, spare);
    final piece = (await e.catalog.units()).firstWhere((u) => u.symbol == 'pc').id;
    final category = await e.saveCategory(me, 'بقالة'), brand = await e.saveBrand(me, 'ماركة');
    await e.removeCategory(me, await e.saveCategory(me, 'غلط'));
    await e.removeBrand(me, await e.saveBrand(me, 'غلط'));
    ProductInput input(int price) => ProductInput(
        sku: 'D01-001',
        nameAr: 'سكر',
        categoryId: category,
        brandId: brand,
        units: [
          UnitInput(unitId: piece, factor: 1, salePrice: price, barcode: '622100'),
          UnitInput(unitId: unit, factor: 12, salePrice: price * 11),
        ]);
    final sugar = await e.saveProduct(me, input(3000));
    await e.saveProduct(me, input(3100), id: sugar);
    await e.removeProduct(
        me,
        await e.saveProduct(
            me, ProductInput(sku: 'D01-002', nameAr: 'غلط', units: [UnitInput(unitId: piece, factor: 1)])));
    await e.setProductArchived(me, sugar, archived: true);
    await e.setProductArchived(me, sugar, archived: false);
    final units = await e.catalog.unitsOf(sugar), one = units.first.unit.id, dozen = units.last.unit.id;

    // Whom it is bought from and sold to.
    final shop = await e.saveCustomer(me, const CustomerInput(name: 'محل جديد', phone: '0100', address: 'هنا'));
    await e.saveCustomer(me, const CustomerInput(name: 'محل جديد ٢', creditLimit: 100000), id: shop);
    await e.accountOpening(me, shop, 5000);
    await e.setCustomerStatus(me, shop, 'blocked');
    await e.setCustomerStatus(me, shop, 'active');
    await e.removeCustomer(me, await e.saveCustomer(me, const CustomerInput(name: 'غلط')));
    final mill = await e.saveSupplier(me, name: 'المضرب');
    await e.accountOpening(me, mill, -7000);
    // What a phone of an earlier version may still have waiting.
    await w.queue.enter(me, 'customer.opening', {'id': shop, 'amount': 5500});
    await w.queue.enter(me, 'supplier.opening', {'id': mill, 'amount': 7100});
    await w.queue.enter(me, 'customer.of_supplier', {'id': mill});
    await w.queue.enter(me, 'supplier.of_customer', {'id': shop});
    await w.queue.enter(me, 'supplier.remove', {'id': shop});
    await w.queue.enter(me, 'supplier.restore', {'id': shop});
    final twice = await e.saveSupplier(me, name: 'متكرر');
    final same = await e.saveCustomer(me, const CustomerInput(name: 'متكرر'));
    await e.joinSupplier(me, customerId: same, supplierId: twice);

    // Goods in, back, out and back in, each corrected and each undone once.
    PaperLineInput line(String unit, int quantity, int price) =>
        PaperLineInput(productUnitId: unit, quantity: quantity, price: price);
    final bought = await e.purchase(me,
        warehouseId: at, supplierId: mill, lines: [line(dozen, 10, 24000)], paid: 1000, note: 'أول توريد');
    expect(bought, 'RCV-D01-000001');
    final better =
        await e.replacePurchase(me, bought, warehouseId: at, supplierId: mill, lines: [line(dozen, 11, 24000)]);
    await e.undoPurchase(
        me, await e.purchase(me, warehouseId: at, supplierId: mill, lines: [line(one, 1, 2000)]), 'غلط');
    final back =
        await e.sendBack(me, warehouseId: at, supplierId: mill, lines: [line(one, 2, 2000)], receipt: better, paid: 500);
    await e.undoSentBack(
        me,
        await e.replaceSentBack(me, back,
            warehouseId: at, supplierId: mill, lines: [line(one, 3, 2000)], receipt: better),
        'غلط');
    OfficeLineInput sold(String unit, int quantity, [int? price]) =>
        OfficeLineInput(productUnitId: unit, quantity: quantity, price: price);
    final sale = await e.sell(me,
        warehouseId: at, customerId: shop, lines: [sold(one, 5), sold(dozen, 1, 33000)], paid: null, note: 'كاش');
    final corrected =
        await e.replaceSale(me, sale, warehouseId: at, customerId: shop, lines: [sold(one, 6)], paid: 1000);
    await e.undoSale(
        me, await e.sell(me, warehouseId: at, customerId: mill, lines: [sold(one, 1)], paid: 0), 'غلط');
    final came = await e.takeReturn(me,
        warehouseId: at, customerId: shop, lines: [line(one, 2, 3100)], invoiceId: corrected, paid: 100);
    await e.undoReturn(
        me,
        await e.replaceReturn(me, came,
            warehouseId: at, customerId: shop, lines: [line(one, 1, 3100)], invoiceId: corrected),
        'غلط');

    // Money.
    Future<String> idOf(String table, String number) async =>
        (await w.phone.customSelect('SELECT id FROM $table WHERE number = ?', variables: [Variable(number)]).getSingle())
            .read('id');
    var number = await e.receive(me, customerId: shop, amount: 900);
    number = await e.replaceCollection(me, await idOf('collections', number),
        customerId: shop, amount: 950, method: 'instapay', reference: '77');
    await e.undoCollection(me, await idOf('collections', await e.receive(me, customerId: shop, amount: 10)), 'غلط');
    final rent = await e.saveMoneyCategory(me, 'إيجار جديد');
    await e.removeMoneyCategory(me, await e.saveMoneyCategory(me, 'غلط'));
    await e.restoreMoneyCategory(me, rent);
    number = await e.pay(me, categoryId: rent, amount: 300, description: 'شهر');
    await e.editExpense(me, await idOf('expenses', number), categoryId: rent, description: 'شهر ١');
    number = await e.replaceExpense(me, await idOf('expenses', number), categoryId: rent, amount: 350);
    await e.undoExpense(me, await idOf('expenses', number), 'غلط');
    number = await e.voucher(me, VoucherKind.supplierOut, forId: mill, amount: 700);
    number = await e.replaceVoucher(me, await idOf('vouchers', number), forId: mill, amount: 800);
    await e.voucher(me, VoucherKind.generalIn, forId: rent, amount: 60);
    await e.voucher(me, VoucherKind.customerOut, forId: shop, amount: 40);
    await e.voucher(me, VoucherKind.noteFrom, forId: shop, amount: 25, description: 'فرق سعر');
    await e.replaceVoucher(me, await idOf('vouchers', await e.voucher(me, VoucherKind.noteTo, forId: mill, amount: 30)),
        forId: mill, amount: 35);
    await e.undoVoucher(me, await idOf('vouchers', number), 'غلط');

    // Every kind there is was tried, here or in office_approvals_test.
    expect({for (final x in await w.queue.waiting()) x.type}, kindsOf(atWarehouse: false));

    final here = await stateOf(w.phone);
    final answers = await w.send(copy: false);
    expect({for (final a in answers) (a.result, a.code)}, {(EntryState.accepted, null)});
    expect(w.faults, isEmpty);
    final there = await stateOf(w.desktop);
    for (final part in here.keys) {
      expect(there[part], here[part], reason: part);
    }
    // The copy that follows says the same again, and nothing waits.
    await w.take();
    expect(await stateOf(w.phone), there);
    expect(await w.queue.counts(), (waiting: 0, held: 0, refused: 0));
    // Sent on behalf of who entered it, from the phone.
    final log = await (w.desktop.select(w.desktop.auditLogs)..where((l) => l.action.equals('invoice.sold'))).get();
    expect((log.last.userId, log.last.deviceId), (me.userId, w.device.id));
    expect(await AuditTrail(w.desktop).firstBrokenEntry(), isNull);
  });

  test('an answer lost on the way does not enter it twice', () async {
    await open();
    final p = await stocked(), shop = await customer();
    await w.entering.sell(w.actor,
        warehouseId: await warehouse(),
        customerId: shop,
        lines: [OfficeLineInput(productUnitId: p.units.first.unit.id, quantity: 2)],
        paid: 0);
    final e = (await w.queue.waiting()).single;
    final before = await Finance(w.desktop, AuditTrail(w.desktop)).customerBalance(shop);
    expect((await w.desk.accept(w.device, w.user, w.wire(e))).result, EntryState.accepted);
    final once = await stateOf(w.desktop);
    expect(once['accounts'], isNot(contains(contains('$before'))));
    // Two at once, as when the first is still under way.
    final again = await Future.wait([for (var i = 0; i < 2; i++) w.desk.accept(w.device, w.user, w.wire(e))]);
    expect(again.map((a) => a.result), everyElement(EntryState.accepted));
    expect(await stateOf(w.desktop), once);
    // The same name for other content is refused.
    final other = e.payload.replaceFirst('"quantity":2', '"quantity":1');
    expect(other, isNot(e.payload));
    expect((await w.desk.accept(w.device, w.user, w.wire(e, payload: other))).code, 'tampered');
    expect(await stateOf(w.desktop), once);
  });

  test('a desktop put back to an older backup is given again what it lost', () async {
    await open();
    await w.entering.saveMoneyCategory(w.actor, 'بنزين');
    await w.entering.saveMoneyCategory(w.actor, 'كهرباء');
    expect((await w.send()).map((a) => a.result), ['accepted', 'accepted']);
    final whole = await stateOf(w.desktop);
    // The backup was taken between the two.
    final last = (await w.queue.all()).first;
    await w.desktop.customStatement("DELETE FROM expense_categories WHERE name_ar = 'كهرباء'");
    await w.desktop.customStatement('DELETE FROM office_entries WHERE op_id = ?', [last.opId]);
    await w.queue.offerAll();
    expect((await w.send()).map((a) => a.result), ['accepted', 'accepted']);
    expect(await stateOf(w.desktop), whole);
    expect(await stateOf(w.phone), whole);
  });

  test('what the desktop refuses stays on the phone with the reason', () async {
    await open();
    final p = await stocked(), at = await warehouse(), shop = await customer(), unit = p.units.first.unit.id;
    final held = (await w.entering.inventory.availableIn(at))[p.product.id]!;
    final sale = await w.entering.sell(w.actor,
        warehouseId: at, customerId: shop, lines: [OfficeLineInput(productUnitId: unit, quantity: held)], paid: 0);
    // A return of a sale that did not happen has nothing to stand on.
    await w.entering.takeReturn(w.actor,
        warehouseId: at,
        customerId: shop,
        invoiceId: sale,
        lines: [PaperLineInput(productUnitId: unit, quantity: 1, price: 100)]);
    await w.entering.saveCustomer(w.actor, const CustomerInput(name: 'مالوش دعوة'));
    // The office sells some meanwhile.
    final audit = AuditTrail(w.desktop), office = Entering.over(w.desktop, audit);
    final theirs = await office.sell(w.actor,
        warehouseId: at, customerId: shop, lines: [OfficeLineInput(productUnitId: unit, quantity: 1)], paid: 0);
    expect(await w.send(), [
      (result: 'refused', code: 'record.insufficientStock', reason: null),
      (result: 'refused', code: 'missing', reason: null),
      (result: 'accepted', code: null, reason: null),
    ]);
    expect(w.faults, isEmpty);
    expect(await w.queue.counts(), (waiting: 0, held: 0, refused: 2));
    expect(await stateOf(w.phone), await stateOf(w.desktop));
    expect(refusalOf('record.insufficientStock'),
        isA<RecordException>().having((e) => e.error, 'error', RecordError.insufficientStock));
    final refused = (await w.queue.all()).firstWhere((e) => e.type == 'sale.new');
    expect(PhoneQueue.aboutOf(refused).number, 'INV-D01-000001');

    // Put right at the office, both go through under the same numbers.
    await office.undoSale(w.actor, theirs, 'غلط');
    for (final e in await w.queue.all()) {
      if (e.state == EntryState.refused) await w.queue.again(e.opId);
    }
    expect((await w.send()).map((a) => a.result), ['accepted', 'accepted']);
    expect(await stateOf(w.phone), await stateOf(w.desktop));
  });

  test('what waits is still seen after a fresh copy, and can be given up once refused', () async {
    await open();
    final id = await w.entering.saveCustomer(w.actor, const CustomerInput(name: 'لسه ما اتبعتش'));
    await CustomerBook(w.desktop, AuditTrail(w.desktop)).save(w.actor, const CustomerInput(name: 'من المكتب'));
    await w.take();
    final names = [for (final c in await w.entering.customers.list()) c.customer.name];
    expect(names, containsAll(['لسه ما اتبعتش', 'من المكتب']));
    final code = (await w.entering.customers.list()).firstWhere((c) => c.customer.id == id).customer.code;
    expect(code, 'CUS-D01-000001');

    // What waits cannot be thrown away: the desktop may have it.
    final e = (await w.queue.waiting()).single;
    await w.queue.discard(e.opId);
    expect((await w.queue.counts()).waiting, 1);
    await w.queue.answered(e.opId, (result: 'refused', code: 'denied', reason: null));
    await w.queue.discard(e.opId);
    expect(await w.queue.all(), isEmpty);
    await w.queue.clear();
    expect(await w.phone.select(w.phone.customers).get(), isEmpty);
  });

  test('a mistake on the phone leaves nothing behind, and nothing else may write there', () async {
    await open();
    final p = await stocked(), at = await warehouse(), shop = await customer();
    final before = await stateOf(w.phone);
    await expectLater(
        w.entering.sell(w.actor,
            warehouseId: at,
            customerId: shop,
            lines: [OfficeLineInput(productUnitId: p.units.first.unit.id, quantity: 100000000)],
            paid: 0),
        throwsA(isA<RecordException>()));
    expect(await stateOf(w.phone), before);
    expect(await w.queue.all(), isEmpty);
    await expectLater(CustomerBook(w.phone, AuditTrail(w.phone)).save(w.actor, const CustomerInput(name: 'x')),
        throwsA(predicate((e) => '$e'.contains('readonly'))));
    // Both at once take turns.
    await Future.wait([
      w.take(),
      for (var i = 0; i < 3; i++) w.entering.saveCustomer(w.actor, CustomerInput(name: 'c$i')),
      w.take(),
    ]);
    expect((await w.queue.waiting()).map((e) => e.deviceSeq), [1, 2, 3]);
    expect((await w.send()).map((a) => a.result), everyElement('accepted'));
    expect(await stateOf(w.phone), await stateOf(w.desktop));
  });

  test('the price the customer was told stays, whatever it is by the time it arrives', () async {
    await open();
    final p = await stocked(), unit = p.units.first;
    final sale = await w.entering.sell(w.actor,
        warehouseId: await warehouse(),
        customerId: await customer(),
        lines: [OfficeLineInput(productUnitId: unit.unit.id, quantity: 1)],
        paid: null);
    final told = await (w.phone.select(w.phone.salesInvoices)..where((v) => v.id.equals(sale))).getSingle();
    await w.desktop.customStatement(
        "UPDATE product_prices SET amount = amount + 500 WHERE product_unit_id = ? AND kind = 'sale'", [unit.unit.id]);
    expect((await w.send()).single.result, 'accepted');
    final kept = await (w.desktop.select(w.desktop.salesInvoices)..where((v) => v.id.equals(sale))).getSingle();
    expect((kept.total, kept.number, kept.issuedAt), (told.total, told.number, told.issuedAt));
  });

  test('the desktop goes by what the user may do now', () async {
    await open(Role.seller);
    final p = await stocked(), at = await warehouse(), shop = await customer(), unit = p.units.first.unit.id;
    await expectLater(w.entering.saveSupplier(w.actor, name: 'x'), throwsA(isA<AccessDenied>()));
    Future<String> sell() => w.entering.sell(w.actor,
        warehouseId: at, customerId: shop, lines: [OfficeLineInput(productUnitId: unit, quantity: 2)], paid: null);
    final sale = await sell();
    // Paid back out of a box this user is not shown: the desktop knows what is in it.
    await w.entering.takeReturn(w.actor,
        warehouseId: at,
        customerId: shop,
        invoiceId: sale,
        lines: [PaperLineInput(productUnitId: unit, quantity: 1, price: 100)],
        paid: null);
    expect((await w.send()).map((a) => a.result), ['accepted', 'accepted']);

    await sell();
    final owner = actorOf(
        await (w.desktop.select(w.desktop.users)..where((u) => u.roleId.equals(Role.owner.code))).getSingle());
    await Accounts(w.desktop, AuditTrail(w.desktop), hasher: cheapHasher).setAccess(owner, w.user.id,
        role: Role.seller, chosen: {Permission.salesView}, from: SignsInFrom.both);
    w.user = await (w.desktop.select(w.desktop.users)..where((u) => u.id.equals(w.user.id))).getSingle();
    expect((await w.send()).single, (result: 'refused', code: 'denied', reason: null));
    expect(refusalOf('denied'), isA<AccessDenied>());
  });

  test('without a licence it waits, and what is not an entry is refused', () async {
    await open();
    await w.entering.saveCustomer(w.actor, const CustomerInput(name: 'محل'));
    w.desktop.licensed = false;
    expect((await w.send()).single, (result: 'later', code: 'license', reason: null));
    expect(await w.queue.counts(), (waiting: 1, held: 0, refused: 0));
    expect(await w.desktop.select(w.desktop.officeEntries).get(), isEmpty);
    w.desktop.licensed = true;

    final e = (await w.queue.waiting()).single;
    Future<String?> answer(OfficeEntry e) async => (await w.desk.accept(w.device, w.user, w.wire(e))).code;
    var n = 0;
    OfficeEntry as({String? type, String? payload, int? version}) => e.copyWith(
        opId: 'other-${n++}', type: type, payload: payload, schemaVersion: version);
    expect(await answer(as(type: 'nothing.known')), 'malformed');
    expect(await answer(as(payload: 'not json')), 'malformed');
    expect(await answer(as(payload: '{"args":{"name":5},"numbers":{}}')), 'malformed');
    expect(await answer(as(version: 9)), 'version');
    // Another phone's numbers, or the desktop's.
    for (final number in ['CUS-D02-000001', 'CUS-000001']) {
      expect(await answer(as(payload: e.payload.replaceFirst('CUS-D01-000001', number))), 'malformed');
    }
    expect(w.faults, isEmpty);
    expect((await w.send()).single.result, 'accepted');
  });

  test('a phone whose clock is ahead does not enter things in the future', () async {
    await open();
    final p = await stocked();
    final sale = await w.entering.sell(w.actor,
        warehouseId: await warehouse(),
        customerId: await customer(),
        lines: [OfficeLineInput(productUnitId: p.units.first.unit.id, quantity: 1)],
        paid: 0);
    final e = (await w.queue.waiting()).single;
    final ahead = e.copyWith(deviceCreatedAt: e.deviceCreatedAt + 86400000);
    expect((await w.desk.accept(w.device, w.user, w.wire(ahead))).code, isNull);
    final made = await w.desktop.select(w.desktop.salesInvoices).get();
    expect(made.where((v) => v.issuedAt > DateTime.now().millisecondsSinceEpoch), isEmpty);
    expect(sale, isNotEmpty);
  });
}
