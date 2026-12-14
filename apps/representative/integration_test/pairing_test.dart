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
import 'package:khazanti_rep/src/field/home.dart';
import 'package:khazanti_rep/src/field/receipt.dart';

/// Pairs and signs in on a device or simulator against tool/dev_server.dart.
/// Uses the device's real secure storage and database. Run with:
///   flutter test integration_test/pairing_test.dart --dart-define=CODE=...
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const code = String.fromEnvironment('CODE');

  testWidgets('pair, sign in, check the connection', skip: code.isEmpty, (tester) async {
    const s = Strings(Locale('ar'));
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
      final image = await render.toImage(pixelRatio: 1.5);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('${Directory.systemTemp.path}/khazanti-rep-$name.png')
        ..writeAsBytesSync(png!.buffer.asUint8List());
      debugPrint('SHOT ${file.path}');
    }

    await waitFor(find.text(s.pairTitle));
    await shot('pair');
    await tester.enterText(find.byType(TextField), utf8.decode(base64.decode(code)));
    await tester.tap(find.widgetWithText(OutlinedButton, s.pair));
    await waitFor(find.widgetWithText(FilledButton, s.pair));
    await shot('fingerprint');
    await tester.tap(find.widgetWithText(FilledButton, s.pair));

    await waitFor(find.widgetWithText(FilledButton, s.signIn));
    await tester.enterText(find.widgetWithText(TextField, s.username), 'dev-rep');
    await tester.enterText(find.widgetWithText(TextField, s.password), 'dev-password-2');
    await tester.tap(find.widgetWithText(FilledButton, s.signIn));

    await waitFor(find.text(s.connected));
    // The trip and stock come down right after signing in.
    await waitFor(find.textContaining('TRP-000001'));
    await shot('home');

    Future<void> tap(Finder finder) async {
      await waitFor(finder);
      await tester.ensureVisible(finder.last);
      await tester.pumpAndSettle();
      await tester.tap(finder.last);
      await tester.pumpAndSettle();
    }

    Finder nav(String label) =>
        find.descendant(of: find.byType(NavigationBar), matching: find.text(label));
    Finder field(String label) => find.widgetWithText(TextField, label);

    await tap(find.text(s.loadToConfirm));
    await shot('load');
    await tap(find.widgetWithText(FilledButton, s.confirm));
    expect(find.text(s.loadToConfirm), findsNothing);

    await tap(nav(s.navCustomers));
    await tap(find.text('بقالة النور'));
    await tap(find.text(s.checkIn));
    await waitFor(find.text(s.checkOut));
    await shot('customer');

    await tap(find.text(s.sell));
    await tap(find.text('شاي ٢٥٠ جم'));
    await tester.enterText(field(s.quantity), '6');
    await tap(find.widgetWithText(FilledButton, s.addToCart));
    await waitFor(find.textContaining(s.cartWord));
    // Going back with products on the invoice asks first.
    await tap(find.byType(BackButton));
    await waitFor(find.text(s.discardTitle));
    await tap(find.text(s.stay));
    await shot('sale');
    await tap(find.widgetWithText(FilledButton, s.saveInvoice));
    await waitFor(find.text(s.sharePdf));
    await shot('receipt');

    // The PDF is built from what is on screen.
    final paper = tester.renderObject<RenderRepaintBoundary>(find
        .ancestor(of: find.textContaining('INV-000001'), matching: find.byType(RepaintBoundary))
        .first);
    final pdf = await tester.runAsync(() => receiptPdf(paper, 'test-receipt'));
    expect(pdf!.readAsBytesSync().take(4), '%PDF'.codeUnits);
    // Theirs at the top, not ours.
    expect(find.text('شركة النور للتوزيع'), findsOneWidget);
    await tap(find.byType(BackButton));

    await tap(find.text(s.collect));
    await tester.enterText(field(s.amount), '50');
    await tap(find.widgetWithText(FilledButton, s.save));
    await tap(find.text(s.returnGoods));
    await tap(find.text(s.withoutInvoice));
    await tap(find.textContaining('INV-000001'));
    await tap(find.text(s.product));
    await tap(find.text('شاي ٢٥٠ جم'));
    await tester.enterText(field(s.quantityBase), '1');
    await tester.enterText(field(s.reason), 'عبوة مفتوحة');
    await tap(find.widgetWithText(FilledButton, s.save));
    await tap(find.text(s.checkOut));
    await tap(find.widgetWithText(FilledButton, s.save));
    await tap(find.byType(BackButton));

    await tap(nav(s.navMyStock));
    await waitFor(find.text('34'));
    await shot('stock');
    await tap(nav(s.navRecords));
    await waitFor(find.textContaining('INV-000001'));
    await shot('records');
    await tap(nav(s.navToday));
    await tap(find.text(s.newExpense));
    await tap(find.text(s.category));
    await tap(find.text('وقود'));
    await tester.enterText(field(s.amount), '75');
    await tap(find.widgetWithText(FilledButton, s.save));
    await waitFor(find.text('\u206675.00\u2069'));
    await shot('today');

    await tap(find.widgetWithText(OutlinedButton, s.syncNow));
    await waitFor(find.text(s.synced));
    expect(find.textContaining(s.pendingSync), findsNothing);
    await shot('synced');
    await tap(nav(s.navRecords));
    await waitFor(find.textContaining(s.received2));
    expect(find.textContaining(s.conflictState), findsNothing);
    await shot('records-sent');
    // The sale is not counted back into stock by the fresh download.
    await tap(nav(s.navMyStock));
    await waitFor(find.text('34'));
    await tap(nav(s.navToday));

    // A collection has a receipt too, and a question from the office can be
    // answered. The office's side of that is covered by the logic tests, so the
    // question is written straight into the phone's database here.
    await tap(nav(s.navRecords));
    await tap(find.textContaining('COL-000001'));
    await waitFor(find.text(s.sharePdf));
    await shot('collection-receipt');
    await tap(find.byType(BackButton));
    final controller = tester.widget<HomeScreen>(find.byType(HomeScreen)).controller;
    await tester.runAsync(() => controller.field.db.customStatement(
        "UPDATE sync_outbox SET review_state = 'clarification', review_reason = 'مين استلم؟' "
        "WHERE type = 'collection'"));
    controller.changed();
    await tap(find.textContaining('مين استلم؟'));
    await tester.enterText(field(s.yourReply), 'صاحب المحل');
    await shot('reply');
    await tap(find.widgetWithText(FilledButton, s.confirm));
    expect(find.textContaining('مين استلم؟'), findsNothing);
    await tap(nav(s.navToday));

    // An invoice the office printed: the customer takes four of the five, and it
    // keeps its number and the office's price.
    await tap(nav(s.navCustomers));
    await waitFor(find.text(s.officeInvoiceReady));
    await shot('customers-office');
    await tap(find.text('سوبر ماركت الهدى'));
    await waitFor(find.textContaining('INV-000001'));
    await shot('office-invoice');
    await tap(find.widgetWithText(FilledButton, s.deliverInvoice));
    await waitFor(find.textContaining('32.00'));
    await tap(find.byTooltip(s.fewer));
    await waitFor(find.text('\u2066128.00\u2069'));
    await shot('office-delivery');
    await tap(find.widgetWithText(FilledButton, s.saveInvoice));
    await waitFor(find.text(s.sharePdf));
    expect(find.textContaining('INV-000001'), findsOneWidget);
    await shot('office-receipt');
    await tap(find.byType(BackButton));
    expect(find.text(s.officeInvoiceReady), findsNothing);
    await tap(find.byType(BackButton));
    await tap(nav(s.navToday));

    // The count at the end of the day: everything still held, and the cash.
    await tap(find.text(s.sendSettlement));
    await waitFor(field(s.cashToHandOver));
    await tester.enterText(field('شاي ٢٥٠ جم'), '31');
    // No cash written is a question not answered, not a zero.
    await tap(find.widgetWithText(FilledButton, s.confirm));
    await waitFor(find.text(s.enterCash));
    await tester.enterText(field(s.cashToHandOver), '100');
    await shot('settlement');
    await tap(find.widgetWithText(FilledButton, s.confirm));
    await waitFor(find.text(s.settlementSent));
    await tap(find.widgetWithText(OutlinedButton, s.syncNow));
    await waitFor(find.text(s.synced));
    expect(find.textContaining(s.pendingSync), findsNothing);

    for (final (choice, name) in [(s.themeLight, 'light'), (s.themeDark, 'dark')]) {
      await tester.tap(find.byTooltip(s.account));
      await tester.pumpAndSettle();
      if (name == 'light') await shot('account');
      await tester.tap(find.text(choice));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(100, 100));
      await tester.pumpAndSettle();
      await shot(name);
    }

    // English, with the phone's text half as large again: an overflow fails.
    await tester.tap(find.byTooltip(s.account));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    if (find.text('Appearance').evaluate().isNotEmpty) {
      await tester.tapAt(const Offset(100, 100));
      await tester.pumpAndSettle();
    }
    const en = Strings(Locale('en'));
    expect(find.text(en.synced), findsOneWidget, reason: 'the message follows the language');
    for (final scale in [1.0, 1.5]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpAndSettle();
      final size = scale == 1 ? 'en' : 'large';
      for (final (tab, name) in [
        (en.navCustomers, 'customers'),
        (en.navMyStock, 'stock'),
        (en.navRecords, 'records'),
        (en.navToday, 'today')
      ]) {
        await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)));
        await tester.pumpAndSettle();
        await shot('$size-$name');
      }
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(en.navCustomers)));
      await tester.pumpAndSettle();
      await tap(find.text('بقالة النور'));
      expect(find.text(en.customerCredit), findsOneWidget);
      await shot('$size-customer');
      for (final (button, name) in [(en.sell, 'sale'), (en.collect, 'collect'), (en.returnGoods, 'return')]) {
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();
        await shot('$size-$name');
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    }
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}
