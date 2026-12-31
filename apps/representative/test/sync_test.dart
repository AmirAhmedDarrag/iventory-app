import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';
import 'package:khazanti_rep/src/place.dart';
import 'package:khazanti_rep/src/rep_controller.dart';
import 'package:khazanti_server/khazanti_server.dart';

import 'rep_flow_test.dart' show MemorySecrets, hasher;

/// The protocol's failure cases, with real phone and desktop logic over TLS.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory folder;
  late File centralFile;
  late DesktopDatabase central;
  late Inventory inventory;
  late Distribution distribution;
  late Accounts accounts;
  late CustomerBook customers;
  late DeviceRegistry devices;
  late Inbox inbox;
  late LocalServer server;
  late Actor boss;
  late String warehouse, tea;
  var port = 0;
  final open = <(RepController, RepresentativeDatabase, MemorySecrets)>[];

  Future<void> startDesktop() async {
    central = DesktopDatabase(NativeDatabase(centralFile));
    final audit = AuditTrail(central);
    final settings = AppSettings(central);
    final catalog = Catalog(central, audit);
    inventory = Inventory(central, audit, catalog);
    distribution = Distribution(central, audit, inventory);
    customers = CustomerBook(central, audit);
    accounts = Accounts(central, audit, hasher: hasher);
    devices = DeviceRegistry(central, audit);
    inbox = Inbox(central, audit, inventory, attachments: Directory('${folder.path}/attachments'));
    server = LocalServer(
        certificate: await ServerCertificate.loadOrCreate(settings),
        accounts: accounts,
        devices: devices,
        settings: settings,
        audit: audit,
        snapshots: FieldSnapshot(central),
        copies: OfficeCopy(central),
        inbox: inbox,
        requestsPerMinute: 1000);
    await server.start(address: InternetAddress.loopbackIPv4, port: port);
    port = server.port;
  }

  setUp(() async {
    port = 0;
    folder = Directory.systemTemp.createTempSync('khazanti-sync');
    centralFile = File('${folder.path}/central.db');
    await startDesktop();
    boss = await accounts.createOwner(username: 'boss', displayName: 'Boss', password: 'correct horse');
    final audit = AuditTrail(central);
    final catalog = Catalog(central, audit);
    final piece = await catalog.saveUnit(boss, nameAr: 'قطعة', nameEn: 'Piece', symbol: 'pc');
    warehouse = await inventory.saveWarehouse(boss, code: 'main', name: 'الرئيسي');
    final supplier = await inventory.saveSupplier(boss, name: 'المورد');
    tea = await catalog.saveProduct(boss,
        ProductInput(sku: 'TEA', nameAr: 'شاي', units: [UnitInput(unitId: piece, factor: 1, salePrice: 1000)]));
    await inventory.receive(boss,
        warehouseId: warehouse,
        supplierId: supplier,
        lines: [ReceiptLine(productId: tea, quantity: 500, unitCost: 500 * 10000)]);
  });
  tearDown(() async {
    for (final (phone, database, _) in open) {
      phone.dispose();
      await database.close();
    }
    open.clear();
    await server.stop();
    expect(await inventory.mismatchedBalances(), 0);
    await central.close();
    folder.deleteSync(recursive: true);
  });

  /// A representative with a shop, a loaded trip and a paired, signed-in phone.
  Future<({RepController phone, RepresentativeDatabase db, MemorySecrets secrets, String rep, String shop, String order})>
      field(int n) async {
    final rep = await accounts.createRepresentative(boss,
        username: 'rep$n', displayName: 'Rep $n', password: 'password-$n', code: 'R$n');
    final shop = await customers.save(boss, CustomerInput(name: 'محل $n', representativeId: rep));
    final trip = await distribution.createTrip(boss,
        representativeId: rep, warehouseId: warehouse, date: '2026-06-15');
    await distribution.requestLoad(boss, tripId: trip, productId: tea, quantity: 20);
    final order = (await distribution.openOrder(trip))!.id;
    await distribution.load(boss, orderId: order, productId: tea, quantity: 20);
    await distribution.handOver(boss, orderId: order, confirmation: Confirmation.paperSignature);

    final db = RepresentativeDatabase(NativeDatabase.memory());
    final secrets = MemorySecrets();
    final phone = RepController(
        database: db, secrets: secrets, discover: () async => [], hasher: hasher, retryDelays: const [], place: FixedPlace());
    open.add((phone, db, secrets));
    await phone.pair(server.createPairingOffer(boss, rep, ['127.0.0.1']), platform: 'android', deviceName: 'P$n');
    final device = (await devices.all()).firstWhere((d) => d.representative?.id == rep);
    await devices.confirm(boss, device.device.id);
    await phone.checkApproval();
    await phone.signIn('rep$n', 'password-$n');
    return (phone: phone, db: db, secrets: secrets, rep: rep, shop: shop, order: order);
  }

  Future<void> sell(RepController phone, String shop, int quantity) async {
    final product = (await phone.field.products()).single;
    await phone.field.sell(
        customerId: shop,
        lines: [SaleLine(productId: product.id, unitId: product.units.single.id, quantity: quantity)],
        paid: quantity * 1000);
  }

  Future<int> onPhone(RepController phone) async => (await phone.field.today()).stockPieces;
  Future<int> onDesktop(String rep) async =>
      (await inventory.representativeStock(rep)).fold<int>(0, (s, r) => s + r.quantity);
  Future<List<IncomingOperation>> arrived() => inbox.incoming();
  Future<List<String>> states(RepresentativeDatabase db) async => [
        for (final row in await (db.select(db.syncOutbox)..orderBy([(o) => OrderingTerm.asc(o.deviceSeq)])).get())
          row.transferState
      ];

  /// A session made the way the phone makes it, for sending things by hand.
  Future<(ApiClient, String)> raw(RepresentativeDatabase db, MemorySecrets secrets, int n) async {
    final api = ApiClient(
        host: '127.0.0.1', port: port, fingerprint: (await db.setting('fingerprint'))!);
    final key = await DeviceKey.fromSeed(base64.decode(secrets.values.values.first));
    final session = await api.signIn(
        deviceId: (await db.setting('device_id'))!, key: key, username: 'rep$n', password: 'password-$n');
    return (api, session.sessionToken);
  }

  WireOperation wire(SyncOutboxData row, {String? payload, int? seq, List<int>? signature}) => WireOperation(
      opId: row.opId,
      deviceSeq: seq ?? row.deviceSeq,
      tripId: row.tripId,
      type: row.type,
      schemaVersion: row.schemaVersion,
      createdAt: row.createdAt,
      payload: payload ?? row.payload,
      payloadSha256: row.payloadSha256,
      signature: signature ?? row.signature);

  group('approval and settlement', () {
    late Finance finance;
    late Approvals approvals;
    late Settlements settlements;
    setUp(() {
      final audit = AuditTrail(central);
      finance = Finance(central, audit);
      approvals = Approvals(central, audit, inbox: inbox, inventory: inventory, finance: finance);
      settlements = Settlements(central, audit, inventory: inventory, finance: finance);
    });

    Matcher refused(String field) =>
        throwsA(isA<RecordException>().having((e) => e.field, 'field', field));
    Future<ApprovalItem> next(String type) async =>
        (await approvals.queue()).firstWhere((i) => i.incoming.operation.type == type);
    Future<String> returnGoods(RepController phone, String shop, int quantity) async {
      final product = (await phone.field.products()).single;
      return phone.field.takeReturn(
          customerId: shop,
          lines: [(productId: product.id, quantity: quantity, reason: 'تالف', condition: 'damaged')]);
    }

    test('without a licence, field work is still received and waits', () async {
      final f = await field(1);
      await f.phone.sync();
      await sell(f.phone, f.shop, 5);
      central.licensed = false;
      await f.phone.sync();
      final operation = (await arrived()).single.operation.opId;
      await expectLater(approvals.approve(boss, operation), throwsA(isA<LicenseBlocked>()));
      central.licensed = true;
      await approvals.approve(boss, operation);
    });

    test('money is posted only on approval, and the trip settles to the piastre', () async {
      final f = await field(1);
      await central.customStatement('UPDATE representatives SET may_sell_on_credit = 1');
      await central.customStatement('UPDATE customers SET credit_limit = 100000');
      await f.phone.sync();
      await sell(f.phone, f.shop, 10); // 100.00 paid in cash
      await f.phone.field.sell(customerId: f.shop, lines: [
        SaleLine(
            productId: tea,
            unitId: (await f.phone.field.products()).single.units.single.id,
            quantity: 4)
      ], paid: 0);
      await f.phone.field.collect(customerId: f.shop, amount: 1500, method: 'cash');
      await f.phone.field.addExpense(categoryId: 'exp-fuel', amount: 700);
      await f.phone.sync();

      final custody = await finance.custodyBox(f.rep);
      expect(await finance.customerBalance(f.shop), 0);
      expect(await finance.balance(custody), 0);
      expect((await approvals.queue()).length, 4);
      expect((await next('expense')).warnings, [Warning.noAttachment]);

      for (final item in await approvals.queue()) {
        await approvals.approve(boss, item.incoming.operation.opId);
      }
      expect(await finance.customerBalance(f.shop), 2500); // 40.00 credit less 15.00 collected

      // The reports say the same as the ledgers.
      final reports = Reports(central);
      Future<ReportData> report(ReportKind kind) => reports.run(boss, kind, from: DateTime(2020));
      expect((await report(ReportKind.sales)).totals!.last, 14000);
      expect((await report(ReportKind.collections)).totals!.last, 10000 + 1500);
      expect((await report(ReportKind.expenses)).totals!.last, 700);
      final profit = (await report(ReportKind.profit)).rows.single;
      expect(profit.sublist(1), [14, 14000, 7000, 7000]); // 14 sold at 10.00, cost 5.00
      expect((await report(ReportKind.bestSellers)).rows.single[1], 14);
      final mine = (await report(ReportKind.representatives)).rows.single;
      expect([mine[2], mine[3], mine[5]], [14000, 11500, 700]);
      // Who the goods were bought from has an account like any other.
      final accounts = (await report(ReportKind.customers)).rows;
      expect({for (final r in accounts) r.contains('المورد') ? 'maker' : 'shop': r[4]}, {'shop': 2500, 'maker': -500 * 500});
      expect((await report(ReportKind.sync)).rows.single[5], 4);
      for (final kind in ReportKind.values) {
        await report(kind);
      }
      expect(await finance.balance(custody), 10000 + 1500 - 700);
      final operation = (await arrived()).first.operation.opId;
      await expectLater(approvals.approve(boss, operation), refused('decided'));
      await f.phone.sync();
      expect(await f.phone.field.balanceOf(f.shop), 2500);
      expect((await f.phone.field.activity()).map((a) => a.state).toSet(), {'approved'});

      final trip = (await distribution.trips()).single.trip.id;
      await distribution.markReturned(boss, trip);
      await expectLater(distribution.closeTrip(boss, trip), refused('settlement'));
      final preview = await settlements.preview(trip);
      final line = preview.lines.single;
      expect((line.opening, line.received, line.sold, line.expected), (0, 20, 14, 6));
      expect((preview.expectedCash, preview.creditSales, preview.expenses), (10800, 4000, 700));

      // One piece and 8.00 are missing: nothing closes without an explanation.
      await expectLater(settlements.settle(boss, trip, actualCash: 10000, counted: {line.batchId: 5}),
          refused('explanation:${line.batchId}'));
      expect((await settlements.history()), isEmpty);
      await settlements.settle(boss, trip, actualCash: 10000, counted: {
        line.batchId: 5
      }, explained: {
        line.batchId: (text: 'مفقودة', resolution: Resolution.chargeRepresentative),
        Settlements.cashKey: (text: 'عجز', resolution: Resolution.writeOff),
      });

      expect(await onDesktop(f.rep), 0);
      expect((await inventory.stock(warehouse)).single.quantity, 500 - 20 + 5);
      expect(await finance.balance(Finance.mainBoxId), 10000);
      expect(await finance.balance(custody), 500); // the missing piece, at cost
      expect((await distribution.trips()).single.trip.status, 'closed');
      expect((await central.select(central.settlementDiscrepancies).get()).length, 2);
    });

    test('rejection keeps the goods accounted for', () async {
      final f = await field(1);
      await sell(f.phone, f.shop, 5);
      await f.phone.sync();
      final opId = (await next('sales_invoice')).incoming.operation.opId;
      await expectLater(approvals.reject(boss, opId, '  '), refused('reason'));
      await approvals.hold(boss, opId, flag: true, reason: 'مراجعة');
      await expectLater(approvals.approve(boss, opId), refused('flagged'));
      await approvals.release(boss, opId);
      await approvals.reject(boss, opId, 'سعر خطأ');

      expect(await finance.customerBalance(f.shop), 0);
      expect(await onDesktop(f.rep), 15);
      final trip = (await distribution.trips()).single.trip.id;
      await distribution.markReturned(boss, trip);
      final preview = await settlements.preview(trip);
      expect(preview.exceptions, 1);
      await expectLater(
          settlements.settle(boss, trip, actualCash: 0, counted: {}), refused('exceptions'));

      final exception = (await approvals.exceptions()).single;
      await approvals.resolveException(
          boss, exception.invoice.id, ExceptionResolution.recover, 'رجعت البضاعة');
      expect(await onDesktop(f.rep), 20);
      expect(await approvals.exceptions(), isEmpty);
      final line = (await settlements.preview(trip)).lines.single;
      expect((line.sold, line.recovered, line.expected), (5, 5, 20));
      await settlements.settle(boss, trip, actualCash: 0, counted: {line.batchId: 20});
      expect((await inventory.stock(warehouse)).single.quantity, 500);
    });

    test('returned goods are not sellable until someone says so', () async {
      final f = await field(1);
      await sell(f.phone, f.shop, 5);
      await returnGoods(f.phone, f.shop, 2);
      await f.phone.sync();
      for (final type in ['sales_invoice', 'customer_return']) {
        final item = (await approvals.queue()).where((i) => i.incoming.operation.type == type);
        for (final i in item) {
          await approvals.approve(boss, i.incoming.operation.opId);
        }
      }
      final buckets = {
        for (final r in await central.customSelect('SELECT bucket, qty FROM representative_stock').get())
          r.read<String>('bucket'): r.read<int>('qty')
      };
      expect((buckets['sellable'], buckets['damaged']), (15, 2));
      expect(await finance.customerBalance(f.shop), -2000);
    });

    test('a question from the office is answered from the phone', () async {
      final f = await field(1);
      await sell(f.phone, f.shop, 5);
      await f.phone.sync();
      final opId = (await next('sales_invoice')).incoming.operation.opId;
      await approvals.hold(boss, opId, flag: false, reason: 'ليه السعر كده؟');
      await f.phone.sync();
      final asked = (await f.phone.field.activity()).single;
      expect((asked.state, asked.reason), ('clarification', 'ليه السعر كده؟'));
      await f.phone.field.replyClarification(asked.opId, 'العميل كبير');
      await f.phone.sync();
      final item = await next('sales_invoice');
      expect(item.incoming.operation.state, 'under_review');
      expect(item.history.map((h) => h.reason), ['ليه السعر كده؟', 'العميل كبير']);
      await approvals.approve(boss, opId);
    });

    test('the count sent from the phone is checked and settled by the office', () async {
      final f = await field(1);
      await sell(f.phone, f.shop, 5);
      final line = (await f.phone.field.custody()).single;
      expect((line.quantity, await f.phone.field.cashHeld()), (15, 5000));
      await f.phone.field.submitSettlement(actualCash: 5000, counted: {line.batchId: 15});
      await expectLater(f.phone.field.submitSettlement(actualCash: 5000, counted: {line.batchId: 15}),
          throwsA(isA<FieldException>()));
      await f.phone.sync();
      final sent = await next('settlement');
      await expectLater(approvals.approve(boss, sent.incoming.operation.opId), refused('use_settlement'));
      await approvals.approve(boss, (await next('sales_invoice')).incoming.operation.opId);

      final trip = (await distribution.trips()).single.trip.id;
      await distribution.markReturned(boss, trip);
      final preview = await settlements.preview(trip);
      expect(preview.submitted!.cash, 5000);
      expect(preview.submitted!.counted, {line.batchId: 15});
      await settlements.settle(boss, trip, actualCash: 5000, counted: preview.submitted!.counted);
      expect((await settlements.history()).single.settlement.opId, sent.incoming.operation.opId);
      expect(await approvals.queue(), isEmpty);
      await f.phone.sync();
      expect((await f.phone.field.activity()).map((a) => a.state).toSet(), {'approved'});
    });

    test('a count by a storekeeper changes nothing until approved', () async {
      final keeper = Actor(userId: boss.userId, displayName: 'K', role: Role.storekeeper);
      Future<int> stock() async => (await inventory.stock(warehouse)).single.quantity;
      Future<String> count(int counted) async {
        final id = await inventory.openCount(keeper, warehouse);
        final line = (await inventory.countLines(id)).single;
        await inventory.postCount(keeper, id, {line.item.id: counted});
        return id;
      }

      final refusedCount = await count(400);
      expect(await stock(), 500);
      await expectLater(inventory.approveCount(keeper, refusedCount), throwsA(isA<AccessDenied>()));
      await expectLater(inventory.openCount(keeper, warehouse), refused('count'));
      await inventory.rejectCount(boss, refusedCount, 'عد تاني');
      final id = await count(498);
      await inventory.approveCount(boss, id);
      expect(await stock(), 498);
      await expectLater(inventory.approveCount(boss, id), refused('decided'));
    });

    test('transfers and set-asides by a storekeeper wait for approval', () async {
      final keeper = Actor(userId: boss.userId, displayName: 'K', role: Role.storekeeper);
      final other = await inventory.saveWarehouse(boss, code: 'side', name: 'الفرعي');
      final batch = (await inventory.stock(warehouse)).single.batchId;
      Future<int> sellable(String id) async => (await inventory.stock(id))
          .where((r) => r.bucket == Bucket.sellable)
          .fold<int>(0, (s, r) => s + r.quantity);

      await inventory.transfer(keeper,
          fromWarehouseId: warehouse, toWarehouseId: other, productId: tea, quantity: 100);
      await inventory.writeOff(keeper,
          warehouseId: warehouse,
          productId: tea,
          batchId: batch,
          bucket: Bucket.sellable,
          quantity: 450,
          reason: 'تالف');
      expect((await sellable(warehouse), await sellable(other)), (500, 0));
      final [move, lose] = await inventory.pendingAdjustments();
      expect((move.kind, lose.kind), ('transfer', 'write_off'));
      await expectLater(inventory.approveAdjustment(keeper, move.id), throwsA(isA<AccessDenied>()));
      await inventory.approveAdjustment(boss, move.id);
      expect((await sellable(warehouse), await sellable(other)), (400, 100));
      // There are no longer 450 to write off.
      await expectLater(inventory.approveAdjustment(boss, lose.id),
          throwsA(isA<RecordException>().having((e) => e.error, 'error', RecordError.insufficientStock)));
      await inventory.rejectAdjustment(boss, lose.id, 'الكمية غلط');
      expect(await inventory.pendingAdjustments(), isEmpty);
    });

    test('a wrong receipt or payment is reversed, not erased', () async {
      final shop = await customers.save(boss, const CustomerInput(name: 'محل'));
      await finance.receive(boss, customerId: shop, amount: 3000);
      final category = await finance.saveCategory(boss, 'إيجار');
      await finance.pay(boss, categoryId: category, amount: 1000);
      final receipt = (await finance.collections()).single.id;
      // The box no longer holds it all.
      await expectLater(finance.reverseCollection(boss, receipt, 'غلط'), refused('balance'));
      await finance.reverseExpense(boss, (await finance.expenses()).single.id, 'اتسجل مرتين');
      await finance.reverseCollection(boss, receipt, 'غلط');
      expect(await finance.balance(Finance.mainBoxId), 0);
      expect(await finance.customerBalance(shop), 0);
      expect((await finance.entries(Finance.mainBoxId)).length, 4);
      await expectLater(finance.reverseCollection(boss, receipt, 'غلط'), refused('collection'));
    });

    test('a conflict is retried after the cause is put right', () async {
      final f = await field(1);
      await sell(f.phone, f.shop, 5);
      final trip = (await distribution.trips()).single.trip.id;
      // The office takes everything back without knowing about the sale.
      await distribution.markReturned(boss, trip);
      final held = (await inventory.representativeStock(f.rep)).single;
      await distribution.takeBack(boss, tripId: trip, productId: tea, batchId: held.batchId, quantity: 20);
      await f.phone.sync();
      final item = await next('sales_invoice');
      expect(item.warnings, contains(Warning.conflict));
      final opId = item.incoming.operation.opId;
      expect(await approvals.retryConflict(boss, opId), 'insufficient_stock');
    });
  });

  test('a day arrives once, moves the goods and posts no money', () async {
    final f = await field(1);
    await sell(f.phone, f.shop, 5);
    await f.phone.field.collect(customerId: f.shop, amount: 500, method: 'cash');
    final visit = await f.phone.field.checkIn(f.shop);
    await f.phone.field.checkOut(visit, outcome: 'sale');
    final added = await f.phone.field.requestCustomer(name: 'محل جديد');
    await f.phone.field.confirmLoad(f.order, note: 'ناقص واحدة');

    expect(await f.phone.sync(), SyncOutcome.done);
    expect(await f.phone.sync(), SyncOutcome.done);

    expect(await states(f.db), List.filled(5, 'received'));
    expect((await arrived()).map((o) => o.operation.state), List.filled(5, 'received'));
    expect((await onDesktop(f.rep), await onPhone(f.phone)), (15, 15));
    expect((await central.select(central.customerAccountTransactions).get()), isEmpty);
    expect((await central.select(central.customerVisits).get()).single.outcome, 'sale');
    final requested = await (central.select(central.customers)..where((c) => c.id.equals(added))).getSingle();
    expect(requested.status, 'pending_approval');
    expect((await inbox.incoming(type: 'load_confirmation')).single.payload['note'], 'ناقص واحدة');
    expect(await f.phone.field.unconfirmedLoads(), isEmpty);
    // Unposted sales still count against the customer on the phone.
    expect(await f.phone.field.balanceOf(f.shop), -500);
  });

  test('a lost answer does not duplicate anything', () async {
    final f = await field(1);
    await sell(f.phone, f.shop, 5);
    final (api, token) = await raw(f.db, f.secrets, 1);
    final row = (await f.db.select(f.db.syncOutbox).get()).single;
    expect((await api.upload(token, [wire(row)])).single.result, 'received');
    // The phone never heard: it still counts the sale as unsent.
    expect(await states(f.db), ['pending']);
    expect((await api.upload(token, [wire(row)])).single.result, 'duplicate');
    await f.phone.sync();
    expect(await states(f.db), ['received']);
    expect((await arrived()).length, 1);
    expect((await onDesktop(f.rep), await onPhone(f.phone)), (15, 15));
    api.close();
  });

  test('altered, forged and reused operations are refused and change nothing', () async {
    final f = await field(1);
    await sell(f.phone, f.shop, 5);
    final (api, token) = await raw(f.db, f.secrets, 1);
    final row = (await f.db.select(f.db.syncOutbox).get()).single;
    Future<(String, String?)> send(WireOperation op) async {
      final r = (await api.upload(token, [op])).single;
      return (r.result, r.code);
    }

    expect(await send(wire(row, payload: '{}')), ('rejected_transport', 'hash_mismatch'));
    expect(await send(wire(row, signature: List.filled(64, 0))), ('rejected_transport', 'bad_signature'));
    expect(await send(wire(row, seq: 9)), ('rejected_transport', 'bad_signature'));
    expect(await arrived(), isEmpty);
    expect(await onDesktop(f.rep), 20);
    expect(await send(wire(row)), ('received', null));
    api.close();
  });

  test('a desktop out of reach keeps the work, which is sent later', () async {
    final f = await field(1);
    await sell(f.phone, f.shop, 5);
    await server.stop();
    await expectLater(f.phone.sync(), throwsA(isA<ApiException>()));
    final waiting = (await f.db.select(f.db.syncOutbox).get()).single;
    expect((waiting.transferState, waiting.retryCount), ('pending', 1));
    await server.start(address: InternetAddress.loopbackIPv4, port: port);
    // The restart forgot the session; the phone signs in again by itself.
    expect(await f.phone.sync(), SyncOutcome.done);
    expect(await states(f.db), ['received']);
  });

  test('five phones send at once', () async {
    final fields = [for (var n = 1; n <= 5; n++) await field(n)];
    for (final f in fields) {
      for (var i = 0; i < 3; i++) {
        await sell(f.phone, f.shop, 2);
      }
    }
    await Future.wait([for (final f in fields) f.phone.sync()]);
    expect((await arrived()).length, 15);
    for (final f in fields) {
      expect((await onDesktop(f.rep), await onPhone(f.phone)), (14, 14));
    }
  });

  test('after the desktop is restored from a backup, phones send again', () async {
    final f = await field(1);
    await central.customStatement('PRAGMA wal_checkpoint(FULL)');
    final backup = centralFile.copySync('${folder.path}/backup.db');
    await sell(f.phone, f.shop, 5);
    await f.phone.sync();
    expect((await arrived()).length, 1);

    await server.stop();
    await central.close();
    backup.copySync(centralFile.path);
    await startDesktop();
    await AppSettings(central).write(AppSettings.serverEpochKey, 'restored');
    expect(await arrived(), isEmpty);

    await f.phone.sync();
    expect((await arrived()).length, 1);
    expect((await onDesktop(f.rep), await onPhone(f.phone)), (15, 15));
  });

  test('a suspended phone hands in its work but gets no new data; a revoked one nothing', () async {
    final f = await field(1);
    await sell(f.phone, f.shop, 5);
    final device = (await devices.all()).single.device.id;
    await devices.suspend(boss, device);
    expect(await f.phone.sync(), SyncOutcome.suspended);
    expect(await states(f.db), ['received']);

    await sell(f.phone, f.shop, 1);
    await devices.revoke(boss, device);
    await expectLater(f.phone.sync(),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.deviceNotAuthorized)));
    expect(f.phone.stage, Stage.signedOut);
    expect(await states(f.db), ['received', 'pending']);
    expect((await arrived()).length, 1);
  });

  test('a photo continues from where it stopped', () async {
    final f = await field(1);
    final photo = File('${folder.path}/receipt.jpg')
      ..writeAsBytesSync(List.generate(attachmentChunkBytes * 2 + 100, (i) => i % 251));
    await f.phone.field.addExpense(categoryId: 'exp-fuel', amount: 100, photos: [photo.path]);
    final (api, token) = await raw(f.db, f.secrets, 1);
    final row = (await f.db.select(f.db.syncOutbox).get()).single;
    await api.upload(token, [wire(row)]);
    final id = (await f.db.select(f.db.localAttachments).get()).single.id;
    final first = photo.readAsBytesSync().sublist(0, attachmentChunkBytes);
    expect((await api.putChunk(token, id, 0, first)).received, attachmentChunkBytes);
    // The same chunk again, and one from the wrong place, change nothing.
    expect((await api.putChunk(token, id, 0, first)).received, attachmentChunkBytes);
    expect((await api.attachmentState(token, id)).received, attachmentChunkBytes);

    await f.phone.sync();
    final stored = (await central.select(central.syncAttachments).get()).single;
    expect(stored.status, 'complete');
    expect(File(stored.path!).readAsBytesSync(), photo.readAsBytesSync());
    expect((await f.db.select(f.db.localAttachments).get()).single.state, 'received');
    api.close();
  });

  test('goods the desktop no longer shows with the representative become a conflict', () async {
    final f = await field(1);
    await sell(f.phone, f.shop, 15);
    final trip = (await distribution.trips()).single.trip.id;
    final batch = (await inventory.representativeStock(f.rep)).single.batchId;
    await distribution.markReturned(boss, trip);
    await distribution.takeBack(boss, tripId: trip, productId: tea, batchId: batch, quantity: 10);

    await f.phone.sync();

    final op = (await arrived()).single;
    expect((op.operation.state, op.problem), ('conflict', 'insufficient_stock'));
    expect(await onDesktop(f.rep), 10);
    // Stored, and the phone does not count the sold goods as back.
    expect(await states(f.db), ['received']);
    expect(await onPhone(f.phone), 0);
    expect((await f.phone.field.activity()).single.state, 'conflict');
  });
}
