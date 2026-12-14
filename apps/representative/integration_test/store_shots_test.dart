import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_rep/src/app.dart';

/// Takes the pictures of the Google Play listing from the running application,
/// against `tool/dev_server.dart store ar` (or `en`). See store/google-play.
///   flutter test integration_test/store_shots_test.dart --dart-define=CODE=... --dart-define=LANGUAGE=ar
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const code = String.fromEnvironment('CODE');
  const language = String.fromEnvironment('LANGUAGE', defaultValue: 'ar');

  testWidgets('pictures for the store', skip: code.isEmpty, (tester) async {
    var s = const Strings(Locale('ar'));
    String t(String ar, String en) => language == 'en' ? en : ar;
    final boundary = GlobalKey();
    await tester.pumpWidget(
        RepaintBoundary(key: boundary, child: const ProviderScope(child: RepresentativeApp())));

    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 300 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsWidgets);
    }

    Future<void> shot(String name) async {
      await tester.pump(const Duration(milliseconds: 600));
      final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage(pixelRatio: 3);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('${Directory.systemTemp.path}/khazanti-rep-store-$language-$name.png')
        ..writeAsBytesSync(png!.buffer.asUint8List());
      debugPrint('SHOT ${file.path}');
    }

    Future<void> tap(Finder finder) async {
      await waitFor(finder);
      await tester.ensureVisible(finder.last);
      await tester.pumpAndSettle();
      await tester.tap(finder.last);
      await tester.pumpAndSettle();
    }

    Future<void> toTop() async {
      for (final e in find.byType(Scrollable).evaluate()) {
        final position = ((e as StatefulElement).state as ScrollableState).position;
        if (position.axis == Axis.vertical && position.pixels > 0) position.jumpTo(0);
      }
      await tester.pumpAndSettle();
    }

    Finder nav(String label) =>
        find.descendant(of: find.byType(NavigationBar), matching: find.text(label));
    Finder field(String label) => find.widgetWithText(TextField, label);

    await waitFor(find.text(s.pairTitle));
    await tester.enterText(find.byType(TextField), utf8.decode(base64.decode(code)));
    await tester.tap(find.widgetWithText(OutlinedButton, s.pair));
    await waitFor(find.widgetWithText(FilledButton, s.pair));
    await tester.tap(find.widgetWithText(FilledButton, s.pair));
    await waitFor(find.widgetWithText(FilledButton, s.signIn));
    await tester.enterText(field(s.username), 'dev-rep');
    await tester.enterText(field(s.password), 'dev-password-2');
    await tester.tap(find.widgetWithText(FilledButton, s.signIn));
    await waitFor(find.textContaining('TRP-000001'));
    if (language == 'en') {
      await tap(find.byTooltip(s.account));
      await tap(find.text('English'));
      s = const Strings(Locale('en'));
      if (find.text(s.appearance).evaluate().isNotEmpty) {
        await tester.tapAt(const Offset(100, 100));
        await tester.pumpAndSettle();
      }
    }
    await tap(find.text(s.loadToConfirm));
    await tap(find.widgetWithText(FilledButton, s.confirm));

    Future<void> sell(String customer, List<(String, String)> lines, {String? receipt}) async {
      await tap(nav(s.navCustomers));
      await tap(find.text(customer));
      await tap(find.text(s.checkIn));
      await waitFor(find.text(s.checkOut));
      if (receipt != null) await shot('customer');
      await tap(find.text(s.sell));
      for (final (product, quantity) in lines) {
        await tap(find.text(product));
        await tester.enterText(field(s.quantity), quantity);
        await tap(find.widgetWithText(FilledButton, s.addToCart));
      }
      if (receipt != null) {
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await toTop();
        await shot('sale');
      }
      await tap(find.widgetWithText(FilledButton, s.saveInvoice));
      await waitFor(find.text(s.sharePdf));
      if (receipt != null) await shot(receipt);
      await tap(find.byType(BackButton));
      await tap(find.text(s.checkOut));
      if (find.widgetWithText(FilledButton, s.save).evaluate().isNotEmpty) {
        await tap(find.widgetWithText(FilledButton, s.save));
      }
      await tap(find.byType(BackButton));
    }

    final tea = t('شاي 250 جم', 'Tea 250 g'), sugar = t('سكر 1 كجم', 'Sugar 1 kg');
    final oil = t('زيت عباد الشمس 800 مل', 'Sunflower oil 800 ml'), rice = t('أرز 5 كجم', 'Rice 5 kg');
    await sell(t('بقالة النور', 'Al Noor Grocery'), [(tea, '6'), (sugar, '10'), (oil, '4')],
        receipt: 'receipt');
    await tap(nav(s.navCustomers));
    await shot('customers');
    await tap(nav(s.navToday));
    await tap(find.widgetWithText(OutlinedButton, s.syncNow));
    await waitFor(find.text(s.synced));
    await sell(t('ماركت السلام', 'El Salam Market'), [(rice, '2'), (sugar, '5')]);
    await tap(nav(s.navCustomers));
    await tap(find.text(t('سوبر ماركت الهدى', 'Al Huda Supermarket')));
    await shot('office-invoice');
    await tap(find.byType(BackButton));
    await tap(nav(s.navMyStock));
    await shot('stock');
    await tap(nav(s.navRecords));
    await shot('records');
    await tap(nav(s.navToday));
    await toTop();
    await shot('today');
  });
}
