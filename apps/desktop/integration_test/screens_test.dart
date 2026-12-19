import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_desktop/src/app.dart';
import 'package:khazanti_desktop/src/screens/audit_words.dart';
import 'package:khazanti_desktop/src/screens/common.dart' show showPaperPreview;
import 'package:khazanti_desktop/src/screens/excel_screen.dart';
import 'package:khazanti_desktop/src/screens/office_invoice.dart';
import 'package:khazanti_desktop/src/screens/pages.dart';
import 'package:khazanti_desktop/src/services.dart';
import 'package:khazanti_desktop/src/state.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'test_license.dart';

class MemorySecrets implements SecretStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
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
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsWidgets);
    }

    Future<void> shot(String name) async {
      await tester.pumpAndSettle();
      final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${Directory.systemTemp.path}/khazanti-all-$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }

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
    final phone = FieldBook(local, sign: (_) async => List.filled(64, 1));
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
    ]) {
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
    tester.view.reset();
    container.read(themeModeProvider.notifier).set(ThemeMode.light);

    // An invoice, opened.
    places.open(DeskPlace.finance);
    await tester.pumpAndSettle();
    await tester.tap(find.text(s.invoices));
    await waitFor(find.textContaining('R1-D01-INV-000013'));
    await shot('invoices');
    await tester.tap(find.textContaining('R1-D01-INV-000003'));
    await waitFor(find.widgetWithText(TextButton, s.reverseInvoice));
    expect(find.text('أرز 5 كجم'), findsOneWidget);
    await shot('invoice');
    await tester.tap(find.text(s.close));
    await tester.pumpAndSettle();

    // A sale from the office itself, part of it paid.
    Future<void> choose(String label, String option) async {
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text(label)).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(option).last);
      await tester.pumpAndSettle();
    }

    Future<void> type(String label, String text) async {
      // A press first: the picker took the keyboard from the field last typed in.
      await tester.tap(find.widgetWithText(TextField, label));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, label), text);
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

    await tester.tap(find.widgetWithText(FilledButton, s.newOfficeSale));
    await waitFor(find.text(s.officeSaleHint));
    await choose(s.customerWord, 'ماركت السلام');
    await choose(s.product, 'شاي 250 جم (SKU-1)');
    await type(s.quantity, '12');
    await tester.tap(find.text(s.addLine));
    await tester.pumpAndSettle();
    await choose(s.product, 'سكر 1 كجم (SKU-2)');
    await type(s.quantity, '5');
    await type(s.discount, '10');
    await choose(s.paidNothing, s.paidPart);
    await type(s.paidWord, '300');
    await shot('office-sale-form');
    // Saving opens the computer's file dialog, which a test cannot answer, so
    // the same sale is posted behind the form.
    await tester.tap(find.text(s.cancel));
    await tester.pumpAndSettle();
    final teaUnit = (await services.catalog.unitsOf(products[0])).first.unit.id;
    final sugarUnit = (await services.catalog.unitsOf(products[1])).first.unit.id;
    final sale = await services.officeInvoices.sell(owner, warehouseId: warehouse, customerId: shops[2], paid: 30000, lines: [
      OfficeLineInput(productUnitId: teaUnit, quantity: 12),
      OfficeLineInput(productUnitId: sugarUnit, quantity: 5, discount: 1000),
    ]);
    final salePages = <Uint8List>[];
    final salePdf = await soldInvoicePdf(s, await services.officeInvoices.paper(sale),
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
    await tester.tap(find.widgetWithText(OutlinedButton, s.prepareInvoice));
    await waitFor(find.text(s.addGoodsToLoad));
    await choose(s.customerWord, 'سوبر ماركت الهدى');
    await choose(s.product, 'شاي 250 جم (SKU-1)');
    await type(s.quantity, '10');
    await tester.tap(find.text(s.addLine));
    await tester.pumpAndSettle();
    await choose(s.product, 'أرز 5 كجم (SKU-3)');
    await type(s.quantity, '2');
    await type(s.discount, '20');
    await shot('office-invoice-form');
    // The second line is still in the fields, and counts.
    await tester.tap(find.widgetWithText(FilledButton, s.save));
    await waitFor(find.textContaining('INV-000003'));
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

    // The log speaks in words, and vouches for itself.
    places.open(DeskPlace.audit);
    await waitFor(find.text(auditWord('excel.imported', true)));
    await tester.tap(find.text(s.auditCheck));
    await waitFor(find.text(s.auditIntact));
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
