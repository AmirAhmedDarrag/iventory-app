import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:khazanti_desktop/src/app.dart';
import 'package:khazanti_desktop/src/phone.dart';
import 'package:khazanti_desktop/src/screens/pages.dart';
import 'package:khazanti_desktop/src/screens/phone_nav.dart';
import 'package:khazanti_desktop/src/services.dart';
import 'package:khazanti_desktop/src/state.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_server/khazanti_server.dart';

import '../../../packages/data/test/office_world.dart' show World;

class MemorySecrets implements SecretStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

/// The office's computer, with invented work, reached over the network as from
/// any phone.
class Office {
  Office._(this.db, this.accounts, this.devices, this.owner, this.server, this.entering);

  static Future<Office> open() async {
    final db = memoryDesktop(), audit = AuditTrail(db), settings = AppSettings(db);
    const hasher = PasswordHasher.mobile();
    await fillSampleWork(db, arabic: true, business: 'محل التجربة', hasher: hasher);
    final accounts = Accounts(db, audit, hasher: hasher);
    final devices = DeviceRegistry(db, audit);
    final entering = Entering.over(db, audit);
    final server = LocalServer(
        certificate: await ServerCertificate.loadOrCreate(settings),
        accounts: accounts,
        devices: devices,
        settings: settings,
        audit: audit,
        entries: EntryDesk(db, audit, entering),
        snapshots: FieldSnapshot(db),
        copies: OfficeCopy(db),
        inbox: Inbox(db, audit, Inventory(db, audit, Catalog(db, audit)), attachments: Directory.systemTemp));
    await server.start(address: InternetAddress.loopbackIPv4, port: 0);
    final owner = await (db.select(db.users)..where((u) => u.roleId.equals(Role.owner.code))).getSingle();
    return Office._(db, accounts, devices, actorOf(owner), server, entering);
  }

  final DesktopDatabase db;
  final Accounts accounts;
  final DeviceRegistry devices;
  final Actor owner;
  final LocalServer server;

  /// What is entered at the computer itself.
  final Entering entering;

  Future<String> code(String userId) async => server.createOfficeOffer(owner, userId, ['127.0.0.1']).encode();

  Future<String> asking() async =>
      (await devices.all()).firstWhere((d) => d.device.status == DeviceStatus.pending.name).device.id;
}

/// The whole program at the size of a phone, paired with a computer. Runs on a
/// computer too, at a phone's size. Nothing may overflow.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('every page on a phone', (tester) async {
    const s = Strings(Locale('ar'));
    final onDevice = Platform.isAndroid;
    pretendPhone(phone: true);
    if (!onDevice) debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final directory = Directory.systemTemp.createTempSync('khazanti_phone');
    final secrets = MemorySecrets();
    final office = await Office.open();
    if (!onDevice) {
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('khazanti/camera'), (call) async => 'Test phone');
    }
    final boundary = GlobalKey();
    void size(double width, double height) {
      if (onDevice) return;
      final ratio = tester.view.devicePixelRatio;
      tester.view.physicalSize = Size(width, height) * ratio;
      tester.view.padding = FakeViewPadding(top: 28 * ratio, bottom: 20 * ratio);
      tester.view.viewPadding = tester.view.padding;
    }

    size(390, 844);
    await tester.pumpWidget(RepaintBoundary(
      key: boundary,
      child: ProviderScope(
        overrides: [
          servicesProvider
              .overrideWith((ref) => Services.openCopy(directory: directory, secrets: secrets, discover: () async => [])),
        ],
        child: const DesktopApp(),
      ),
    ));
    // A picture of the page that did not show what was waited for.
    Future<void> Function(String)? picture;
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 150 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      if (finder.evaluate().isEmpty) await picture?.call('failed');
      expect(finder, findsWidgets);
    }

    final faults = <String>[];
    Future<void> shot(String name) async {
      await tester.pumpAndSettle();
      if (tester.takeException() case final Object fault) faults.add('$name: ${'$fault'.split('\n').first}');
      final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${Directory.systemTemp.path}/khazanti-phone-$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }

    picture = shot;

    Future<void> type(String label, String text) =>
        tester.enterText(find.widgetWithText(TextField, label), text);
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder.last);
      await tester.pumpAndSettle();
      await tester.tap(finder.last);
      await tester.pump(const Duration(milliseconds: 300));
    }

    // An update may be under way, or one may have come that is not shown yet.
    Future<void> reload() async {
      final button = find.widgetWithText(TextButton, s.reload);
      for (var i = 0; i < 100 && button.evaluate().isEmpty; i++) {
        final fresh = find.widgetWithText(TextButton, s.showNew);
        if (fresh.evaluate().isNotEmpty) await tester.tap(fresh);
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tap(button);
    }

    Future<void> pair(String userId, {bool look = false}) async {
      await waitFor(find.text(s.pairOfficeTitle));
      if (look) await shot('pair');
      await type(s.pasteCode, await office.code(userId));
      await tap(find.widgetWithText(OutlinedButton, s.pair));
      await waitFor(find.text(s.confirmFingerprint));
      if (look) await shot('pair-confirm');
      await tap(find.widgetWithText(FilledButton, s.pair));
      await waitFor(find.text(s.waitingApproval));
      await office.devices.confirm(office.owner, await office.asking());
      await waitFor(find.widgetWithText(FilledButton, s.signIn));
    }

    Future<void> enter(String username, String password) async {
      await type(s.username, username);
      await type(s.password, password);
      await tap(find.widgetWithText(FilledButton, s.signIn));
    }

    // Nobody is on the phone until the computer lets them in.
    await waitFor(find.text(s.pairOfficeTitle));
    await type(s.pasteCode, 'not a code');
    await tap(find.widgetWithText(OutlinedButton, s.pair));
    await waitFor(find.text(s.invalidPairingCode));
    await pair(office.owner.userId, look: true);
    await enter('sample-office', 'wrong-password');
    await waitFor(find.text(s.badCredentials));
    await shot('sign-in');
    await enter('sample-office', sampleOfficePassword);
    await waitFor(find.byType(PhoneNav));
    await waitFor(find.text(s.marketDebt));
    final container = ProviderScope.containerOf(tester.element(find.byType(DesktopApp)));
    final places = container.read(placeProvider.notifier);
    final owner = container.read(sessionProvider)!;

    Future<void> all(String look) async {
      // While one part of this is being worked on; the whole is run in the end.
      if (const bool.fromEnvironment('quick')) return;
      for (final place in DeskPlace.values.where((p) => p.openTo(owner))) {
        places.open(place);
        await tester.pump(const Duration(milliseconds: 400));
        await shot('$look-${place.name}');
      }
    }

    Future<void> dialog(String name, DeskPlace place, Finder open) async {
      places.open(place);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(open.first);
      await tester.pump(const Duration(milliseconds: 400));
      await shot(name);
      // The last page or form opened over the others.
      final back = find.byType(BackButton), close = find.byTooltip(s.close);
      final way = back.evaluate().isEmpty ? close : back;
      if (way.evaluate().isNotEmpty) await tester.tap(way.last);
      await tester.pumpAndSettle();
    }

    await all('ar');
    await tester.tap(find.text(s.more).last);
    await shot('more');
    Navigator.of(tester.element(find.text(s.signOut))).pop();
    await tester.pumpAndSettle();

    // What is entered from a phone is offered there, and the rest is not.
    for (final (place, entry, offered) in [
      (DeskPlace.products, s.addProduct, true),
      (DeskPlace.customers, s.addCustomer, true),
      (DeskPlace.finance, s.customerIn, true),
      (DeskPlace.users, s.addStaff, false),
      (DeskPlace.stock, s.addWarehouse, true),
      (DeskPlace.distribution, s.newTrip, true),
    ]) {
      places.open(place);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text(entry), offered ? findsWidgets : findsNothing, reason: entry);
    }
    await dialog('trip', DeskPlace.distribution, find.text('أحمد سمير'));
    await dialog('movement', DeskPlace.valuation, find.text('أرز 5 كجم'));
    await dialog('statement', DeskPlace.customers, find.text(s.statement));

    // Each kind of invoice opens to be read, printed and put right.
    for (final (name, place, returned) in [
      if (!const bool.fromEnvironment('quick')) ...[
      ('sale', DeskPlace.sales, false),
      ('sale-return', DeskPlace.sales, true),
      ('purchase', DeskPlace.purchases, false),
      ('purchase-return', DeskPlace.purchases, true),
      ],
    ]) {
      places.open(place);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tap(find.text(s.thisYear));
      await tester.pumpAndSettle();
      await tap(find.text(returned ? s.returnsWord : s.invoicesWord));
      await tester.pumpAndSettle();
      final numbers = find.textContaining(RegExp(switch (name) {
        'sale' => 'INV-0',
        'sale-return' => 'RET-0',
        'purchase' => 'RCV-0',
        _ => 'PRT-0',
      }));
      expect(numbers, findsWidgets, reason: name);
      await tap(numbers);
      await waitFor(find.text(returned ? s.returnNumber : s.paperNumber));
      await shot('paper-$name');
      expect(find.byTooltip(s.findWord), findsOneWidget);
      if (name == 'sale') {
        await tester.tap(find.byTooltip(s.findWord));
        await waitFor(find.byKey(const ValueKey('find-paper')));
        await shot('paper-find');
        await tester.tap(find.text(s.cancel));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byType(BackButton).last);
      await tester.pumpAndSettle();
    }

    // ---------------------------------------------------------- Entering
    final services = container.read(servicesProvider).requireValue, link = services.link!;
    Future<void> settled(bool Function() done, String what) async {
      for (var i = 0; i < 150 && !done(); i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(done(), isTrue, reason: '$what ${link.counts}');
      await tester.pumpAndSettle();
    }

    Future<void> begin(String action) async {
      await tester.tap(find.descendant(of: find.byType(PhoneNav), matching: find.byIcon(Icons.add)));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, action));
      await tester.pumpAndSettle();
    }

    Future<void> pick(String field, String text) async {
      final input = find.descendant(of: find.byKey(ValueKey(field)), matching: find.byType(TextField));
      await tester.ensureVisible(input);
      await tester.tap(input);
      await tester.pumpAndSettle();
      await tester.enterText(input, text);
      await tester.pumpAndSettle();
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
    }

    Future<void> leave() async {
      await tester.tap(find.byType(BackButton).last);
      await tester.pumpAndSettle();
    }

    Future<void> sale(String customer, String product, int quantity, {String? look}) async {
      await begin(s.newOfficeSale);
      await waitFor(find.text(s.newSaleInvoice));
      await pick('party', customer);
      await pick('product', product);
      await tester.enterText(find.byKey(ValueKey('${s.quantity}-0')), '$quantity');
      await tester.pumpAndSettle();
      if (look != null) await shot(look);
      await tap(find.text(s.savePaper));
      await waitFor(find.text(s.savedNow));
      if (look != null) await shot('$look-saved');
      await leave();
    }

    Future<List<PaperSummary>> sales(DesktopDatabase db) async =>
        [for (final p in await Entering.over(db, AuditTrail(db)).office.papers(PaperKind.sale)) if (p.number.startsWith('INV-D')) p];

    final supplier = (await Inventory(office.db, AuditTrail(office.db), office.entering.catalog).suppliers())
        .firstWhere((x) => x.name != openingStockSupplier)
        .name;
    // At once, while the computer is there.
    await sale('السلام', 'شا', 2, look: 'enter-sale');
    await settled(() => link.counts.waiting == 0 && !link.refreshing, 'sale');
    final there = (await sales(office.db)).single, here = (await sales(services.database)).single;
    expect((there.number, there.total, there.id), (here.number, here.total, here.id));
    expect(there.number, matches(RegExp(r'^INV-D\d+-000001$')));

    // Something new to sell, and the goods of it bought.
    places.open(DeskPlace.products);
    await tester.pumpAndSettle();
    await tap(find.text(s.addProduct));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'D01-001'), findsOneWidget);
    await type(s.nameArabic, 'مناديل مطبخ');
    await tap(find.text(s.baseUnit));
    await tester.pumpAndSettle();
    await tester.tap(find.text('قطعة').last);
    await tester.pumpAndSettle();
    await type(s.salePrice, '25');
    await shot('enter-product');
    await tap(find.widgetWithText(FilledButton, s.save));
    await settled(() => link.counts.waiting == 0 && !link.refreshing, 'product');
    await begin(s.newPurchase);
    await pick('party', supplier);
    await pick('product', 'مناديل');
    await tester.enterText(find.byKey(ValueKey('${s.quantity}-0')), '10');
    await tester.enterText(find.byKey(ValueKey('${s.unitCost}-0')), '18');
    await tester.pumpAndSettle();
    await shot('enter-purchase');
    await tap(find.text(s.savePaper));
    await waitFor(find.text(s.savedNow));
    await leave();
    await settled(() => link.counts.waiting == 0 && !link.refreshing, 'purchase');
    expect(link.counts.refused, 0);
    final tissues = (await office.entering.catalog.list(search: 'مناديل')).single;
    expect((tissues.product.sku, tissues.available, tissues.price), ('D01-001', 10, 2500));

    // Without the network everything goes on, and waits.
    final port = office.server.port;
    await office.server.stop();
    places.open(DeskPlace.customers);
    await tester.pumpAndSettle();
    await tap(find.text(s.addCustomer));
    await tester.pumpAndSettle();
    await type(s.name, 'بقالة الياسمين');
    await tap(find.widgetWithText(FilledButton, s.save));
    await type(s.searchCustomers, 'الياسمين');
    await waitFor(find.text('بقالة الياسمين'));
    await sale('بقالة الياسمين', 'شا', 1);
    await begin(s.paymentVoucher);
    await type(s.newGeneralItem, 'بنزين الموبايل');
    await type(s.amountWord, '150');
    await shot('enter-money');
    await tap(find.widgetWithText(FilledButton, s.save));
    await settled(() => link.counts.waiting == 4 && !link.refreshing, 'offline');
    expect(link.connected, isFalse);
    places.open(DeskPlace.dashboard);
    await shot('entries-bar');
    await tap(find.text(s.entriesWaiting(4)));
    await waitFor(find.text(s.entriesTitle));
    await shot('entries-waiting');
    await leave();
    expect(await sales(office.db), hasLength(1));

    // The computer is back.
    await office.server.start(address: InternetAddress.loopbackIPv4, port: port);
    await tap(find.widgetWithText(TextButton, s.reload));
    await settled(() => link.counts.waiting == 0 && !link.refreshing, 'back');
    expect(link.counts.refused, 0);
    expect((await sales(office.db)).map((p) => p.number).toSet(),
        (await sales(services.database)).map((p) => p.number).toSet());
    expect(await sales(office.db), hasLength(2));
    final spent = await Finance(office.db, AuditTrail(office.db)).expenses();
    expect(spent.where((e) => e.amount == 15000 && e.number.startsWith('PAY-D')), hasLength(1));

    // The same goods sold on both sides: the computer says no, and it is said here.
    await office.server.stop();
    final books = Inventory(office.db, AuditTrail(office.db), Catalog(office.db, AuditTrail(office.db)));
    final warehouse = (await books.warehouses()).first.id;
    final soap = [
      for (final r in await books.stock(warehouse))
        if (r.productName.startsWith('شا') && r.bucket == Bucket.sellable) r
    ];
    final free = soap.fold(0, (sum, r) => sum + r.quantity - r.reserved);
    await sale('السلام', 'شا', free);
    await office.entering.sell(office.owner,
        warehouseId: warehouse,
        customerId: (await office.entering.customers.list(search: 'السلام')).first.customer.id,
        lines: [OfficeLineInput(productUnitId: (await office.entering.catalog.unitsOf(soap.first.productId)).first.unit.id, quantity: 1)],
        paid: 0);
    await office.server.start(address: InternetAddress.loopbackIPv4, port: port);
    await tap(find.widgetWithText(TextButton, s.reload));
    await settled(() => link.counts.refused == 1 && !link.refreshing, 'refused');
    expect((await sales(services.database)), hasLength(2), reason: 'undone here');
    await tap(find.text(s.entriesRefused(1)));
    await waitFor(find.text(s.entriesTitle));
    await shot('entries-refused');
    await tap(find.text(s.sendAgain));
    await settled(() => link.counts == (waiting: 0, held: 0, refused: 1) && !link.refreshing, 'again');
    await tap(find.widgetWithText(TextButton, s.giveUpEntry));
    await tester.pumpAndSettle();
    await tap(find.widgetWithText(FilledButton, s.giveUpEntry));
    await settled(() => link.counts.refused == 0, 'given up');
    await leave();

    // ---------------------------------------------------------- Stock and trips
    Future<void> show(DeskPlace place) async {
      places.open(place);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    }

    Future<void> choose(String label, String option) async {
      await tap(find.widgetWithText(DropdownButtonFormField<String>, label));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining(option).last);
      await tester.pumpAndSettle();
    }

    Future<void> sent(String what) async {
      await settled(() => link.counts.waiting == 0 && !link.refreshing, what);
      expect(link.counts.refused, 0, reason: what);
    }

    await show(DeskPlace.stock);
    await tap(find.text(s.addWarehouse));
    await tester.pumpAndSettle();
    await type(s.warehouseCode, 'B2');
    await type(s.name, 'مخزن الفرع');
    await tap(find.widgetWithText(FilledButton, s.save));
    await sent('warehouse');
    final branch = (await books.warehouses()).firstWhere((w) => w.name == 'مخزن الفرع').id;
    final main = (await books.warehouses()).firstWhere((w) => w.id == warehouse).name;
    Future<void> stock() async {
      await show(DeskPlace.stock);
      await choose(s.warehouse, main);
    }

    await stock();
    await tester.tap(find.byTooltip(s.more).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.transfer).last);
    await tester.pumpAndSettle();
    await choose(s.toWarehouse, 'مخزن الفرع');
    await type(s.quantityBase, '3');
    await shot('stock-transfer');
    await tap(find.widgetWithText(FilledButton, s.save));
    await sent('transfer');
    expect((await books.stock(branch)).single.quantity, 3);

    // Counted while the computer goes on selling: somebody has to look at it.
    await stock();
    await tap(find.text(s.startCount));
    await tester.pumpAndSettle();
    await sent('count opened');
    final count = (await books.counts()).firstWhere((c) => c.status == 'open');
    final counting = await services.inventory.countLines(count.id);
    final boxes = find.widgetWithText(TextField, s.counted);
    expect(boxes, findsNWidgets(counting.length));
    for (final (i, l) in counting.indexed) {
      await tester.enterText(boxes.at(i), '${l.item.expectedQty - (i == 0 ? 1 : 0)}');
    }
    await shot('stock-count');
    await books.transfer(office.owner,
        fromWarehouseId: warehouse, toWarehouseId: branch, productId: counting.first.item.productId, quantity: 1);
    await tap(find.widgetWithText(FilledButton, s.postCount));
    await sent('count posted');
    expect((await books.counts()).firstWhere((c) => c.id == count.id).status, 'counted');
    await show(DeskPlace.approvals);
    await waitFor(find.text(s.goodsMoved));
    await shot('approve-count');
    await tap(find.widgetWithText(FilledButton, s.approve).first);
    await sent('count approved');
    expect((await books.counts()).firstWhere((c) => c.id == count.id).status, 'posted');

    // A trip on the road takes more goods, comes back and is settled.
    final trips = office.entering.distribution, trip = (await trips.trips()).single.trip;
    await show(DeskPlace.distribution);
    await tap(find.text('أحمد سمير'));
    await tester.pumpAndSettle();
    await tap(find.text(s.addToLoad));
    await tester.pumpAndSettle();
    await choose(s.product, 'أرز');
    await type(s.quantity, '4');
    await tap(find.widgetWithText(FilledButton, s.save));
    await sent('asked for');
    final rice = (await trips.lines((await trips.openOrder(trip.id))!.id)).single;
    final barcode = (await office.entering.catalog.unitsOf(rice.productId)).first.unit.barcode!;
    await tester.enterText(find.widgetWithText(TextField, s.scanBarcode), barcode);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await sent('scanned');
    expect((await trips.lines((await trips.openOrder(trip.id))!.id)).single.loaded, 1);
    await shot('trip-loading');
    await tap(find.text(s.loadAll));
    await sent('loaded');
    await tap(find.text(s.handOver));
    await tester.pumpAndSettle();
    await shot('trip-handover');
    await tap(find.widgetWithText(FilledButton, s.confirm));
    await sent('handed over');
    expect(await trips.openOrder(trip.id), isNull);
    await tap(find.text(s.markReturned));
    await sent('returned');
    await shot('trip-returned');
    expect((await trips.trips(id: trip.id)).single.trip.status, TripStatus.returned.code);
    await tap(find.text(s.settlement));
    await tester.pumpAndSettle();
    await shot('trip-settlement');
    await leave();
    await leave();

    // ---------------------------------------------------------- Approvals
    // Somebody whose entries wait, with a phone of their own.
    final clerk = await World.phoneFor(office.db, Role.seller,
        waits: true, chosen: {...Role.seller.permissions, Permission.customersManage, Permission.financeManage});
    final peace = (await office.entering.customers.list(search: 'السلام')).first.customer;
    final shop = await clerk.entering
        .saveCustomer(clerk.actor, const CustomerInput(name: 'محل النور', phone: '01012345678', address: 'شارع الهرم'));
    await clerk.entering.sell(clerk.actor,
        warehouseId: warehouse,
        customerId: shop,
        lines: [
          OfficeLineInput(
              productUnitId: (await office.entering.catalog.unitsOf(rice.productId)).first.unit.id, quantity: 2, discount: 100)
        ],
        paid: 0);
    CustomerInput input(String phone, int limit) => CustomerInput(name: peace.name, phone: phone, creditLimit: limit);
    await clerk.entering.saveCustomer(clerk.actor, input('01199999999', 700000), id: peace.id);
    await clerk.entering.receive(clerk.actor, customerId: peace.id, amount: 5000);
    await clerk.send();
    await office.entering.saveCustomer(office.owner, input('01055555555', peace.creditLimit), id: peace.id);
    await show(DeskPlace.approvals);
    await tap(find.widgetWithText(TextButton, s.reload));
    await waitFor(find.text('${s.tabPending}: 4'));
    await waitFor(find.text(s.clashHint));
    await shot('approvals');
    await tester.scrollUntilVisible(find.text(s.clashHint), 200, scrollable: find.byType(Scrollable).last);
    await shot('approvals-clash');
    await tap(find.widgetWithText(FilledButton, s.carryOutAnyway));
    await sent('carried out');
    expect((await office.entering.customers.list(search: 'السلام')).first.customer.phone, '01199999999');
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 2000));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.widgetWithText(FilledButton, s.approve).first);
      await tester.pump(const Duration(milliseconds: 300));
      await sent('approved $i');
    }
    await tap(find.widgetWithText(OutlinedButton, s.reject));
    await tester.pumpAndSettle();
    await type(s.reason, 'اتقبضت قبل كده');
    await shot('approvals-reject');
    await tap(find.widgetWithText(FilledButton, s.save));
    await sent('rejected');
    expect(await office.entering.review.queue(), isEmpty);
    await clerk.send();
    expect((await clerk.queue.all()).reversed.map((e) => (e.state, e.reason)),
        [('accepted', null), ('accepted', null), ('accepted', null), ('refused', 'اتقبضت قبل كده')]);

    // What is written on the computer arrives when asked for.
    places.open(DeskPlace.customers);
    await tester.pumpAndSettle();
    await CustomerBook(office.db, AuditTrail(office.db)).save(office.owner, const CustomerInput(name: 'سوبر ماركت الأمل'));
    expect(find.text('سوبر ماركت الأمل'), findsNothing);
    await tap(find.widgetWithText(TextButton, s.reload));
    await waitFor(find.text(s.copyUpdated));
    // Further down the list than the screen shows.
    await tester.enterText(find.widgetWithText(TextField, s.searchCustomers), 'سوبر');
    await waitFor(find.text('سوبر ماركت الأمل'));
    await shot('updated');

    size(360, 640);
    container.read(localeProvider.notifier).set(const Locale('en'));
    await all('en');

    // A seller, in the dark: only what they may see, and nothing broken by what is missing.
    size(390, 844);
    container.read(localeProvider.notifier).set(const Locale('ar'));
    container.read(themeModeProvider.notifier).set(ThemeMode.dark);
    await tester.pumpAndSettle();
    await tap(find.text(s.more));
    await tester.pumpAndSettle();
    await tap(find.text(s.signOut));
    await waitFor(find.widgetWithText(TextButton, s.forgetPairing));

    // Without the network the same person still opens what is here, and nobody else.
    await office.server.stop();
    await enter('sample-office', 'wrong-password');
    await waitFor(find.text(s.badCredentials));
    await enter('sample-office', sampleOfficePassword);
    await waitFor(find.byType(PhoneNav));
    expect(link.connected, isFalse);
    await shot('offline');
    await office.server.start(address: InternetAddress.loopbackIPv4, port: port);

    // Revoked on the computer: out, and nothing is left on the phone.
    await office.devices.revoke(office.owner, (await office.devices.all()).firstWhere((d) => d.user.id == office.owner.userId).device.id);
    await tap(find.widgetWithText(TextButton, s.reload));
    await waitFor(find.widgetWithText(TextButton, s.forgetPairing));
    final copy = container.read(servicesProvider).requireValue.database;
    expect(await copy.select(copy.customers).get(), isEmpty);
    expect(await copy.select(copy.users).get(), isEmpty);
    await tester.pumpAndSettle();
    await tap(find.widgetWithText(TextButton, s.forgetPairing));
    await tester.pumpAndSettle();
    await tap(find.widgetWithText(FilledButton, s.forgetPairing));

    // Someone added on the computer, for the phone alone.
    final newcomer = await office.accounts.createUser(office.owner,
        username: 'soad-phone',
        displayName: 'سعاد',
        password: 'phone-only-1',
        role: Role.seller,
        from: SignsInFrom.phone);
    await pair(newcomer);
    await enter('soad-phone', 'phone-only-1');
    await waitFor(find.byType(PhoneNav));
    final seller = container.read(sessionProvider)!;
    expect(DeskPlace.users.openTo(seller), isFalse);
    for (final place in DeskPlace.values.where((p) => p.openTo(seller))) {
      places.open(place);
      await tester.pump(const Duration(milliseconds: 400));
      await shot('seller-${place.name}');
    }
    await tester.tap(find.text(s.more).last);
    await shot('seller-more');
    expect(find.text(s.usersShort), findsNothing);
    Navigator.of(tester.element(find.text(s.signOut))).pop();
    await tester.pumpAndSettle();

    // Given another permission on the computer, she is shown its page.
    expect(DeskPlace.reports.openTo(seller), isFalse);
    await office.accounts.setAccess(office.owner, newcomer,
        role: Role.seller, chosen: {...seller.permissions, Permission.reportsView}, from: SignsInFrom.phone);
    await tap(find.widgetWithText(TextButton, s.reload));
    for (var i = 0; i < 100 && identical(container.read(sessionProvider), seller); i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(DeskPlace.reports.openTo(container.read(sessionProvider)!), isTrue);
    await tester.pumpAndSettle();

    // From now on what she enters waits, and she sees how it stands.
    await office.accounts.setAccess(office.owner, newcomer,
        role: Role.seller, chosen: seller.permissions, from: SignsInFrom.phone, entriesWait: true);
    await reload();
    await settled(() => !link.refreshing, 'waits');
    await sale('السلام', 'أرز', 1);
    await sale('السلام', 'أرز', 2);
    await settled(() => link.counts == (waiting: 0, held: 2, refused: 0) && !link.refreshing, 'held');
    final [first, _] = await office.entering.review.queue();
    await office.entering.rejectEntry(office.owner, first.entry.opId, 'العميل عليه مديونية');
    await reload();
    await settled(() => link.counts == (waiting: 0, held: 1, refused: 1) && !link.refreshing, 'rejected');
    await tap(find.textContaining(s.entriesHeld(1)));
    await waitFor(find.text(s.rejectedBecause('العميل عليه مديونية')));
    await shot('entries-held');
    expect(find.text(s.sendAgain), findsNothing);
    await tap(find.widgetWithText(TextButton, s.withdrawEntry));
    await tester.pumpAndSettle();
    await tap(find.widgetWithText(FilledButton, s.withdrawEntry));
    await settled(() => link.counts == (waiting: 0, held: 0, refused: 1) && !link.refreshing, 'withdrawn');
    expect(await office.entering.review.queue(), isEmpty);
    await leave();

    // Stopped for now: out at the next update.
    final phone = (await office.devices.all()).firstWhere((d) => d.user.id == newcomer);
    await office.devices.suspend(office.owner, phone.device.id);
    await reload();
    await waitFor(find.widgetWithText(TextButton, s.forgetPairing));
    await tester.pumpAndSettle();
    debugDefaultTargetPlatformOverride = null;
    expect(faults, isEmpty);

    await container.read(servicesProvider).requireValue.close();
    await tester.pumpWidget(const SizedBox());
    await office.server.stop();
    await office.db.close();
    directory.deleteSync(recursive: true);
  });
}
