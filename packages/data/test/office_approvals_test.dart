import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:test/test.dart';

import 'office_world.dart';

const _accepted = (result: 'accepted', code: null, reason: null), _held = (result: 'held', code: null, reason: null);
EntryAnswer _refused(String code, [String? reason]) => (result: 'refused', code: code, reason: reason);

void main() {
  useBundledSqlite();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  /// The owner's phone.
  late World w;
  Future<void> open({bool field = false, Role? role}) async {
    w = await World.open(field: field, role: role);
    addTearDown(w.close);
  }

  Future<World> another(Role role, {bool waits = false, Set<Permission>? chosen}) async {
    final other = await World.phoneFor(w.desktop, role, waits: waits, chosen: chosen);
    addTearDown(other.phone.close);
    return other;
  }

  Future<String> warehouse() async => (await w.office.inventory.warehouses()).first.id;
  Future<InvoiceProduct> stocked() async {
    final held = await w.office.inventory.availableIn(await warehouse());
    return (await w.office.catalog.forInvoices())
        .firstWhere((p) => (held[p.product.id] ?? 0) >= 20 && p.product.tracksExpiry == 0 && p.units.first.salePrice != null);
  }

  Future<CustomerSummary> customer(World w, String id) async =>
      (await w.office.customers.list(includeArchived: true)).firstWhere((c) => c.customer.id == id);

  test('the stock, the trips and what is decided come out the same on the desktop', () async {
    await open(field: true);
    // More that waits: goods to be written off, a count, and something that did not fit.
    final store = actorOf(
        await (w.desktop.select(w.desktop.users)..where((u) => u.username.equals('store'))).getSingle());
    final owner = w.actor, main = await warehouse(), p = await stocked();
    final batch = (await w.office.inventory.stock(main)).firstWhere((r) => r.productId == p.product.id).batchId;
    await w.office.writeOff(store,
        warehouseId: main, productId: p.product.id, batchId: batch, bucket: Bucket.sellable, quantity: 2, reason: 'كسر');
    final branch = await w.office.saveWarehouse(owner, code: 'B2', name: 'فرع');
    await w.office.transfer(owner, fromWarehouseId: main, toWarehouseId: branch, productId: p.product.id, quantity: 5);
    final theirs = await w.office.openCount(store, branch);
    await w.office.postCount(store, theirs, {for (final l in await w.office.inventory.countLines(theirs)) l.item.id: 4});
    await w.desktop.customStatement("UPDATE sync_operations SET state = 'conflict' WHERE op_id = "
        "(SELECT op_id FROM sync_operations WHERE type = 'collection' AND state = 'received' ORDER BY device_seq DESC LIMIT 1)");
    await w.take();
    final e = w.entering, me = w.actor;

    // Warehouses, and goods between them and out of them.
    final shed = await e.saveWarehouse(me, code: 'B3', name: 'مخزن جديد');
    await e.saveWarehouse(me, code: 'B3', name: 'مخزن العبور', address: 'هنا', id: shed);
    await e.removeWarehouse(me, await e.saveWarehouse(me, code: 'B4', name: 'غلط'));
    await e.transfer(me, fromWarehouseId: main, toWarehouseId: shed, productId: p.product.id, quantity: 3);
    await e.reclassify(me,
        warehouseId: main, productId: p.product.id, batchId: batch, from: Bucket.sellable, to: Bucket.damaged, quantity: 1, reason: 'مبلول');
    await e.writeOff(me,
        warehouseId: main, productId: p.product.id, batchId: batch, bucket: Bucket.damaged, quantity: 1, reason: 'تالف');
    final pending = await e.inventory.pendingAdjustments();
    expect(pending, hasLength(2));
    await e.approveAdjustment(me, pending.first.id);
    await e.rejectAdjustment(me, pending.last.id, 'لسه سليم');
    final waiting = [for (final c in await e.inventory.counts()) if (c.status == 'counted') c];
    expect(waiting, hasLength(2));
    await e.approveCount(me, waiting.firstWhere((c) => c.warehouseId == main).id);
    await e.rejectCount(me, theirs, 'يتعد تاني');
    await e.cancelCount(me, await e.openCount(me, shed));
    final count = await e.openCount(me, shed);
    await e.postCount(me, count, {for (final l in await e.inventory.countLines(count)) l.item.id: 2});
    await e.correctQuantity(me, warehouseId: shed, productId: p.product.id, quantity: 6, seen: 2);
    await e.correctQuantity(me, warehouseId: shed, productId: p.product.id, quantity: 2, seen: 6);
    // Empty again, it can be put away and taken out.
    await e.transfer(me, fromWarehouseId: shed, toWarehouseId: main, productId: p.product.id, quantity: 2);
    expect(await e.removeWarehouse(me, shed), Removal.archived);
    await e.restoreWarehouse(me, shed);

    // What the representative sent.
    final sent = await e.approvals.queue();
    expect({for (final i in sent) i.incoming.operation.state}, containsAll(['received', 'flagged', 'conflict']));
    expect(await e.retryConflict(me, sent.firstWhere((i) => i.incoming.operation.state == 'conflict').incoming.operation.opId),
        isNull);
    final first = sent.firstWhere((i) => i.incoming.operation.state == 'received').incoming.operation.opId;
    await e.hold(me, first, flag: false, reason: 'ليه؟');
    var rejected = false;
    for (final i in await e.approvals.queue()) {
      final op = i.incoming.operation;
      if (op.state == 'flagged' || op.state == 'clarification') await e.release(me, op.opId);
      if (op.type == 'sales_invoice' && !rejected) {
        await e.reject(me, op.opId, 'غير مطابق');
        rejected = true;
      } else {
        final items = i.incoming.payload['items'];
        try {
          await e.approve(me, op.opId, conditions: {
            if (op.type == 'customer_return' && items is List)
              for (final x in items) (x as Map)['id'] as String: 'sellable'
          });
        } on RecordException {
          // A return against the invoice that was rejected.
          await e.reject(me, op.opId, 'فاتورتها مرفوضة');
        }
      }
    }
    expect(rejected, isTrue);
    for (final (i, x) in (await e.approvals.exceptions()).indexed) {
      await e.resolveException(me, x.invoice.id,
          i == 0 ? ExceptionResolution.recover : ExceptionResolution.chargeRepresentative, 'اتفقنا');
    }

    // The trip that came back is settled, one piece and some cash short.
    final old = (await e.distribution.trips()).single;
    final due = await e.settlements.preview(old.trip.id);
    expect(due.undecided + due.exceptions, 0);
    await e.settle(me, old.trip.id,
        actualCash: due.expectedCash - 100,
        counted: {for (final (i, l) in due.lines.indexed) l.batchId: l.expected - (i == 0 && l.expected > 0 ? 1 : 0)},
        explained: {
          Settlements.cashKey: (text: 'فكة', resolution: Resolution.writeOff),
          for (final l in due.lines) l.batchId: (text: 'ضاعت', resolution: Resolution.writeOff),
        },
        note: 'تمام');

    // The next one, from its plan to its end.
    final shops = await e.customers.list(), rep = old.trip.representativeId;
    final round = await e.saveRoute(me, name: 'خط', customerIds: [shops[0].customer.id, shops[1].customer.id]);
    await e.saveRoute(me, name: 'خط الهرم', customerIds: [shops[1].customer.id, shops[0].customer.id], id: round);
    await e.removeRoute(me, await e.saveRoute(me, name: 'غلط', customerIds: []));
    final trip =
        await e.createTrip(me, representativeId: rep, warehouseId: branch, date: '2026-12-26', routeId: round);
    await e.updateTrip(me, trip, representativeId: rep, warehouseId: main, date: '2026-12-27', routeId: round);
    await e.removeRoute(me, round);
    await e.restoreRoute(me, round);
    final unit = p.units.first.unit;
    OfficeLineInput line(int quantity) => OfficeLineInput(productUnitId: unit.id, quantity: quantity);
    final made = await e.prepare(me, tripId: trip, customerId: shops[2].customer.id, lines: [line(2)]);
    await e.prepare(me, tripId: trip, customerId: shops[2].customer.id, lines: [line(3)], id: made, note: 'بدري');
    await e.cancelPrepared(me, await e.prepare(me, tripId: trip, customerId: shops[0].customer.id, lines: [line(1)]));
    await e.requestLoad(me, tripId: trip, productId: p.product.id, quantity: 6);
    if (unit.barcode case final barcode?) {
      expect(await e.scan(me, tripId: trip, barcode: barcode), p.product.nameAr);
    }
    await e.setLoaded(me, tripId: trip, productId: p.product.id, quantity: 5);
    await e.handOver(me, tripId: trip, confirmation: Confirmation.paperSignature, shortageNote: 'مفيش مكان');
    await e.markReturned(me, trip);
    for (final r in await e.inventory.representativeStock(rep)) {
      await e.takeBack(me, tripId: trip, productId: r.productId, batchId: r.batchId, quantity: r.quantity);
    }
    await e.closeTrip(me, trip);
    await e.cancelTrip(me, await e.createTrip(me, representativeId: rep, warehouseId: main, date: '2026-12-28'));

    final tried = {for (final x in await w.queue.waiting()) x.type};
    expect(tried, kindsOf(atWarehouse: true).difference({'entry.approve', 'entry.reject', 'entry.withdraw'}));
    final here = await stateOf(w.phone);
    expect({for (final a in await w.send(copy: false)) a}, {_accepted});
    expect(w.faults, isEmpty);
    final there = await stateOf(w.desktop);
    for (final part in here.keys) {
      expect(there[part], here[part], reason: part);
    }
    await w.take();
    expect(await stateOf(w.phone), there);
    expect(await w.office.inventory.mismatchedBalances(), 0);
    expect(await AuditTrail(w.desktop).firstBrokenEntry(), isNull);
  });

  group('waiting for approval', () {
    late World seller;
    late String shop, sale, unit;
    late InvoiceProduct p;
    Future<void> day() async {
      await open();
      seller = await another(Role.seller,
          waits: true, chosen: {...Role.seller.permissions, Permission.customersManage});
      p = await stocked();
      unit = p.units.first.unit.id;
      final me = seller.actor, e = seller.entering;
      shop = await e.saveCustomer(me, const CustomerInput(name: 'محل السلام'));
      sale = await e.sell(me,
          warehouseId: await warehouse(),
          customerId: shop,
          lines: [OfficeLineInput(productUnitId: unit, quantity: 2, discount: 50)],
          paid: 0);
    }

    test('nothing is entered until someone approves, and both sides see how it stands', () async {
      await day();
      final before = await stateOf(w.desktop), local = await stateOf(seller.phone);
      expect(await seller.send(), [_held, _held]);
      expect(await stateOf(w.desktop), before);
      // Whoever entered it still sees it, on top of a fresh copy too.
      expect(await stateOf(seller.phone), local);
      expect(await seller.queue.counts(), (waiting: 0, held: 2, refused: 0));
      // The answer was lost: it is the same thing that comes again.
      final e = (await seller.queue.undecided()).first;
      expect(await w.desk.accept(seller.device, seller.user, seller.wire(e)), _held);

      final list = await w.office.review.queue();
      expect(list.map((x) => (x.entry.type, x.person)), [('customer.save', 'حد'), ('sale.new', 'حد')]);
      final total =
          (await (seller.phone.select(seller.phone.salesInvoices)..where((v) => v.id.equals(sale))).getSingle()).total;
      expect(list.last.total, total);
      expect(list.last.lines.single, (
        product: p.product.nameAr,
        unit: p.units.first.kind.nameAr,
        quantity: 2,
        price: p.units.first.salePrice,
        discount: 50,
        amount: total
      ));
      // The shop is not on the desktop yet, and is called by its name all the same.
      expect(list.last.names[shop], 'محل السلام');
      expect(await Notices(w.desktop).load(w.actor), contains((kind: NoticeKind.approvals, count: 2)));

      // What stands on something undecided has to wait for it.
      await expectLater(w.office.approveEntry(w.actor, list.last.entry.opId), throwsA(anything));
      expect(await w.office.review.queue(), hasLength(2));
      await expectLater(w.office.approveEntry(seller.actor, list.first.entry.opId), throwsA(isA<AccessDenied>()));

      await w.office.approveEntry(w.actor, list.first.entry.opId);
      await w.office.approveEntry(w.actor, list.last.entry.opId);
      expect(await stateOf(w.desktop), isNot(before));
      expect(await seller.send(), isEmpty);
      expect(await seller.queue.counts(), (waiting: 0, held: 0, refused: 0));
      expect(await stateOf(seller.phone), local);
      // It is on the books under the name of who entered it.
      final log = await (w.desktop.select(w.desktop.auditLogs)..where((l) => l.action.isIn(['invoice.sold', 'entry.approved'])))
          .get();
      expect(log.reversed.take(3).map((l) => (l.action, l.userId)),
          [('entry.approved', w.actor.userId), ('invoice.sold', seller.actor.userId), ('entry.approved', w.actor.userId)]);
      expect(w.faults, isEmpty);
    });

    test('it is decided from another phone, and rejecting gives the reason', () async {
      await day();
      await seller.send();
      await w.take();
      final list = await w.entering.review.queue();
      expect(list.map((x) => x.entry.type), ['customer.save', 'sale.new']);
      expect(list.last.total, isPositive);
      await w.entering.approveEntry(w.actor, list.first.entry.opId, name: 'محل السلام');
      await w.entering.rejectEntry(w.actor, list.last.entry.opId, 'السعر قليل', name: 'محل السلام');
      expect(await w.entering.review.queue(), isEmpty);
      // A copy from before the decisions arrive does not bring them back.
      await w.take();
      expect(await w.entering.review.queue(), isEmpty);
      expect(await w.send(), [_accepted, _accepted]);
      expect((await w.queue.all()).map((e) => PhoneQueue.aboutOf(e).name), everyElement('محل السلام'));
      expect((await customer(w, shop)).customer.name, 'محل السلام');

      await seller.send();
      final mine = await seller.queue.all();
      expect(mine.map((e) => (e.type, e.state, e.code, e.reason)),
          [('sale.new', 'refused', 'rejected', 'السعر قليل'), ('customer.save', 'accepted', null, null)]);
      expect((await seller.phone.select(seller.phone.salesInvoices).get()).where((v) => v.id == sale), isEmpty);
      // Sending it again does not get round the decision.
      await seller.queue.again(mine.first.opId);
      expect(await seller.send(), [_refused('rejected', 'السعر قليل')]);
      expect(await w.office.review.queue(), isEmpty);
      await seller.queue.discard(mine.first.opId);
      expect(await seller.queue.all(), hasLength(1));
      // Of others' entries a phone keeps nothing among its own.
      expect((await w.queue.all()).map((e) => e.type), ['entry.reject', 'entry.approve']);
    });

    test('two who decide the same thing: the first counts', () async {
      await day();
      await seller.send();
      await w.take();
      final first = (await w.entering.review.queue()).first.entry.opId;
      await w.entering.rejectEntry(w.actor, first, 'لأ');
      await w.office.approveEntry(w.actor, first);
      expect(await w.send(), [_refused('record.inUse.decided')]);
      expect((await customer(w, shop)).customer.name, 'محل السلام');
    });

    test('it can be taken back until it is decided', () async {
      await day();
      await seller.send();
      final [customerEntry, saleEntry] = await seller.queue.undecided();
      await seller.entering.withdrawEntry(seller.actor, saleEntry.opId);
      expect((await seller.queue.undecided()).map((e) => e.opId), [customerEntry.opId]);
      // Decided meanwhile, it is too late.
      await w.office.approveEntry(w.actor, customerEntry.opId);
      await seller.entering.withdrawEntry(seller.actor, customerEntry.opId);
      expect(await seller.send(), [_accepted, _refused('record.inUse.decided')]);
      expect(await w.office.review.queue(), isEmpty);
      expect((await seller.entering.customers.list()).map((c) => c.customer.name), contains('محل السلام'));
      // And of somebody else's nothing is taken back.
      final other = await another(Role.accountant);
      final kept = await w.desktop.select(w.desktop.officeEntries).get();
      await other.entering.withdrawEntry(other.actor, saleEntry.opId);
      await other.send();
      expect((await w.desktop.select(w.desktop.officeEntries).get()).where((e) => e.userId != other.user.id), kept.map((e) => e));
    });

    test('a desktop put back to an older backup is given again what it was to decide', () async {
      await day();
      await seller.send();
      await w.desktop.customStatement('DELETE FROM office_entries');
      expect(await seller.send(), [_held, _held]);
      expect((await w.office.review.queue()).map((x) => x.entry.type), ['customer.save', 'sale.new']);
    });

    test('without a licence nothing is taken to be decided, nor decided', () async {
      await day();
      w.desktop.licensed = false;
      expect((await seller.send()).single.result, 'later');
      w.desktop.licensed = true;
      await seller.send();
      final first = (await w.office.review.queue()).first.entry.opId;
      w.desktop.licensed = false;
      await expectLater(w.office.approveEntry(w.actor, first), throwsA(isA<LicenseBlocked>()));
    });
  });

  test('what waits by its own rule is not held back twice, and who may approve waits for nobody', () async {
    await open();
    final store = await another(Role.storekeeper, waits: true), p = await stocked(), main = await warehouse();
    final branch = await w.office.saveWarehouse(w.actor, code: 'B2', name: 'فرع');
    await store.take();
    await store.entering
        .transfer(store.actor, fromWarehouseId: main, toWarehouseId: branch, productId: p.product.id, quantity: 4);
    await store.entering.saveWarehouse(store.actor, code: 'B9', name: 'جديد');
    expect(await store.send(), [_accepted, _held]);
    final pending = (await w.office.inventory.pendingAdjustments()).single;
    expect(pending.quantity, 4);
    await w.office.approveAdjustment(w.actor, pending.id);
    expect((await w.office.inventory.availableIn(branch))[p.product.id], 4);

    final boss = await another(Role.accountant,
        waits: true, chosen: {...Role.accountant.permissions, Permission.approvalsDecide, Permission.customersManage});
    await boss.entering.saveCustomer(boss.actor, const CustomerInput(name: 'على طول'));
    expect(await boss.send(), [_accepted]);
  });

  test('the setting is kept with the user, and goes to nobody else', () async {
    await open();
    final accounts = Accounts(w.desktop, AuditTrail(w.desktop), hasher: cheapHasher);
    final other = await another(Role.seller);
    Future<User> now(DesktopDatabase db) => (db.select(db.users)..where((u) => u.id.equals(other.user.id))).getSingle();
    expect((await now(w.desktop)).entriesWait, 0);
    await accounts.setAccess(w.actor, other.user.id, role: Role.seller, entriesWait: true);
    expect((await now(w.desktop)).entriesWait, 1);
    await accounts.setAccess(w.actor, other.user.id, role: Role.seller, chosen: {Permission.salesManage});
    expect((await now(w.desktop)).entriesWait, 1);
    await other.take();
    expect((await now(other.phone)).entriesWait, 0);
    await w.take();
    expect((await now(w.phone)).entriesWait, 1);
  });

  group('two at the same record', () {
    late World other;
    late String shop;
    Future<void> both() async {
      await open();
      shop = await w.office.saveCustomer(
          w.actor, const CustomerInput(name: 'محل', phone: '0100', address: 'شارع ١', creditLimit: 1000));
      other = await another(Role.accountant,
          chosen: {...Role.accountant.permissions, Permission.customersManage, Permission.catalogManage, Permission.tripsManage});
      await w.take();
    }

    Future<void> edit(Entering e, Actor a, {String name = 'محل', String? phone = '0100', String? address = 'شارع ١', int limit = 1000}) =>
        e.saveCustomer(a, CustomerInput(name: name, phone: phone, address: address, creditLimit: limit), id: shop);

    test('who changed different things both have their way', () async {
      await both();
      await edit(w.entering, w.actor, phone: '0122');
      await edit(other.entering, other.actor, limit: 5000, address: 'شارع ٢');
      expect(await w.send(), [_accepted]);
      expect(await other.send(), [_accepted]);
      final now = await customer(w, shop);
      expect((now.customer.phone, now.customer.creditLimit, now.address), ('0122', 5000, 'شارع ٢'));
      // Both phones come to the same.
      await w.take();
      expect((await stateOf(w.phone))['customers'], (await stateOf(w.desktop))['customers']);
    });

    test('who changed the same thing: the later one waits for somebody to choose', () async {
      await both();
      await edit(w.entering, w.actor, phone: '0122');
      await edit(other.entering, other.actor, phone: '0155', limit: 5000);
      expect(await w.send(), [_accepted]);
      expect(await other.send(), [_refused('conflict.phone')]);
      expect(refusalOf('conflict.phone'), isA<EntryConflict>().having((c) => c.fields, 'fields', ['phone']));
      expect((await customer(w, shop)).customer.phone, '0122');
      // Sent again, it is the same.
      await other.queue.again((await other.queue.all()).first.opId);
      expect(await other.send(), [_refused('conflict.phone')]);

      final waiting = (await w.office.review.queue()).single;
      expect(waiting.conflicts, ['phone']);
      expect(waiting.changed, ['phone', 'credit_limit']);
      expect((waiting.was!['phone'], waiting.now!['phone'], waiting.args['phone']), ('0100', '0122', '0155'));
      await expectLater(w.office.approveEntry(w.actor, waiting.entry.opId), throwsA(isA<EntryConflict>()));
      await w.office.approveEntry(w.actor, waiting.entry.opId, force: true);
      final now = (await customer(w, shop)).customer;
      expect((now.phone, now.creditLimit), ('0155', 5000));
      // The phone hears that it went through after all.
      expect(await other.send(), isEmpty);
      expect((await other.queue.all()).single.state, 'accepted');
      expect((await stateOf(other.phone))['customers'], (await stateOf(w.desktop))['customers']);
    });

    test('the same change made twice is no conflict, nor is one after another on one phone', () async {
      await both();
      await edit(w.entering, w.actor, phone: '0122');
      await edit(other.entering, other.actor, phone: ' 0122 ');
      await edit(other.entering, other.actor, phone: '0122', name: 'محل النور');
      await edit(other.entering, other.actor, phone: '0133', name: 'محل النور');
      expect(await w.send(), [_accepted]);
      expect(await other.send(), [_accepted, _accepted, _accepted]);
      final now = (await customer(w, shop)).customer;
      expect((now.name, now.phone), ('محل النور', '0133'));
    });

    test('a record that is gone is not made again', () async {
      await both();
      final brand = await w.office.saveBrand(w.actor, 'ماركة');
      await other.take();
      await other.entering.saveBrand(other.actor, 'ماركة ٢', id: brand);
      await w.office.removeBrand(w.actor, brand);
      expect(await other.send(), [_refused('missing')]);
      expect(await w.desktop.select(w.desktop.brands).get(), isNot(contains(predicate<Brand>((b) => b.id == brand))));
      final waiting = (await w.office.review.queue()).single.entry.opId;
      await expectLater(w.office.approveEntry(w.actor, waiting, force: true),
          throwsA(isA<RecordException>().having((e) => e.field, 'field', 'missing')));
      await w.office.rejectEntry(w.actor, waiting, 'اتمسحت');
      await other.send();
      expect((await other.queue.all()).single.reason, 'اتمسحت');
    });

    test('prices of one product changed by two', () async {
      await both();
      final p = await stocked(), units = [for (final u in p.units) u];
      ProductInput input(int price, {String? name}) => ProductInput(
          sku: p.product.sku,
          nameAr: name ?? p.product.nameAr,
          nameEn: p.product.nameEn,
          categoryId: p.product.categoryId,
          brandId: p.product.brandId,
          taxRateBp: p.product.taxRateBp,
          minStock: p.product.minStock,
          units: [
            for (final (i, u) in units.indexed)
              UnitInput(
                  unitId: u.unit.unitId,
                  factor: u.unit.factor,
                  barcode: u.unit.barcode,
                  salePrice: i == 0 ? price : u.salePrice,
                  minSalePrice: u.minSalePrice)
          ]);
      final old = units.first.salePrice!;
      await w.entering.saveProduct(w.actor, input(old + 100), id: p.product.id);
      await other.entering.saveProduct(other.actor, input(old, name: 'اسم جديد'), id: p.product.id);
      await other.entering.saveProduct(other.actor, input(old + 200, name: 'اسم جديد'), id: p.product.id);
      expect(await w.send(), [_accepted]);
      expect(await other.send(), [_accepted, _refused('conflict.units')]);
      final now = (await w.office.catalog.forInvoices()).firstWhere((x) => x.product.id == p.product.id);
      expect((now.product.nameAr, now.units.first.salePrice), ('اسم جديد', old + 100));
    });

    test('two loading one car: scans add up, a corrected amount does not overwrite', () async {
      await both();
      final p = await stocked(), rep = (await w.office.distribution.trips()).single.trip;
      // Their car may not be on two trips at once.
      await w.office.markReturned(w.actor, rep.id);
      await w.desktop.customStatement("UPDATE trips SET status = 'closed'");
      final trip = await w.office.createTrip(w.actor,
          representativeId: rep.representativeId, warehouseId: await warehouse(), date: '2026-12-26');
      await w.office.requestLoad(w.actor, tripId: trip, productId: p.product.id, quantity: 10);
      await w.take();
      await other.take();
      final barcode = p.units.first.unit.barcode!;
      for (var i = 0; i < 2; i++) {
        await w.entering.scan(w.actor, tripId: trip, barcode: barcode);
        await other.entering.scan(other.actor, tripId: trip, barcode: barcode);
      }
      await other.entering.setLoaded(other.actor, tripId: trip, productId: p.product.id, quantity: 9);
      await other.entering.handOver(other.actor,
          tripId: trip, confirmation: Confirmation.paperSignature, shortageNote: 'كفاية');
      expect(await w.send(), [_accepted, _accepted]);
      expect(await other.send(),
          [_accepted, _accepted, _refused('conflict.quantity'), _refused('conflict.loaded')]);
      final order = (await w.office.distribution.openOrder(trip))!;
      expect((await w.office.distribution.lines(order.id)).single.loaded, 4);
    });
  });

  group('a count on the phone', () {
    test('is against what the phone had, and is put right at once', () async {
      await open();
      final main = await warehouse(), p = await stocked();
      final id = await w.entering.openCount(w.actor, main);
      final lines = await w.entering.inventory.countLines(id);
      final mine = lines.firstWhere((l) => l.item.productId == p.product.id);
      await w.entering.postCount(w.actor, id,
          {for (final l in lines) l.item.id: l.item.expectedQty - (l.item.id == mine.item.id ? 3 : 0)});
      expect(await w.send(), [_accepted, _accepted]);
      expect((await w.office.inventory.availableIn(main))[p.product.id], mine.item.expectedQty - 3);
      expect(await stateOf(w.phone), await stateOf(w.desktop));
    });

    test('waits for somebody when goods moved meanwhile, even from who may approve', () async {
      await open();
      final main = await warehouse(), p = await stocked();
      // Sold while the phone was away, and counted without them.
      await w.office.sell(w.actor,
          warehouseId: main,
          customerId: (await w.office.customers.list()).first.customer.id,
          lines: [OfficeLineInput(productUnitId: p.units.first.unit.id, quantity: 2)],
          paid: 0);
      final id = await w.entering.openCount(w.actor, main);
      final lines = await w.entering.inventory.countLines(id);
      final mine = lines.firstWhere((l) => l.item.productId == p.product.id);
      await w.entering.postCount(w.actor, id,
          {for (final l in lines) l.item.id: l.item.expectedQty - (l.item.id == mine.item.id ? 2 : 0)});
      expect(await w.send(), [_accepted, _accepted]);
      final held = (await w.office.inventory.availableIn(main))[p.product.id];
      expect(held, mine.item.expectedQty - 2);
      final count = (await w.office.inventory.counts()).firstWhere((c) => c.id == id);
      expect(count.status, 'counted');
      final line = (await w.office.inventory.countLines(id)).firstWhere((l) => l.item.productId == p.product.id);
      expect((line.item.expectedQty, line.item.countedQty, line.held), (held! + 2, held, held));
      await w.office.rejectCount(w.actor, id, 'اتباع منه');
      expect((await w.office.inventory.availableIn(main))[p.product.id], held);
      // Two counting one warehouse: the second is told.
      await w.take();
      await w.entering.openCount(w.actor, main);
      await w.office.openCount(w.actor, main);
      expect(await w.send(), [_refused('record.inUse.count')]);
    });
  });

  test('what could not be entered is tried again at the desktop once it can be', () async {
    await open();
    final p = await stocked(), main = await warehouse(), unit = p.units.first.unit.id;
    final shop = (await w.office.customers.list()).first.customer.id;
    final all = (await w.office.inventory.availableIn(main))[p.product.id]!;
    Future<String> sell(Entering e, int quantity) => e.sell(w.actor,
        warehouseId: main, customerId: shop, lines: [OfficeLineInput(productUnitId: unit, quantity: quantity)], paid: 0);
    final wanted = await sell(w.entering, all), theirs = await sell(w.office, 1);
    expect(await w.send(), [_refused('record.insufficientStock')]);
    final waiting = (await w.office.review.queue()).single;
    expect(waiting.entry.code, 'record.insufficientStock');
    expect(waiting.total, isPositive);
    await expectLater(w.office.approveEntry(w.actor, waiting.entry.opId), throwsA(isA<RecordException>()));
    await w.office.undoSale(w.actor, theirs, 'غلط');
    await w.office.approveEntry(w.actor, waiting.entry.opId);
    await w.send();
    expect((await w.queue.all()).single.state, 'accepted');
    expect((await w.phone.select(w.phone.salesInvoices).get()).map((v) => v.id), contains(wanted));
    expect(await stateOf(w.phone), await stateOf(w.desktop));
  });

  test('what is not in order is laid out without falling over', () async {
    await open();
    await w.entering.saveCustomer(w.actor, const CustomerInput(name: 'x'));
    final e = (await w.queue.waiting()).single;
    for (final (i, payload) in [
      'not json', '[]', '{"args":5,"was":{"name":1}}', '{"args":{"id":7,"lines":[1,{"unit":2}]},"was":{}}', //
      '{"args":{"lines":[{"unit":"u","quantity":1,"price":-5,"discount":"x"}]},"numbers":{"invoice":[]}}'
    ].indexed) {
      final answer =
          await w.desk.accept(w.device, w.user, w.wire(e.copyWith(opId: 'bad-$i', payload: payload, type: 'customer.save')));
      expect(answer.result, 'refused');
    }
    final waiting = await w.office.review.queue();
    expect(waiting, hasLength(5));
    for (final x in waiting) {
      await expectLater(w.office.approveEntry(w.actor, x.entry.opId, force: true), throwsA(isA<RecordException>()));
      await w.office.rejectEntry(w.actor, x.entry.opId, 'غلط');
    }
    expect(w.faults, isEmpty);
  });
}
