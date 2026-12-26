import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:test/test.dart';

import 'office_world.dart';


/// What the pages of the program read, for someone who may open them.
Future<Map<String, Object?>> _pages(DesktopDatabase db, Actor a) async {
  final audit = AuditTrail(db);
  final catalog = Catalog(db, audit), customers = CustomerBook(db, audit), finance = Finance(db, audit);
  final inventory = Inventory(db, audit, catalog);
  final distribution = Distribution(db, audit, inventory);
  final office = OfficeInvoices(db, audit, distribution: distribution, finance: finance);
  final inbox = Inbox(db, audit, inventory, attachments: Directory('/nowhere'));
  final approvals = Approvals(db, audit, inbox: inbox, inventory: inventory, finance: finance);
  final settlements = Settlements(db, audit, finance: finance, inventory: inventory);
  final accounts = Accounts(db, audit), reports = Reports(db), devices = DeviceRegistry(db, audit);
  bool may(Permission p) => a.may(p);
  final from = DateTime.now().subtract(const Duration(days: 20)), to = DateTime.now();
  final pages = <String, Object?>{};

  final figures = await Dashboard(db).load();
  pages['dashboard'] = [
    if (may(Permission.costsView)) figures.inventoryValue,
    if (may(Permission.salesView)) (figures.todaySales, figures.monthSales, figures.todayCollections),
    if (may(Permission.approvalsDecide)) figures.pendingApprovals,
    if (may(Permission.tripsManage)) figures.activeTrips,
    if (may(Permission.stockView)) (figures.lowStock, figures.expiring),
  ];
  pages['notices'] = [
    for (final n in await Notices(db).load(a)) if (n.kind != NoticeKind.noBackup) n
  ];
  pages['paper'] = await AppSettings(db).paperHead().then((h) => (h.line, h.logo));

  if (may(Permission.salesView)) {
    final invoices = await finance.invoiceList();
    pages['invoices'] = invoices;
    for (final v in invoices) {
      pages['invoice ${v.invoice.number}'] = await finance.invoiceLines(v.invoice.id);
      final p = await office.paper(v.invoice.id);
      pages['paper ${v.invoice.number}'] = (
        p.invoice, p.customer, p.paid, p.warehouse, p.representative, await finance.customerBalance(v.invoice.customerId) //
      );
    }
    pages['days'] = await reports.salesByDay(a, from: from, to: to);
  }
  // The page of each invoice and return, whole.
  for (final kind in PaperKind.values.where((k) => may(k.views))) {
    final papers = await office.papers(kind);
    pages['papers ${kind.name}'] = papers;
    for (final x in papers) {
      final d = await office.open(kind, x.id);
      pages['${kind.name} ${x.number}'] = '$d';
    }
  }
  if (may(Permission.purchasesView)) {
    final receipts = await inventory.receipts();
    pages['receipts'] = receipts;
    for (final r in receipts) {
      final d = await inventory.receipt(r.number);
      pages['receipt ${r.number}'] = (
        d.at, d.supplierId, d.warehouseId, //
        [for (final l in d.lines) (l.product, l.unit, l.line.productId, l.line.quantity, l.line.unitCost, l.line.batchNo)]
      );
    }
    pages['suppliers'] = await inventory.supplierList(includeArchived: true);
    pages['paid'] = await finance.paidToSuppliers(from: from, to: to);
  }
  if (may(Permission.purchasesView) || may(Permission.financeManage)) {
    for (final x in await inventory.suppliers()) {
      pages['supplier ${x.name}'] = _statement(await finance.supplierStatement(x.id));
    }
  }
  if (may(Permission.customersView)) {
    final list = await customers.list(includeArchived: true);
    pages['customers'] = list;
    for (final c in list) {
      pages['customer ${c.customer.name}'] = _statement(await finance.customerStatement(c.customer.id));
      pages['opening ${c.customer.name}'] = await customers.openingBalance(c.customer.id);
    }
  }
  if (may(Permission.financeManage)) {
    final boxes = await finance.boxes();
    pages['boxes'] = boxes;
    for (final b in boxes) {
      pages['box ${b.id}'] = await finance.entries(b.id);
    }
    pages['money'] = [
      await finance.collections(), await finance.expenses(), await finance.vouchers(), //
      await finance.categories(includeArchived: true), await customers.list(includeArchived: true),
      await inventory.supplierList(includeArchived: true), await inventory.sellers(), await settlements.history(),
    ];
  }
  if (may(Permission.productsView)) {
    final list = await catalog.list(includeArchived: true);
    pages['products'] = list;
    for (final p in list) {
      pages['units ${p.product.sku}'] = await catalog.unitsOf(p.product.id);
    }
  }
  if (may(Permission.stockView)) {
    for (final w in await inventory.warehouses(includeArchived: true)) {
      pages['stock ${w.name}'] = (await inventory.stock(w.id), await inventory.availableIn(w.id));
    }
    final counts = await inventory.counts();
    pages['counts'] = [for (final c in counts) (c, await inventory.countLines(c.id))];
  }
  if (may(Permission.reportsView) && may(Permission.salesView)) {
    for (final p in await catalog.products()) {
      final m = await inventory.productMovement(p.id);
      // What it was bought for shows only to those who see purchases.
      pages['movement ${p.sku}'] = (
        m.before, m.balance, //
        [
          for (final l in m.lines)
            may(Permission.purchasesView) || l.entry != ProductEntry.purchase && l.entry != ProductEntry.sentBack ? '$l' : (l.at, l.number, l.change, l.balance)
        ]
      );
    }
  }
  if (may(Permission.costsView)) {
    pages['valuation'] = await inventory.valuation();
  }
  for (final kind in ReportKind.values) {
    if (!may(Permission.reportsView) || !may(kind.permission)) continue;
    final r = await reports.run(a, kind);
    // The log is cut short on the phone.
    pages['report ${kind.name}'] = (r.rows, r.totals);
  }
  if (may(Permission.tripsManage)) {
    final trips = await distribution.trips();
    pages['trips'] = trips;
    pages['routes'] = [
      for (final r in await distribution.routes(includeArchived: true)) (r, await distribution.routeCustomers(r.id))
    ];
    for (final t in trips) {
      final order = await distribution.openOrder(t.trip.id);
      pages['trip ${t.trip.number}'] = [
        await distribution.tripCustomers(t.trip.id), order, if (order != null) await distribution.lines(order.id), //
        await inventory.representativeStock(t.trip.representativeId), await distribution.handovers(t.trip.id),
        await office.ofTrip(t.trip.id), _operations(await inbox.incoming(tripId: t.trip.id)),
      ];
      if (may(Permission.financeManage) && t.trip.status == 'returned') {
        pages['settlement ${t.trip.number}'] = await settlements.preview(t.trip.id);
      }
    }
  }
  if (may(Permission.approvalsDecide)) {
    pages['approvals'] = [
      for (final i in await approvals.queue())
        (_operations([i.incoming]), i.customer, i.productNames, i.warnings.map((w) => '$w').toList(), i.trip, i.related, i.history)
    ];
    pages['approvals of stock'] = (await inventory.pendingAdjustments(), await approvals.exceptions());
    pages['incoming'] = _operations(await inbox.incoming());
  }
  if (may(Permission.devicesManage)) {
    pages['devices'] = [
      for (final d in await devices.all())
        (d.device.deviceCode, d.device.name, d.device.status, d.representative, d.user.displayName, d.user.username)
    ];
  }
  if (may(Permission.usersManage)) {
    pages['users'] = [
      for (final u in await accounts.officeUsers())
        (u.id, u.username, u.displayName, u.roleId, u.isActive, u.signsInFrom, permissionsOf(u))
    ];
  }
  if (may(Permission.auditView)) {
    pages['audit'] = [for (final e in await audit.entries()) (e.entry.seq, e.entry.action, e.entry.at, e.user)];
  }
  return pages;
}

Object _statement(Statement s) => (s.before, s.debit, s.credit, s.balance, s.lines);

/// Without the signature, which proves something to the desktop only.
Object _operations(List<IncomingOperation> list) => [
      for (final o in list)
        (o.operation.opId, o.operation.type, o.operation.state, o.operation.receivedAt, o.representative, o.deviceCode, //
            o.payload, o.problem, o.attachments, o.attachmentsComplete)
    ];

void main() {
  useBundledSqlite();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late DesktopDatabase office, phone;
  late OfficeCopy copies;
  late User owner;
  late Accounts accounts;

  setUpAll(() async {
    office = memoryDesktop();
    phone = memoryDesktop();
    copies = OfficeCopy(office);
    accounts = Accounts(office, AuditTrail(office), hasher: cheapHasher);
    await fillSampleWork(office, arabic: true, business: 'محل التجربة', hasher: cheapHasher);
    await fieldWork(office);
    owner = (await accounts.officeUsers()).firstWhere((u) => u.roleId == 'owner');
  });
  tearDownAll(() async {
    await office.close();
    await phone.close();
  });

  Future<Map<String, Object?>> copyFor(User user) async => jsonDecode(
      utf8.decode(gzip.decode((await copies.forUser(user)).packed))) as Map<String, Object?>;
  User as(Role role, [Set<Permission>? chosen]) => owner.copyWith(
      id: 'someone', username: 'someone', roleId: role.code, permissions: Value(chosen?.map((p) => p.code).join(' ')));

  /// The same person looking at both.
  Future<Map<String, Object?>> compare(User user) async {
    final copy = await copyFor(user);
    await OfficeCopy.put(phone, copy);
    final who = OfficeCopy.actorIn(copy);
    expect(who.permissions, permissionsOf(user));
    final there = await _pages(office, actorOf(user)), here = await _pages(phone, who);
    expect(here.keys, there.keys);
    final seen = <String>[];
    for (final page in there.keys) {
      final text = '${there[page]}';
      if (text.contains('Instance of')) fail('$page: $text');
      if ('${here[page]}' != text) seen.add(
          '$page\n  office: $text\n  phone:  ${here[page]}');
    }
    expect(seen, isEmpty, reason: '${who.role.code} ${user.permissions}');
    return copy;
  }

  test('every table is either taken or known to stay', () {
    final all = {for (final t in office.allTables) t.actualTableName};
    expect(copies.considered.union(OfficeCopy.never), all);
    expect(copies.considered.intersection(OfficeCopy.never), isEmpty);
  });

  for (final role in [Role.owner, ...Role.staff]) {
    test('a ${role.code} reads the same on the phone', () => compare(role == Role.owner ? owner : as(role)));
  }

  test('whoever may do one thing reads the same on the phone', () async {
    for (final p in Permission.values.where((p) => p.forStaff)) {
      await compare(as(Role.seller, staffPermissions([p])));
      // The reports are open to two permissions together.
      await compare(as(Role.seller, staffPermissions([p, Permission.reportsView])));
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('any mixture of permissions reads the same on the phone', () async {
    final random = Random(7);
    for (var i = 0; i < 25; i++) {
      await compare(as(Role.seller, staffPermissions(Permission.values.where((_) => random.nextBool()))));
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('what someone may not see is not sent', () async {
    Future<Map<String, List<Map<String, Object?>>>> sent(User user) async => {
          for (final t in ((await copyFor(user))['tables']! as List).cast<Map<String, Object?>>())
            t['table']! as String: [
              for (final row in (t['rows']! as List).cast<List<Object?>>())
                Map.fromIterables((t['columns']! as List).cast<String>(), row)
            ]
        };
    final everything = await sent(owner);
    final text = jsonEncode(everything);
    for (final u in await office.select(office.users).get()) {
      expect(text, isNot(contains(u.passwordHash)));
    }
    expect(everything['application_settings']!.map((r) => r['key']), isNot(contains(contains('key'))));
    expect(text, isNot(contains('PRIVATE KEY')));

    final seller = await sent(as(Role.seller, staffPermissions([Permission.salesManage])));
    expect(seller['inventory_movements'] ?? [], isEmpty);
    expect(seller['product_prices']!.map((r) => r['kind']).toSet(), everyElement(isNot('purchase')));
    expect(seller['suppliers']!.map((r) => r['phone']).toSet(), {null});
    expect(seller['cash_transactions'], isNull);

    final store = await sent(as(Role.storekeeper, {Permission.stockView}));
    expect(store['inventory_movements']!.map((r) => r['unit_cost_u']).toSet(), {null});
    expect(store['sales_invoices'], isNull);
    expect(store['customers']!.map((r) => (r['phone'], r['credit_limit'])).toSet(), {(null, 0)});
    expect(store.containsKey('customer_account_transactions'), isFalse);

    final counting = await sent(as(Role.storekeeper, {Permission.stockView, Permission.reportsView}));
    expect(counting['sales_invoices']!.map((r) => (r['customer_id'], r['total'])).toSet(), {('', 0)});
    expect(counting['sales_invoice_items']!.map((r) => r['line_total']).toSet(), {0});

    final nobody = await sent(as(Role.seller, {}));
    expect(nobody.keys, {'application_settings', 'users'});
    expect({for (final u in nobody['users']!) (u['username'], u['id'])}, everyElement(predicate((Object? r) => r is (Object?, Object?) && r.$1 == r.$2)));
  });

  test('the copy is for reading, and a broken one changes nothing', () async {
    final copy = await copyFor(owner);
    await OfficeCopy.put(phone, copy);
    await expectLater(
        Catalog(phone, AuditTrail(phone)).saveBrand(actorOf(owner), 'ماركة'), throwsA(anything));
    final before = '${await _pages(phone, actorOf(owner))}';
    final tables = (copy['tables']! as List).cast<Map<String, Object?>>();
    await expectLater(
        OfficeCopy.put(phone, {
          ...copy,
          'tables': [...tables, tables.firstWhere((t) => t['table'] == 'products')]
        }),
        throwsA(anything));
    expect('${await _pages(phone, actorOf(owner))}', before);
    await expectLater(OfficeCopy.put(phone, {...copy, 'schema': 5}), throwsA(isA<CopyVersionException>()));
    expect(await phone.customSelect("SELECT name FROM sqlite_master WHERE type = 'trigger'").get(), hasLength(
        (await office.customSelect("SELECT name FROM sqlite_master WHERE type = 'trigger'").get()).length));
  });

  test('it is made again only when something was written', () async {
    final first = await copies.forUser(owner);
    expect(identical(await copies.forUser(owner), first), isTrue);
    await Catalog(office, AuditTrail(office)).saveBrand(actorOf(owner), 'ماركة أخرى');
    expect((await copies.forUser(owner)).mark, isNot(first.mark));
  });
}
