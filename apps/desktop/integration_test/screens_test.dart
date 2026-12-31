import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_desktop/src/app.dart';
import 'package:khazanti_desktop/src/screens/audit_words.dart';
import 'package:khazanti_desktop/src/screens/common.dart' show code, money, showPaperPreview;
import 'package:khazanti_desktop/src/screens/excel_screen.dart';
import 'package:khazanti_desktop/src/screens/office_invoice.dart';
import 'package:khazanti_desktop/src/screens/pages.dart';
import 'package:khazanti_desktop/src/screens/quick_actions.dart';
import 'package:khazanti_desktop/src/services.dart';
import 'package:khazanti_desktop/src/state.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../../../packages/data/test/office_world.dart' show World;
import 'test_license.dart';

class MemorySecrets implements SecretStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

/// A made-up mark for a made-up company.
Future<Uint8List> sampleLogo() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(0, 0, 400, 400), const Radius.circular(90)),
      Paint()..color = const Color(0xFF0E5A6B));
  final sun = Paint()..color = const Color(0xFFFFB020);
  canvas.drawCircle(const Offset(200, 230), 84, sun);
  for (var i = 0; i < 5; i++) {
    canvas.save();
    canvas.translate(200, 230);
    canvas.rotate((i - 2) * .62);
    canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-13, -168, 26, 58), const Radius.circular(13)), sun);
    canvas.restore();
  }
  final image = await recorder.endRecording().toImage(400, 400);
  return fitLogo((await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
}

/// Opens every page with a fortnight of real sales behind it, in both
/// appearances and both widths of the navigation. Nothing may overflow.
/// Leaves out every page in every look and for every person, while working on the rest.
const _quick = bool.fromEnvironment('quick');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const s = Strings(Locale('ar'));

  testWidgets('every page, with sales in it', (tester) async {
    final directory = Directory.systemTemp.createTempSync('khazanti_screens');
    final licensor = await TestOwner.create();
    final boundary = GlobalKey();
    late Services services;
    await tester.pumpWidget(RepaintBoundary(
      key: boundary,
      child: ProviderScope(
        overrides: [
          servicesProvider.overrideWith((ref) async => services = await Services.open(
              directory: directory, secrets: MemorySecrets(), licenseKeys: licensor.keys)),
        ],
        child: const DesktopApp(),
      ),
    ));
    // A picture of the page that did not show what was waited for.
    Future<void> Function(String)? picture;
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      if (finder.evaluate().isEmpty) await picture?.call('failed');
      expect(finder, findsWidgets);
    }

    Future<void> shot(String name) async {
      await tester.pumpAndSettle();
      final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${Directory.systemTemp.path}/khazanti-all-$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }

    picture = shot;

    await waitFor(find.text(s.licActivateTitle));
    await services.licensing.import(await licensor.license(await services.licensing.deviceCode()));
    await services.refreshLicense();
    await waitFor(find.text(s.firstRunTitle));
    await services.accounts.createOwner(username: 'owner', displayName: 'أحمد', password: 'test-password-1');
    final owner = (await services.accounts.signIn('owner', 'test-password-1')).actor!;

    await services.officeInvoices.savePaperHead(owner, (
      business: 'شركة النور للتوزيع',
      line: '12 شارع الجمهورية، القاهرة · 01000000000',
      logo: base64Encode(await sampleLogo()),
      warehouse: true,
    ));

    // The office.
    final piece = await services.catalog.saveUnit(owner, nameAr: 'قطعة', nameEn: 'Piece', symbol: 'pc');
    final carton = await services.catalog.saveUnit(owner, nameAr: 'كرتونة', nameEn: 'Carton', symbol: 'ctn');
    final warehouse = await services.inventory.saveWarehouse(owner, code: 'main', name: 'المخزن الرئيسي');
    final supplier = await services.inventory.saveSupplier(owner, name: 'المورد');
    final products = <String>[];
    for (final (i, (name, price)) in const [
      ('شاي 250 جم', 3250),
      ('سكر 1 كجم', 3400),
      ('أرز 5 كجم', 18500),
      ('زيت عباد الشمس 800 مل', 7200),
    ].indexed) {
      products.add(await services.catalog.saveProduct(
          owner,
          ProductInput(sku: 'SKU-${i + 1}', nameAr: name, minStock: i == 2 ? 400 : 10, units: [
            UnitInput(unitId: piece, factor: 1, barcode: '62200$i', salePrice: price),
            UnitInput(unitId: carton, factor: 12, salePrice: price * 11),
          ])));
      await services.inventory.receive(owner,
          warehouseId: warehouse,
          supplierId: supplier,
          lines: [ReceiptLine(productId: products.last, quantity: 400, unitCost: price * 7000)]);
    }
    final rep = await services.accounts
        .createRepresentative(owner, username: 'rep1', displayName: 'محمود', password: 'test-password-2', code: 'R1');
    await services.customers.setRepresentativeTerms(owner, rep,
        warehouseId: null,
        maxDiscountBp: 500,
        mayOverridePrice: false,
        maySellOnCredit: true,
        salesTarget: null,
        collectionTarget: null);
    final shops = [
      for (final name in ['بقالة النور', 'سوبر ماركت الهدى', 'ماركت السلام'])
        await services.customers.save(
            owner, CustomerInput(name: name, representativeId: rep, creditLimit: 5000000))
    ];
    final route = await services.distribution.saveRoute(owner, name: 'وسط البلد', customerIds: shops);
    final trip = await services.distribution.createTrip(owner,
        representativeId: rep,
        warehouseId: warehouse,
        date: DateTime.now().toIso8601String().substring(0, 10),
        routeId: route);
    for (final product in products) {
      await services.distribution.requestLoad(owner, tripId: trip, productId: product, quantity: 200);
    }
    final order = (await services.distribution.openOrder(trip))!.id;
    for (final product in products) {
      await services.distribution.load(owner, orderId: order, productId: product, quantity: 200);
    }
    await services.distribution.handOver(owner, orderId: order, confirmation: Confirmation.paperSignature);

    // The phone, on its own database, a fortnight of sales.
    final local = RepresentativeDatabase(NativeDatabase.memory());
    await local.into(local.localUser).insert(LocalUserCompanion.insert(
        userId: 'u',
        representativeId: rep,
        username: 'rep1',
        displayName: 'محمود',
        offlineVerifier: 'x',
        permissionsJson: '[]',
        maxDiscountBp: 0,
        mayOverridePrice: 0,
        maySellOnCredit: 0,
        serverCheckedAt: 0));
    for (final (key, value) in const [
      ('device_id', 'device-1'),
      ('device_code', 'D01'),
      ('representative_code', 'R1')
    ]) {
      await local.setSetting(key, value);
    }
    final phone = FieldBook(local,
      sign: (_) async => List.filled(64, 1),
      locate: () async => (latitude: 30.0444, longitude: 31.2357, accuracy: 8.0, at: DateTime.now().millisecondsSinceEpoch, mock: false));
    await phone.applySnapshot(
        jsonDecode(jsonEncode(await FieldSnapshot(services.database).forRepresentative(rep))) as Map<String, Object?>);
    final units = {for (final p in await phone.products()) p.id: p.units.firstWhere((u) => u.factor == 1).id};
    for (var day = 0; day < 14; day++) {
      await phone.sell(
          customerId: shops[day % 3],
          lines: [
            for (var i = 0; i <= day % 3; i++)
              SaleLine(productId: products[i], unitId: units[products[i]]!, quantity: 2 + (day * 3) % 7)
          ],
          paid: day.isEven ? 1000 : 0);
    }
    final device = await services.devices.registerPending(
        representativeId: rep, publicKey: Uint8List(32), platform: 'android', name: 'Galaxy A15');
    await services.devices.confirm(owner, device.id);
    final now = DateTime.now();
    for (final (i, op) in (await phone.outboxAfter(0, maxCount: 100, maxBytes: 1 << 22)).indexed) {
      // Prices only began today, so the days are spread afterwards.
      final payload = (jsonDecode(op.payload) as Map<String, Object?>)
        ..['issuedAt'] = now.subtract(Duration(days: 13 - i)).millisecondsSinceEpoch;
      await services.inbox.accept((deviceId: device.id, representativeId: rep, userId: owner.userId), (
        opId: op.opId,
        deviceSeq: op.deviceSeq,
        tripId: op.tripId,
        type: op.type,
        schemaVersion: op.schemaVersion,
        createdAt: op.createdAt,
        payload: jsonEncode(payload),
        payloadSha256: op.payloadSha256,
        signature: Uint8List(64),
      ));
    }
    await local.close();
    // Today's is left waiting, so the approvals page has something to decide.
    final queue = await services.approvals.queue();
    for (final item in queue.where((i) => i.incoming.payload['number'] != 'R1-D01-INV-000014')) {
      await services.approvals.approve(owner, item.incoming.operation.opId);
    }

    final container = ProviderScope.containerOf(tester.element(find.byType(DesktopApp)));
    container.read(sessionProvider.notifier).signIn(owner);
    final places = container.read(placeProvider.notifier);
    await waitFor(find.text(s.navDashboard));

    final size = tester.view.physicalSize;
    for (final (look, mode, width) in [
      ('light', ThemeMode.light, null),
      ('dark', ThemeMode.dark, null),
      ('narrow', ThemeMode.light, 900.0),
    ].take(_quick ? 0 : 3)) {
      container.read(themeModeProvider.notifier).set(mode);
      tester.view.physicalSize =
          width == null ? size : Size(width * tester.view.devicePixelRatio, 600 * tester.view.devicePixelRatio);
      for (final place in DeskPlace.values) {
        places.open(place);
        await tester.pump(const Duration(milliseconds: 300));
        await shot('$look-${place.name}');
        expect(tester.takeException(), isNull, reason: '$look ${place.name}');
      }
    }
    tester.view.physicalSize = size;
    container.read(themeModeProvider.notifier).set(ThemeMode.light);

    // Everyone's pages open for them, and a page that is not theirs does not.
    for (final (name, person) in [
      if (!_quick) for (final role in Role.staff)
        (role.code, Actor(userId: owner.userId, displayName: role.nameAr, role: role)),
      if (!_quick) ('nothing', Actor(userId: owner.userId, displayName: 'x', role: Role.seller, chosen: const {})),
      if (!_quick) for (final p in Permission.values.where((p) => p.forStaff))
        (p.code, Actor(userId: owner.userId, displayName: 'x', role: Role.seller, chosen: staffPermissions([p]))),
    ]) {
      container.read(sessionProvider.notifier).signIn(person);
      await tester.pump(); // Signing in goes to the first page.
      for (final place in DeskPlace.values) {
        // What is shown in place of a page that is not theirs is the same for everyone.
        if (!place.openTo(person) && name != 'nothing') continue;
        places.open(place);
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.takeException(), isNull, reason: '$name ${place.name}');
        if (Role.staff.contains(person.role) && place == DeskPlace.dashboard && !name.contains('.')) {
          await tester.pumpAndSettle();
          await shot('role-$name');
        }
        // The home page is what they get in its place.
        if (!place.openTo(person)) await waitFor(find.text(s.homeEmpty));
      }
    }
    container.read(sessionProvider.notifier).signIn(owner);
    await tester.pump();

    // An invoice, opened.
    places.open(DeskPlace.finance);
    await waitFor(find.text(s.invoices));
    await tester.tap(find.text(s.invoices));
    await waitFor(find.textContaining('R1-D01-INV-000013'));
    await shot('invoices');
    await tester.tap(find.textContaining('R1-D01-INV-000003'));
    await waitFor(find.text(s.exitWord));
    await tester.pumpAndSettle();
    expect(find.text('أرز 5 كجم'), findsOneWidget);
    await shot('invoice');
    // One brought by a representative is corrected with its trip, and not here.
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('product')), findsNothing);
    await tester.tap(find.text(s.exitWord));
    await tester.pumpAndSettle();

    // A sale from the office itself, part of it paid.
    Future<void> type(String label, String text) async {
      // A press first: the picker took the keyboard from the field last typed in.
      await tester.tap(find.widgetWithText(TextField, label));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, label), text);
      await tester.pumpAndSettle();
    }

    // Typed into a field that finds; Enter takes the first that matches.
    Future<void> look(Finder field, String text) async {
      final input = find.descendant(of: field, matching: find.byType(TextField));
      await tester.tap(input);
      await tester.pumpAndSettle();
      await tester.enterText(input, text);
      await tester.pumpAndSettle();
    }

    Future<void> pick(String field, String text) async {
      await look(find.byKey(ValueKey(field)), text);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
    }

    Future<void> fill(String cell, int row, String text) async {
      await tester.enterText(find.byKey(ValueKey('$cell-$row')), text);
      await tester.pumpAndSettle();
    }

    Future<void> begin(String action) async {
      await tester.tap(find.byTooltip(s.newWord));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action).last);
      await tester.pumpAndSettle();
    }

    Future<Letterhead> letterhead() async {
      final head = await services.settings.paperHead();
      return Letterhead(
          business: head.business,
          line: head.line,
          place: '${s.warehouse}: المخزن الرئيسي',
          logo: base64Decode(head.logo));
    }

    places.open(DeskPlace.dashboard);
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.navGroupSetup));
    await tester.pumpAndSettle();
    await shot('nav-setup');
    await tester.tap(find.text(s.navGroupSetup));
    await tester.pumpAndSettle();
    await begin(s.newOfficeSale);
    await waitFor(find.text(s.newSaleInvoice));
    await shot('sale-empty');
    // Someone new, and something new, added without leaving the invoice.
    await look(find.byKey(const ValueKey('party')), 'ميني ماركت الأمل');
    await tester.tap(find.text(s.addNamed('ميني ماركت الأمل')));
    await waitFor(find.text(s.addCustomer));
    await tester.tap(find.widgetWithText(FilledButton, s.save).last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'ميني ماركت الأمل'), findsOneWidget);
    await look(find.byKey(const ValueKey('product')), 'مناديل');
    await tester.tap(find.text(s.addNamed('مناديل')));
    await waitFor(find.text(s.addProduct));
    await shot('sale-new-product');
    await tester.tap(find.text(s.cancel));
    await tester.pumpAndSettle();
    // Left half done, it asks first.
    await pick('product', '٦٢٢٠٠٠');
    await tester.tap(find.byType(BackButton));
    await waitFor(find.text(s.leaveInvoice));
    await tester.tap(find.text(s.leaveWord));
    await waitFor(find.text(s.findAnything));
    await tester.pumpAndSettle();
    // Each key opens its form from any page.
    places.open(DeskPlace.stock);
    await tester.pumpAndSettle();
    for (final (key, title) in [
      (LogicalKeyboardKey.f4, s.customerIn),
      (LogicalKeyboardKey.f6, s.customerOut),
      (LogicalKeyboardKey.f7, s.receiptVoucher),
      (LogicalKeyboardKey.f8, s.paymentVoucher),
    ]) {
      await tester.sendKeyEvent(key);
      await waitFor(find.descendant(of: find.byType(AlertDialog), matching: find.text(title)));
      await tester.tap(find.text(s.cancel));
      await tester.pumpAndSettle();
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.f3);
    await waitFor(find.text(s.newPurchaseInvoice));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    places.open(DeskPlace.dashboard);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await waitFor(find.text(s.newSaleInvoice));
    await tester.pumpAndSettle();
    // Nothing is listed before the first letter.
    expect(find.text('سكر 1 كجم'), findsNothing);
    await pick('party', 'السلام');
    await look(find.byKey(const ValueKey('product')), 'س');
    expect(find.text('سكر 1 كجم'), findsOneWidget);
    await shot('sale-search');
    await pick('product', 'شا');
    await fill(s.quantity, 0, '12');
    await pick('product', 'SKU-2');
    await fill(s.quantity, 1, '5');
    await fill(s.discountWord, 1, '10');
    await type(s.paidWord, '300');
    expect(find.textContaining(s.underCostTitle), findsNothing);
    // Below cost is said, and can still be sold.
    await pick('product', '622002');
    await fill(s.price, 2, '100');
    await waitFor(find.textContaining(s.underCostTitle));
    await shot('sale-under-cost');
    tester.view.physicalSize = Size(900 * tester.view.devicePixelRatio, 600 * tester.view.devicePixelRatio);
    await shot('sale-narrow');
    expect(tester.takeException(), isNull);
    // As it will be entered on a phone.
    tester.view.physicalSize = Size(390 * tester.view.devicePixelRatio, 844 * tester.view.devicePixelRatio);
    await shot('sale-phone');
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -900));
    await shot('sale-phone-end');
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = size;
    await tester.pumpAndSettle();
    // Put aside as it is; closing the program then says so, and can be thought better of.
    await tester.sendKeyEvent(LogicalKeyboardKey.f7);
    await waitFor(find.text(s.parkedPapers));
    places.open(DeskPlace.stock);
    await tester.pumpAndSettle();
    await shot('parked');
    final closing = tester.binding.handleRequestAppExit();
    await waitFor(find.text(s.closeProgram));
    await tester.pumpAndSettle();
    expect(find.text(s.closeProgramParked(1)), findsOneWidget);
    await shot('close-program');
    // Asked again meanwhile, it does not ask twice.
    expect(await tester.binding.handleRequestAppExit(), ui.AppExitResponse.cancel);
    await tester.tap(find.text(s.cancel));
    await tester.pumpAndSettle();
    expect(await closing, ui.AppExitResponse.cancel);
    // Back to it, with nothing lost.
    places.open(DeskPlace.dashboard);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(InputChip));
    await waitFor(find.byKey(const ValueKey('product')));
    await tester.pumpAndSettle();
    expect(find.text(s.parkedPapers), findsNothing);
    String cell(String name, int row) =>
        tester.widget<TextField>(find.byKey(ValueKey('$name-$row'))).controller!.text;
    expect([cell(s.quantity, 0), cell(s.quantity, 1), cell(s.discountWord, 1), cell(s.price, 2)],
        ['12', '5', '10', '100']);
    await shot('parked-back');
    // Saved and printed; then it stays on the page, closed to typing.
    await tester.sendKeyEvent(LogicalKeyboardKey.f12);
    await waitFor(find.text(s.savePdf));
    await shot('sale-paper');
    await tester.tap(find.text(s.close));
    await tester.pumpAndSettle();
    await shot('sale-saved');
    expect(find.byKey(const ValueKey('product')), findsNothing);
    final sale = (await services.finance.invoiceList())
        .firstWhere((v) => v.invoice.representativeId == null)
        .invoice
        .id;
    expect((await services.officeInvoices.paper(sale)).invoice.total, 12 * 3250 + 5 * 3400 - 1000 + 10000);
    expect((await services.officeInvoices.paper(sale)).paid, 30000);

    // Another one, with a discount on the whole of it, paid in full; then its price is put right.
    await tester.sendKeyEvent(LogicalKeyboardKey.f3);
    await waitFor(find.text(s.newSaleInvoice));
    await tester.pumpAndSettle();
    await pick('party', 'السلام');
    await tester.enterText(find.byKey(const ValueKey('sku')), 'sku-1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await fill(s.quantity, 0, '10');
    // What it went for on the last invoice, said beside the line that is being typed.
    expect(find.textContaining(s.lastPrice), findsOneWidget);
    await fill(s.price, 0, '30');
    await fill(s.discountPercent, 0, '10');
    expect(tester.widget<TextField>(find.byKey(ValueKey('${s.discountWord}-0'))).controller!.text, '30.00');
    await tester.enterText(find.byKey(const ValueKey('paper-discount')), '20');
    await tester.tap(find.widgetWithText(ChoiceChip, s.cash));
    await tester.pumpAndSettle();
    await shot('sale-discounts');
    await tester.sendKeyEvent(LogicalKeyboardKey.f11);
    await waitFor(find.text(s.savedNow));
    await tester.pumpAndSettle();
    var second = (await services.officeInvoices.papers(PaperKind.sale)).first;
    expect(second.total, 25000);
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await tester.pumpAndSettle();
    expect(find.text(s.replaceHint), findsOneWidget);
    await fill(s.quantity, 0, '8');
    await tester.sendKeyEvent(LogicalKeyboardKey.f11);
    await waitFor(find.text(s.savedNow));
    await tester.pumpAndSettle();
    second = (await services.officeInvoices.papers(PaperKind.sale)).firstWhere((p) => p.status == 'posted');
    expect(second.total, isNot(25000));
    // Found again by its number.
    await tester.sendKeyEvent(LogicalKeyboardKey.f9);
    await waitFor(find.byKey(const ValueKey('find-paper')));
    await tester.pumpAndSettle();
    await shot('find-paper');
    await tester.enterText(find.byKey(const ValueKey('find-paper')), 'السلام');
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(second.number).last);
    await tester.pumpAndSettle();
    expect(find.textContaining(second.number), findsWidgets);
    await tester.tap(find.text(s.exitWord));
    await tester.pumpAndSettle();

    // Part of the first comes back, against its invoice.
    await begin(s.saleReturnWord);
    await waitFor(find.text(s.newSaleReturn));
    await tester.pumpAndSettle();
    await shot('sale-return-empty');
    await tester.tap(find.text(s.fromOriginal));
    await waitFor(find.byKey(const ValueKey('find-paper')));
    await tester.pumpAndSettle();
    final sold = (await services.officeInvoices.paper(sale)).invoice.number;
    await tester.tap(find.textContaining(sold));
    await tester.pumpAndSettle();
    expect(find.text(s.againstPaper(code(sold))), findsOneWidget);
    await fill(s.quantity, 0, '99');
    await tester.sendKeyEvent(LogicalKeyboardKey.f11);
    await waitFor(find.text(s.errReturnedMore));
    await fill(s.quantity, 0, '2');
    await tester.tap(find.byKey(const ValueKey('condition-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(reportWord('damaged', true)).last);
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip(s.remove).last);
      await tester.pumpAndSettle();
    }
    await shot('sale-return');
    await tester.sendKeyEvent(LogicalKeyboardKey.f12);
    await waitFor(find.text(s.savePdf));
    await shot('sale-return-paper');
    await tester.tap(find.text(s.close));
    await tester.pumpAndSettle();
    await shot('sale-return-saved');
    final back = (await services.officeInvoices.papers(PaperKind.saleReturn)).first;
    expect((back.status, back.total), ('posted', 2 * 3250));
    await tester.tap(find.text(s.exitWord));
    await tester.pumpAndSettle();

    // A purchase, in cartons, part of it paid.
    await begin(s.newPurchase);
    await waitFor(find.text(s.newPurchaseInvoice));
    await pick('party', 'المو');
    await pick('product', 'سك');
    await fill(s.quantity, 0, '10');
    await tester.tap(find.byKey(const ValueKey('unit-0')));
    await tester.pumpAndSettle();
    await shot('purchase-units');
    await tester.tap(find.textContaining('كرتونة').last);
    await tester.pumpAndSettle();
    // The cost of a piece became the cost of a carton.
    expect(find.widgetWithText(TextField, '285.60'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('unit-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.changeUnits));
    await waitFor(find.text(s.unitsNewOnly));
    await shot('purchase-change-units');
    await tester.tap(find.text(s.cancel));
    await tester.pumpAndSettle();
    await type(s.paidWord, '100');
    await shot('purchase');
    await tester.sendKeyEvent(LogicalKeyboardKey.f11);
    await waitFor(find.text(s.savedNow));
    await tester.pumpAndSettle();
    await shot('purchase-saved');
    await tester.tap(find.text(s.exitWord));
    await waitFor(find.text(s.findAnything));
    final came = (await services.inventory.receipt((await services.inventory.receipts()).first.number)).lines.single.line;
    expect((came.quantity, came.unitCost), (120, 23800000));

    // Two cartons go back to the supplier.
    await begin(s.purchaseReturnWord);
    await waitFor(find.text(s.newPurchaseReturn));
    await tester.pumpAndSettle();
    await pick('party', 'المو');
    await pick('product', 'سك');
    await fill(s.quantity, 0, '2');
    await tester.tap(find.byKey(const ValueKey('unit-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('كرتونة').last);
    await tester.pumpAndSettle();
    await shot('purchase-return');
    await tester.sendKeyEvent(LogicalKeyboardKey.f12);
    await waitFor(find.text(s.savePdf));
    await shot('purchase-return-paper');
    await tester.tap(find.text(s.close));
    await tester.pumpAndSettle();
    final sent = (await services.officeInvoices.papers(PaperKind.purchaseReturn)).single;
    expect(sent.total, 2 * 28560);
    await tester.tap(find.text(s.exitWord));
    await tester.pumpAndSettle();
    places.open(DeskPlace.finance);
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.invoices));
    await tester.pumpAndSettle();
    final salePages = <Uint8List>[];
    final salePdf = await officePaperPdf(s, await services.officeInvoices.open(PaperKind.sale, sale),
        head: await letterhead(), arabic: true, onPage: salePages.add);
    File('${Directory.systemTemp.path}/khazanti-sale.pdf').writeAsBytesSync(salePdf);
    File('${Directory.systemTemp.path}/khazanti-all-paper-sale.png').writeAsBytesSync(salePages.first);
    // The invoice is seen first, with its buttons, before anything is saved.
    unawaited(showPaperPreview(tester.element(find.byType(Scaffold).first),
        name: 'INV-000001.pdf', bytes: salePdf, pages: salePages, phone: '01000000000'));
    await tester.pumpAndSettle();
    await shot('preview');
    await tester.tap(find.text(s.close));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.paperHead));
    await waitFor(find.text(s.paperHeadHint));
    await tester.pumpAndSettle();
    await shot('paper-head');
    await tester.tap(find.text(s.cancel));
    await tester.pumpAndSettle();

    // Invoices made out before the next trip, one on the screen and one behind it.
    final rep2 = await services.accounts
        .createRepresentative(owner, username: 'rep2', displayName: 'سامح', password: 'test-password-3', code: 'R2');
    final next = await services.distribution.createTrip(owner,
        representativeId: rep2, warehouseId: warehouse, date: '2026-06-20', routeId: route);
    final cartons = [
      for (final product in products)
        (await services.catalog.unitsOf(product)).firstWhere((u) => u.unit.factor == 12).unit.id
    ];
    await services.officeInvoices.save(owner, tripId: next, customerId: shops.first, note: 'التسليم قبل الظهر', lines: [
      for (final (i, unit) in cartons.indexed)
        OfficeLineInput(productUnitId: unit, quantity: i + 1, discount: i == 1 ? 5000 : 0)
    ]);
    places.open(DeskPlace.distribution);
    final number = (await services.distribution.trips(id: next)).single.trip.number;
    await waitFor(find.textContaining(number));
    await tester.tap(find.textContaining(number));
    await waitFor(find.text(s.officeInvoices));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.prepareInvoice));
    await waitFor(find.text(s.addGoodsToLoad));
    await pick('party', 'الهدى');
    await pick('product', 'شا');
    await fill(s.quantity, 0, '10');
    await pick('product', 'SKU-3');
    await fill(s.quantity, 1, '2');
    await fill(s.discountWord, 1, '20');
    await shot('office-invoice-form');
    await tester.tap(find.text(s.save));
    await waitFor(find.textContaining('INV-000005'));
    await shot('office-invoices');
    final made = await services.officeInvoices.ofTrip(next);
    expect(made.map((v) => v.invoice.total), [made.first.invoice.total, 10 * 3250 + 2 * 18500 - 2000]);
    final tripPages = <Uint8List>[];
    final paper = await officeInvoicesPdf(s, made,
        trip: (await services.distribution.trips(id: next)).single,
        head: await letterhead(),
        arabic: true,
        balances: {for (final v in made) v.customer.id: 125000},
        onPage: tripPages.add);
    File('${Directory.systemTemp.path}/khazanti-all-paper-trip.png').writeAsBytesSync(tripPages.first);
    File('${Directory.systemTemp.path}/khazanti-invoices.pdf').writeAsBytesSync(paper);

    // Excel: the example, a file with mistakes in it, and a good one.
    File('${Directory.systemTemp.path}/khazanti-template.xlsx')
        .writeAsBytesSync(ExcelImport.template(ExcelSheet.values, arabic: true));
    await services.secrets.write(recoveryPassphraseName, 'words for the test only');
    await services.settings.write(AppSettings.backupDirectoryKey, directory.path);
    places.open(DeskPlace.products);
    await waitFor(find.text(s.fromExcel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.fromExcel));
    await waitFor(find.text(s.excelStep1));
    await shot('excel-start');
    final excel = tester.state<ExcelScreenState>(find.byType(ExcelScreen));
    Uint8List filled(List<List<Object?>> rows) => Uint8List.fromList(writeWorkbook(rightToLeft: true, [
          SheetOut('المنتجات', columns: const [], rows: [
            for (final row in [
              ['كود المنتج', 'اسم المنتج', 'الوحدة', 'عدد القطع في الوحدة', 'الباركود', 'سعر البيع'],
              ...rows
            ])
              [for (final v in row) (value: v, look: Look.plain)]
          ])
        ]));
    await excel.check('منتجات.xlsx', filled([
      ['SKU-1', null, null, null, null, 33],
      ['SKU-9', 'مكرونة 400 جم', 'قطعة', 1, '622009', 'عشرة'],
      ['SKU-10', null, 'قطعة', 1, '622010', 12],
      ['SKU-11', 'صلصة 300 جم', 'قطعة', 1, '622000', 9.5],
    ]));
    await waitFor(find.text(s.excelProblems(3)));
    await shot('excel-problems');
    await excel.check('منتجات.xlsx', filled([
      ['SKU-1', null, null, null, null, 33],
      ['SKU-9', 'مكرونة 400 جم', 'قطعة', 1, '622009', 10],
      ['SKU-9', null, 'كرتونة', 20, null, 190],
      ['SKU-10', 'ملح 1 كجم', 'قطعة', 1, '622010', 12],
    ]));
    await waitFor(find.text(s.excelReady));
    await shot('excel-ready');
    await tester.ensureVisible(find.text(s.excelEnter));
    await tester.tap(find.text(s.excelEnter));
    await waitFor(find.textContaining(s.excelDone));
    await shot('excel-done');
    await tester.tap(find.byType(BackButton));
    await waitFor(find.text('مكرونة 400 جم'));

    // What was bought and what was sold, each on its own page.
    places.open(DeskPlace.purchases);
    await waitFor(find.text(s.totalPurchases));
    await tester.pumpAndSettle();
    final bought = (await services.reports.run(owner, ReportKind.purchases)).totals!.last!;
    // What went back is a figure of its own.
    expect(find.text(money(bought + sent.total)), findsWidgets);
    expect(find.text(money(sent.total)), findsWidgets);
    await tester.ensureVisible(find.text(s.returnsWord));
    await tester.tap(find.text(s.returnsWord));
    await tester.pumpAndSettle();
    expect(find.textContaining(sent.number), findsOneWidget);
    await shot('purchases-returns');
    await tester.tap(find.text(s.invoicesWord));
    await tester.pumpAndSettle();
    final receipt = (await services.inventory.receipts()).first.number;
    await tester.ensureVisible(find.textContaining(receipt));
    await tester.tap(find.textContaining(receipt));
    await waitFor(find.text(s.exitWord));
    await tester.pumpAndSettle();
    await shot('receipt');
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await waitFor(find.text(s.replaceHint));
    await tester.pumpAndSettle();
    await shot('receipt-edit');
    // Saved as it was: the same goods and money under a new number.
    await tester.sendKeyEvent(LogicalKeyboardKey.f11);
    await waitFor(find.text(s.savedNow));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.exitWord));
    await waitFor(find.text(s.totalPurchases));
    await tester.pumpAndSettle();
    expect((await services.reports.run(owner, ReportKind.purchases)).totals!.last, bought);
    expect((await services.inventory.receipts()).where((r) => r.number == receipt && !r.cancelled), isEmpty);
    places.open(DeskPlace.sales);
    await waitFor(find.text(s.totalSales));
    await tester.tap(find.text(s.thisYear));
    await tester.pumpAndSettle();
    await shot('sales-year');

    // A sale made here opens again as it was entered.
    places.open(DeskPlace.finance);
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.invoices));
    final saleNumber = (await services.officeInvoices.paper(sale)).invoice.number;
    await waitFor(find.textContaining(saleNumber));
    await tester.tap(find.textContaining(saleNumber).first);
    await waitFor(find.text(s.exitWord));
    await tester.pumpAndSettle();
    // Its goods came back in part, so it is not undone before the return is.
    await tester.tap(find.text(s.deleteWord));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)), 'تجربة');
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)));
    await waitFor(find.text(s.errReturned));
    await tester.tap(find.text(s.cancel));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.f2);
    await waitFor(find.text(s.replaceHint));
    await tester.pumpAndSettle();
    await shot('sale-edit');
    expect(find.widgetWithText(TextField, s.paidWord), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // Each kind of money has a form of its own.
    await tester.tap(find.text(s.vouchers));
    await tester.pumpAndSettle();
    for (final (name, label) in [
      ('customer-in', s.customerIn),
      ('customer-out', s.customerOut),
      ('note-from', s.noteFrom),
      ('note-to', s.noteTo),
      ('general-in', s.receiptVoucher),
      ('general-out', s.paymentVoucher),
    ]) {
      await tester.tap(find.text(label).first);
      await waitFor(find.byType(AlertDialog));
      await shot('money-$name');
      expect(tester.takeException(), isNull, reason: name);
      await tester.tap(find.text(s.cancel));
      await tester.pumpAndSettle();
    }

    // Who took a product, and what it cost.
    places.open(DeskPlace.movement);
    await waitFor(find.text(s.movementEmpty));
    await look(find.byType(FindField<ProductValue>), 'سك');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await waitFor(find.text(s.soldQuantity));
    await tester.pumpAndSettle();
    await shot('movement');
    await tester.tap(find.text('ماركت السلام'));
    await waitFor(find.text(s.runningBalance));
    await tester.pumpAndSettle();
    await shot('movement-person');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.allMovesTab));
    await waitFor(find.text(s.stockAfter));
    await tester.pumpAndSettle();
    await shot('movement-all');
    await tester.tap(find.text(s.showStatement));
    await waitFor(find.text(s.savePdf));
    await shot('movement-paper');
    await tester.tap(find.text(s.close));
    await tester.pumpAndSettle();
    places.open(DeskPlace.valuation);
    await waitFor(find.text(s.stockValue));
    await tester.pumpAndSettle();
    await tester.tap(find.text('سكر 1 كجم'));
    await waitFor(find.text(s.purchasesOfProduct));
    await tester.pumpAndSettle();
    await shot('valuation-one');

    // Everyone in one list, and every product with what is available of it.
    Future<void> printed(String name) async {
      await tester.tap(find.text(s.printList));
      await waitFor(find.text(s.savePdf));
      await shot(name);
      await tester.tap(find.text(s.close));
      await tester.pumpAndSettle();
    }

    places.open(DeskPlace.dashboard);
    await waitFor(find.text(s.marketDebt));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.marketDebt));
    await waitFor(find.text(s.owingCustomers));
    await tester.pumpAndSettle();
    final owed = (await services.customers.list(includeArchived: true)).fold(0, (n, c) => c.balance > 0 ? n + c.balance : n);
    expect(find.text(money(owed)), findsWidgets);
    await shot('market-debt');
    await printed('market-debt-paper');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.availableStock));
    await waitFor(find.text(s.hideEmpty));
    await tester.pumpAndSettle();
    await shot('available');
    await printed('available-paper');
    places.open(DeskPlace.products);
    await waitFor(find.text(s.printList));
    await tester.pumpAndSettle();
    await printed('products-paper');
    places.open(DeskPlace.customers);
    await waitFor(find.text(s.printList));
    await tester.pumpAndSettle();
    await printed('customers-paper');

    // From the first page to a customer's statement, both ways of writing it.
    places.open(DeskPlace.dashboard);
    await waitFor(find.text(s.findAnything));
    await tester.pumpAndSettle();
    await look(find.byType(FindField<Found>), 'السلام');
    await shot('home-search');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await waitFor(find.text(s.statementDetailed));
    await tester.pumpAndSettle();
    await shot('statement-detailed');
    expect(find.textContaining('سكر 1 كجم'), findsWidgets);
    await tester.tap(find.text(s.showStatement));
    await waitFor(find.text(s.savePdf));
    await shot('statement-paper');
    await tester.tap(find.text(s.close));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.statementValues));
    await tester.pumpAndSettle();
    await shot('statement-values');
    expect(find.textContaining('سكر 1 كجم'), findsNothing);
    places.open(DeskPlace.dashboard);
    await waitFor(find.text(s.findAnything));
    await tester.pumpAndSettle();
    await look(find.byType(FindField<Found>), 'المورد');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await waitFor(find.text(s.statementDetailed));
    await tester.pumpAndSettle();
    await shot('statement-supplier');

    // A note from their own statement: the account moves, and no money.
    final maker = (await services.customers.list(search: 'المورد')).single;
    final box = (await services.finance.boxes()).fold(0, (sum, b) => sum + b.balance);
    await tester.tap(find.text(s.noteFrom));
    await waitFor(find.text(s.noteFromHint));
    await tester.enterText(find.widgetWithText(TextField, s.amountWord), '10');
    await tester.enterText(find.widgetWithText(TextField, s.noteReason), 'فرق سعر');
    await tester.pumpAndSettle();
    expect(find.text(balanceText(s, maker.balance + 1000)), findsOneWidget);
    await shot('note-entry');
    await tester.tap(find.widgetWithText(FilledButton, s.save));
    await waitFor(find.text(s.noteFrom).at(1));
    await tester.pumpAndSettle();
    await shot('statement-note');
    expect((await services.customers.list(search: 'المورد')).single.balance, maker.balance + 1000);
    expect((await services.finance.boxes()).fold(0, (sum, b) => sum + b.balance), box);
    places.open(DeskPlace.finance);
    await waitFor(find.text(s.vouchers));
    await tester.tap(find.text(s.vouchers));
    await waitFor(find.textContaining('NOT-'));
    await tester.tap(find.textContaining('NOT-').first);
    await waitFor(find.text(s.noteNo));
    await shot('note-paper');
    await tester.tap(find.text(s.close));
    await tester.pumpAndSettle();

    // One list, and one who was written down twice.
    await services.customers.save(owner, const CustomerInput(name: 'المورّد', phone: '01099999999'));
    places.open(DeskPlace.customers);
    await waitFor(find.text(s.twinsReview));
    await tester.pumpAndSettle();
    await shot('customers-twins');
    await tester.tap(find.text(s.twinsReview));
    await waitFor(find.text(s.twinsOther));
    await tester.pumpAndSettle();
    await shot('twins');
    await tester.tap(find.widgetWithText(OutlinedButton, s.joinWord));
    await waitFor(find.text(s.joinQuestion('المورد', 'المورّد')));
    await shot('twins-ask');
    await tester.tap(find.widgetWithText(FilledButton, s.joinWord).last);
    await waitFor(find.text(s.twinsNone));
    await tester.tap(find.text(s.close));
    await tester.pumpAndSettle();
    expect(find.text(s.twinsReview), findsNothing);
    final joined = (await services.customers.list(search: 'المورد')).single;
    expect((joined.customer.id, joined.customer.phone, joined.balance), (maker.customer.id, '01099999999', maker.balance + 1000));
    // What stood before the system: how much, and whose it is.
    final line = tester.getCenter(find.text('المورد')).dy;
    final menus = find.byTooltip(s.more);
    await tester.tap(menus.at([for (var i = 0; i < menus.evaluate().length; i++) i]
        .firstWhere((i) => (tester.getCenter(menus.at(i)).dy - line).abs() < 10)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.openingBalance));
    await waitFor(find.text(s.openingOwed));
    await tester.tap(find.text(s.openingOwed));
    await tester.enterText(find.widgetWithText(TextField, s.openingBalance), '25');
    await tester.pumpAndSettle();
    await shot('opening');
    await tester.tap(find.widgetWithText(FilledButton, s.save));
    await tester.pumpAndSettle();
    expect((await services.customers.list(search: 'المورد')).single.balance, maker.balance + 1000 - 2500);
    await tester.tap(find.text('بقالة النور'));
    await waitFor(find.text(s.editCustomer));
    await shot('customer-edit');
    await tester.tap(find.widgetWithText(FilledButton, s.save));
    await tester.pumpAndSettle();
    await waitFor(find.text('بقالة النور'));

    Future<void> remove(String name) async {
      // The menu on the same line as the name.
      final line = tester.getCenter(find.text(name)).dy;
      final menus = find.byTooltip(s.more);
      final row = [for (var i = 0; i < menus.evaluate().length; i++) i]
          .firstWhere((i) => (tester.getCenter(menus.at(i)).dy - line).abs() < 10);
      await tester.tap(menus.at(row));
      await tester.pumpAndSettle();
      await tester.tap(find.text(s.deleteWord).last);
      await waitFor(find.text(s.deleteConfirm));
      await tester.tap(find.widgetWithText(FilledButton, s.deleteWord));
      await tester.pumpAndSettle();
    }

    places.open(DeskPlace.products);
    await waitFor(find.text('ملح 1 كجم'));
    await tester.pumpAndSettle();
    await remove('ملح 1 كجم');
    // A paired phone may still sell it, so it is only put away.
    await waitFor(find.text(s.archivedInstead));
    expect((await services.catalog.products()).map((p) => p.nameAr), isNot(contains('ملح 1 كجم')));
    await services.catalog.saveUnit(owner, nameAr: 'آنية', nameEn: 'Jar', symbol: 'jar');
    await tester.tap(find.text(s.manageCatalog));
    await waitFor(find.text(s.unitsWord));
    await tester.tap(find.text(s.unitsWord));
    await waitFor(find.byTooltip(s.editWord));
    await shot('manage-units');
    await tester.tap(find.byTooltip(s.deleteWord)
        .at((await services.catalog.units()).indexWhere((u) => u.nameAr == 'قطعة')));
    await waitFor(find.text(s.deleteUnitConfirm));
    await tester.tap(find.widgetWithText(FilledButton, s.deleteWord));
    await waitFor(find.text(s.errUnitInUse));
    await tester.pumpAndSettle();
    final all = await services.catalog.units();
    await tester.tap(find.byTooltip(s.deleteWord).at(all.indexWhere((u) => u.nameAr == 'آنية')));
    await waitFor(find.text(s.deleteUnitConfirm));
    await tester.tap(find.widgetWithText(FilledButton, s.deleteWord));
    await waitFor(find.text(s.deletedDone));
    expect(await services.catalog.units(), hasLength(all.length - 1));
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.close));
    await tester.pumpAndSettle();

    // The quantity of one product, put right from its own form.
    final sugar = (await services.catalog.products()).firstWhere((p) => p.nameAr == 'سكر 1 كجم').id;
    await tester.ensureVisible(find.text('سكر 1 كجم'));
    await tester.tap(find.text('سكر 1 كجم'));
    await waitFor(find.text(s.correctQuantity));
    await tester.pumpAndSettle();
    await shot('product-edit');
    await tester.ensureVisible(find.text(s.correctQuantity));
    await tester.tap(find.text(s.correctQuantity));
    await waitFor(find.text(s.correctQuantityHint));
    await tester.enterText(find.widgetWithText(TextField, 'المخزن الرئيسي'), '77');
    await shot('product-quantity');
    await tester.tap(find.widgetWithText(FilledButton, s.save).last);
    await tester.pumpAndSettle();
    await waitFor(find.textContaining('77'));
    await shot('product-corrected');
    expect((await services.inventory.quantitiesOf(sugar)).firstWhere((h) => h.warehouseId == warehouse).quantity, 77);
    await tester.tap(find.text(s.cancel).last);
    await tester.pumpAndSettle();

    // Someone whose entries on the phone wait, and what of theirs waits here.
    places.open(DeskPlace.users);
    await waitFor(find.text(s.addStaff));
    await tester.tap(find.text(s.addStaff));
    await waitFor(find.byKey(const ValueKey('waits')));
    await tester.enterText(find.widgetWithText(TextField, s.displayName), 'نهى');
    await tester.enterText(find.widgetWithText(TextField, s.username), 'noha');
    await tester.enterText(find.widgetWithText(TextField, s.password), 'phone-only-1');
    await tester.tap(find.text(s.entriesNeedApproval));
    await waitFor(find.text(s.entriesNeedApprovalHint));
    await shot('user-waits');
    await tester.tap(find.widgetWithText(FilledButton, s.save));
    // Her name stands in the form too, until it closes.
    for (var i = 0; i < 100 && find.byKey(const ValueKey('waits')).evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await waitFor(find.text('نهى'));
    expect((await services.accounts.officeUsers()).firstWhere((u) => u.username == 'noha').entriesWait, 1);
    await tester.pumpAndSettle();
    final clerk = await World.phoneFor(services.database, Role.seller,
        waits: true, chosen: {...Role.seller.permissions, Permission.customersManage, Permission.financeManage});
    final known = (await services.customers.list()).first.customer;
    await clerk.entering.saveCustomer(clerk.actor, const CustomerInput(name: 'محل النور', phone: '01012345678'));
    await clerk.entering.receive(clerk.actor, customerId: known.id, amount: 5000);
    await clerk.entering.saveCustomer(clerk.actor, CustomerInput(name: known.name, phone: '01199999999'), id: known.id);
    await clerk.send();
    await services.entering.saveCustomer(owner, CustomerInput(name: known.name, phone: '01055555555'), id: known.id);
    places.open(DeskPlace.approvals);
    await waitFor(find.text(s.clashHint));
    await tester.pumpAndSettle();
    await shot('approvals-entries');
    // What a representative sent says where they were, and opens it on the map.
    await tester.scrollUntilVisible(find.text(s.openInMap), 300, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await shot('approvals-place');
    await tester.tap(find.text(s.navIncoming));
    await waitFor(find.byTooltip(s.openInMap));
    await tester.pumpAndSettle();
    await shot('incoming-place');
    await tester.tap(find.text(s.tabPending));
    await waitFor(find.text(s.clashHint));
    await tester.pumpAndSettle();
    expect(find.text(s.carryOutAnyway), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, s.approve).first);
    await tester.pumpAndSettle();
    expect((await services.customers.list(search: 'محل النور')), hasLength(1));
    await clerk.send();
    await clerk.phone.close();

    // The log speaks in words, and vouches for itself.
    places.open(DeskPlace.audit);
    await waitFor(find.text(auditWord('entry.approved', true)));
    await tester.tap(find.text(s.auditCheck));
    await waitFor(find.text(s.auditIntact));
    await tester.enterText(find.byType(TextField), 'Excel');
    await waitFor(find.text(auditWord('excel.imported', true)));
    await tester.enterText(find.byType(TextField), 'رحلة');
    await waitFor(find.text(auditWord('trip.in_progress', true)));
    await tester.pumpAndSettle();
    expect(find.text(auditWord('excel.imported', true)), findsNothing);
    await shot('audit-search');
    for (final row in await services.database.customSelect('SELECT DISTINCT "action" AS a FROM audit_logs').get()) {
      expect(auditWord(row.read<String>('a'), true), isNot(contains(row.read<String>('a'))),
          reason: 'an action without words');
    }

    await services.close();
    // The background isolate may still hold the file for a moment on Windows.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    try {
      directory.deleteSync(recursive: true);
    } on FileSystemException {
      // Left in the temporary folder; the run does not depend on it.
    }
  });
}
