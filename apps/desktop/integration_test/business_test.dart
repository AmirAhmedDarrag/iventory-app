import 'dart:typed_data';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_desktop/src/app.dart';
import 'package:khazanti_desktop/src/services.dart';
import 'package:khazanti_desktop/src/state.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'package:khazanti_desktop/src/screens/reports_screen.dart';
import 'package:khazanti_desktop/src/screens/side_nav.dart';
import 'test_license.dart';

class MemorySecrets implements SecretStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

/// A warehouse's first day through the real screens, with temporary data.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('warehouse, product, receipt, dashboard and customer', (tester) async {
    final directory = Directory.systemTemp.createTempSync('khazanti_biz');
    late Services services;
    final boundary = GlobalKey();
    const s = Strings(Locale('ar'));
    final licensor = await TestOwner.create();
    // One secure store for the whole test, as a computer has one keychain.
    final keychain = MemorySecrets();

    await tester.pumpWidget(RepaintBoundary(
      key: boundary,
      child: ProviderScope(
        overrides: [
          servicesProvider.overrideWith((ref) async {
            services = await Services.open(
                directory: directory, secrets: keychain, licenseKeys: licensor.keys);
            // Reopened after a restore, it is already activated.
            if (services.license.value.state != LicenseState.valid) {
              await services.licensing
                  .import(await licensor.license(await services.licensing.createRequest('test')));
              await services.refreshLicense();
            }
            return services;
          }),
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

    Future<void> tap(Finder finder) async {
      await waitFor(finder);
      await tester.ensureVisible(finder.last);
      await tester.pumpAndSettle();
      await tester.tap(finder.last);
      await tester.pumpAndSettle();
    }

    // The dashboard repeats these words, so look in the side rail only.
    Future<void> nav(String text) =>
        tap(find.descendant(of: find.byType(SideNav), matching: find.text(text)));

    Future<void> type(String label, String text) async {
      final finder = find.widgetWithText(TextField, label);
      await waitFor(finder);
      await tester.ensureVisible(finder.last);
      await tester.enterText(finder.last, text);
      await tester.pumpAndSettle();
    }

    Future<void> choose(String label, String option) async {
      await tap(find.text(label));
      await tap(find.text(option));
    }

    Finder button(String text) => find.widgetWithText(FilledButton, text);
    Future<void> save() async {
      final dialogs = find.byType(AlertDialog).evaluate().length;
      await tap(find.descendant(of: find.byType(AlertDialog).last, matching: find.byType(FilledButton)));
      for (var i = 0; i < 100 && find.byType(AlertDialog).evaluate().length >= dialogs; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(AlertDialog).evaluate().length, dialogs - 1, reason: 'the form was refused');
      await tester.pumpAndSettle();
    }

    Future<void> shot(String name) async {
      await tester.pumpAndSettle();
      final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${Directory.systemTemp.path}/khazanti-$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }

    await waitFor(find.text(s.firstRunTitle));
    await services.accounts
        .createOwner(username: 'owner', displayName: 'أحمد', password: 'test-password-1');
    final container = ProviderScope.containerOf(tester.element(find.byType(DesktopApp)));
    container
        .read(sessionProvider.notifier)
        .signIn((await services.accounts.signIn('owner', 'test-password-1')).actor!);

    await nav(s.navStock);
    await tap(find.text(s.addWarehouse));
    await type(s.warehouseCode, 'main');
    await type(s.name, 'المخزن الرئيسي');
    await save();

    await nav(s.navProducts);
    await tap(button(s.addProduct));
    await type(s.sku, 'TEA-250');
    await type(s.nameArabic, 'شاي ٢٥٠ جم');
    await type(s.minStock, '100');
    await tap(find.byTooltip(s.newUnit));
    await type(s.nameArabic, 'قطعة');
    await type(s.nameEnglish, 'Piece');
    await type(s.symbol, 'pc');
    await save();
    await type(s.barcode, '6220001');
    await type(s.salePrice, '32.50');
    await shot('product-form');
    await save();
    await waitFor(find.text('شاي ٢٥٠ جم'));

    await nav(s.navStock);
    await tap(button(s.receive));
    await tap(find.byTooltip(s.newSupplier));
    await type(s.name, 'مورد الشاي');
    await save();
    await choose(s.product, 'شاي ٢٥٠ جم (TEA-250)');
    await type(s.quantity, '48');
    await type(s.unitCost, '25.00');
    await save();
    await waitFor(find.text('48'));
    await shot('stock');

    await tap(find.text(s.startCount));
    await type(s.counted, '47');
    await save();
    await waitFor(find.text('47'));

    await nav(s.navCustomers);
    await tap(button(s.addCustomer));
    await type(s.name, 'بقالة النور');
    await type(s.phone, '01000000000');
    await type(s.creditLimit, '5000');
    await save();
    await waitFor(find.text('بقالة النور'));
    await shot('customers');

    await nav(s.navDashboard);
    // 47 pieces at 25.00, below the minimum of 100.
    await waitFor(find.text('\u20661,175.00\u2069'));
    await shot('dashboard');
    await tester.ensureVisible(find.text('\u206647 / 100\u2069'));
    await shot('dashboard-alerts');

    // Distribution: a route, a trip, a scanned load, handover and return.
    final boss = container.read(sessionProvider)!;
    await services.accounts.createRepresentative(boss,
        username: 'rep1', displayName: 'محمود', password: 'test-password-2', code: 'R1');
    await nav(s.navDistribution);
    await tap(find.text(s.routes));
    await tap(button(s.addRoute));
    await type(s.name, 'خط وسط البلد');
    await choose(s.addCustomerToRoute, 'بقالة النور');
    await save();
    await waitFor(find.text('خط وسط البلد'));

    await tap(find.text(s.trips));
    await tap(button(s.newTrip));
    await choose(s.representative, 'محمود');
    await choose(s.route, 'خط وسط البلد');
    await save();
    await tap(find.textContaining('TRP-000001'));

    await tap(find.widgetWithText(OutlinedButton, s.addToLoad));
    await choose(s.product, 'شاي ٢٥٠ جم (TEA-250)');
    await type(s.quantity, '3');
    await save();
    for (var i = 0; i < 2; i++) {
      await type(s.scanBarcode, '6220001');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }
    await waitFor(find.text('2'));
    await shot('loading');

    await tap(button(s.handOver));
    // Two of three were loaded, so the shortfall has to be explained.
    await type(s.shortageNote, 'كرتونة ناقصة');
    await save();
    await waitFor(find.widgetWithText(StatusBadge, s.tripInProgress));
    await shot('on-road');

    await tap(button(s.markReturned));
    await tap(find.widgetWithText(OutlinedButton, s.takeBack));
    await save();
    await tap(find.widgetWithText(TextButton, s.closeTrip));
    await waitFor(find.widgetWithText(StatusBadge, s.tripClosed));

    // Everything went out and came back: 47 pieces, all in the warehouse.
    final warehouse = (await services.inventory.warehouses()).single.id;
    expect((await services.inventory.stock(warehouse)).map((r) => (r.quantity, r.reserved)), [(47, 0)]);
    expect((await services.inventory.history()).map((m) => m.type).take(2), ['return_to_warehouse', 'handover']);

    // Something a representative's phone sent.
    final rep = (await services.accounts.representatives()).single;
    final device = await services.devices.registerPending(
        representativeId: rep.representative.id,
        publicKey: Uint8List(32),
        platform: 'android',
        name: 'Phone');
    final customer = (await services.customers.list()).single.customer.id;
    final sent = jsonEncode({
      'id': 'col-1',
      'number': 'R1-D01-COL-000001',
      'customer_id': customer,
      'amount': 5000,
      'method': 'cash',
      'collected_at': DateTime.now().millisecondsSinceEpoch,
    });
    final answer = await services.inbox.accept((
      deviceId: device.id,
      representativeId: rep.representative.id,
      userId: rep.user.id,
    ), (
      opId: 'op-1',
      deviceSeq: 1,
      tripId: null,
      type: 'collection',
      schemaVersion: 1,
      createdAt: 0,
      payload: sent,
      payloadSha256: 'x',
      signature: Uint8List(64),
    ));
    expect(answer.result, 'received');
    await tap(find.byType(BackButton));
    await nav(s.navApprovals);
    await waitFor(find.textContaining('R1-D01-COL-000001'));
    await shot('approvals');
    expect(await services.finance.customerBalance(customer), 0);
    await tap(button(s.approve));
    await waitFor(find.text(s.nothingPending));
    expect(await services.finance.customerBalance(customer), -5000);

    // A second trip, ended by counting what came back.
    final trip = await services.distribution.createTrip(boss,
        representativeId: rep.representative.id, warehouseId: warehouse, date: '2026-06-16');
    final product = (await services.inventory.stock(warehouse)).single.productId;
    await services.distribution.requestLoad(boss, tripId: trip, productId: product, quantity: 3);
    final order = (await services.distribution.openOrder(trip))!.id;
    await services.distribution.load(boss, orderId: order, productId: product, quantity: 3);
    await services.distribution
        .handOver(boss, orderId: order, confirmation: Confirmation.paperSignature);
    await services.distribution.markReturned(boss, trip);

    await nav(s.navDistribution);
    await tap(find.textContaining('TRP-000002'));
    await tap(button(s.settlement));
    final count = find.widgetWithText(TextField, s.countedQty);
    await waitFor(count);
    await tester.enterText(count, '2');
    await tester.pumpAndSettle();
    await type(s.actualCash, '40');
    // One piece and 10.00 are missing, and both need a reason.
    await tap(button(s.settleAndClose));
    await waitFor(find.text(s.errExplain));
    for (var i = 0; i < 2; i++) {
      final reason = find.widgetWithText(TextField, s.explainDifference).at(i);
      await tester.ensureVisible(reason);
      await tester.enterText(reason, 'ناقص');
      await tester.pumpAndSettle();
      // The first choice is filled after the first pass, so this is the empty one.
      await tap(find.text(s.whatHappens).at(i));
      await tap(find.text(s.chargeRep));
    }
    await shot('settlement');
    await tap(button(s.settleAndClose));
    await waitFor(find.widgetWithText(StatusBadge, s.tripClosed));
    await tap(find.byType(BackButton));

    await nav(s.navFinance);
    await waitFor(find.text(s.mainBox));
    expect((await services.finance.balance('cash-main')), 4000);
    await shot('cash');

    // A storekeeper's count waits until it is approved here.
    final keeper = Actor(userId: boss.userId, displayName: 'أمين', role: Role.storekeeper);
    Future<int> onShelf() async => (await services.inventory.stock(warehouse)).single.quantity;
    final shelf = await onShelf();
    final countId = await services.inventory.openCount(keeper, warehouse);
    final counted = (await services.inventory.countLines(countId)).single;
    await services.inventory.postCount(keeper, countId, {counted.item.id: shelf - 1});
    expect(await onShelf(), shelf);
    await nav(s.navApprovals);
    await waitFor(find.textContaining('CNT-'));
    await shot('count-approval');
    await tap(button(s.approve));
    await waitFor(find.text(s.nothingPending));
    expect(await onShelf(), shelf - 1);

    // A voucher is shown as paper, can become a PDF, and is reversed if wrong.
    await services.finance.receive(boss, customerId: customer, amount: 2000);
    await nav(s.navFinance);
    await tap(find.text(s.vouchers));
    await tap(find.textContaining('20.00'));
    await waitFor(find.text(s.savePdf));
    await shot('voucher');
    final paper = tester.renderObject<RenderRepaintBoundary>(
        find.descendant(of: find.byType(Paper), matching: find.byType(RepaintBoundary)).first);
    final pdf = await tester.runAsync(() => paperPdf(paper));
    expect(pdf!.take(4), '%PDF'.codeUnits);
    await tap(find.text(s.close));
    await tester.tap(find.widgetWithText(TextButton, s.reverseInvoice).first);
    await tester.pumpAndSettle();
    await type(s.reason, 'اتسجل بالغلط');
    await save();
    await waitFor(find.textContaining(s.reversed));
    expect(await services.finance.balance('cash-main'), 4000);

    expect(await services.inventory.mismatchedBalances(), 0);
    expect(await services.audit.firstBrokenEntry(), isNull);

    // The bell lists what waits; there is no backup yet in this test.
    await nav(s.navDashboard);
    await tap(find.byTooltip(s.notices));
    await waitFor(find.textContaining(s.noticeNoBackup));
    await shot('notices');
    await tester.tapAt(const Offset(5, 300));
    await tester.pumpAndSettle();

    await nav(s.navReports);
    await tap(find.descendant(of: find.byType(ReportsScreen), matching: find.text(ReportKind.sales.ar)));
    await shot('report-sales');
    await tap(find.descendant(of: find.byType(ReportsScreen), matching: find.text(ReportKind.inventory.ar)));
    await waitFor(find.text('شاي ٢٥٠ جم'));
    await shot('report-inventory');

    // A page of the PDF, drawn with the fonts of this computer, kept to look at.
    final report = await services.reports.run(boss, ReportKind.movements);
    final document = await tester.runAsync(() => tablePdf(
          title: report.kind.ar,
          subtitle: 'اختبار',
          columns: [for (final c in report.columns) c.ar],
          rows: [
            for (final row in report.rows)
              [for (final (i, c) in report.columns.indexed) reportCell(c, row[i], arabic: true, plain: true)]
          ],
          numeric: [for (final c in report.columns) c.type == ReportType.number],
          rightToLeft: true,
        ));
    File('${Directory.systemTemp.path}/khazanti-report.pdf').writeAsBytesSync(document!);

    // Back up, change something, and restore through the screens.
    const passphrase = 'test recovery words';
    await services.secrets.write(recoveryPassphraseName, passphrase);
    await services.backUp(BackupKind.manual);
    await services.customers.save(boss, const CustomerInput(name: 'بعد النسخة'));
    final backup = (await services.backups.history()).first.path;
    final before = services;
    await nav(s.navBackup);
    await tap(find.text(s.restoreTitle));
    await tester.enterText(find.byKey(const ValueKey('restore-path')), backup);
    await tester.enterText(find.byKey(const ValueKey('restore-passphrase')), passphrase);
    await tap(find.widgetWithText(FilledButton, s.restoreCheck));
    await waitFor(find.widgetWithText(FilledButton, s.restoreNow));
    await shot('restore');
    await tap(find.widgetWithText(FilledButton, s.restoreNow));
    final failure = ProviderScope.containerOf(tester.element(find.byType(DesktopApp))).read(restoreFailureProvider);
    expect(failure, isNull);
    await waitFor(find.widgetWithText(FilledButton, s.signIn));
    expect(identical(services, before), isFalse);
    expect((await services.customers.list()).map((c) => c.customer.name), isNot(contains('بعد النسخة')));
    expect(services.license.value.state, LicenseState.valid);
    await shot('after-restore');
    expect(await services.audit.firstBrokenEntry(), isNull);

    await services.close();
    directory.deleteSync(recursive: true);
  });
}
