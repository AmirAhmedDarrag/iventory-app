import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:khazanti_desktop/src/app.dart';
import 'package:khazanti_desktop/src/services.dart';
import 'package:khazanti_desktop/src/state.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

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

    await tester.pumpWidget(RepaintBoundary(
      key: boundary,
      child: ProviderScope(
        overrides: [
          servicesProvider.overrideWith((ref) async => services =
              await Services.open(directory: directory, secrets: MemorySecrets())),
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
        tap(find.descendant(of: find.byType(NavigationRail), matching: find.text(text)));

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
    await waitFor(find.text('\u20661175.00\u2069'));
    await shot('dashboard');
    // The warning lists sit below the figures and are built when scrolled to.
    await tester.scrollUntilVisible(find.text('\u206647 / 100\u2069'), 200,
        scrollable: find.byType(Scrollable).last);
    await shot('dashboard-alerts');

    expect(await services.inventory.mismatchedBalances(), 0);
    expect(await services.audit.firstBrokenEntry(), isNull);
    await services.close();
    directory.deleteSync(recursive: true);
  });
}
