import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_rep/src/app.dart';

/// What someone without a desktop can do, the Google Play reviewer included:
/// open the demo, sell, collect, sync and leave. Needs no server.
///   flutter test integration_test/demo_test.dart -d `device`
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the demo, in both languages', (tester) async {
    var s = const Strings(Locale('ar'));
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
      final png = await (await render.toImage(pixelRatio: 2.5)).toByteData(format: ui.ImageByteFormat.png);
      final file = File('${Directory.systemTemp.path}/khazanti-rep-demo-$name.png')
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

    Finder nav(String label) =>
        find.descendant(of: find.byType(NavigationBar), matching: find.text(label));
    Finder field(String label) => find.widgetWithText(TextField, label);

    for (final language in ['ar', 'en']) {
      await waitFor(find.text(s.pairTitle));
      await shot('$language-start');
      await tap(find.text(s.demoStart));
      await waitFor(find.textContaining('TRP-000001'));
      expect(find.text(s.demoBar), findsOneWidget);
      await shot('$language-today');
      await tap(find.text(s.loadToConfirm));
      await tap(find.widgetWithText(FilledButton, s.confirm));

      await tap(nav(s.navCustomers));
      await tap(find.text(language == 'ar' ? 'ماركت السلام' : 'El Salam Market'));
      expect(find.textContaining('425.00'), findsWidgets);
      await tap(find.text(s.checkIn));
      await tap(find.text(s.sell));
      await tap(find.text(language == 'ar' ? 'سكر 1 كجم' : 'Sugar 1 kg'));
      await tester.enterText(field(s.quantity), '10');
      await tap(find.widgetWithText(FilledButton, s.addToCart));
      await tap(find.widgetWithText(FilledButton, s.saveInvoice));
      await waitFor(find.text(s.sharePdf));
      await shot('$language-receipt');
      await tap(find.byType(BackButton));
      await tap(find.text(s.collect));
      await tester.enterText(field(s.amount), '100');
      await tap(find.widgetWithText(FilledButton, s.save));
      // The collection hands its receipt over at once.
      await waitFor(find.text(s.sharePdf));
      await tap(find.byType(BackButton));
      await tap(find.text(s.checkOut));
      await tap(find.widgetWithText(FilledButton, s.save));
      await tap(find.byType(BackButton));

      await tap(nav(s.navToday));
      await tap(find.widgetWithText(OutlinedButton, s.syncNow));
      await waitFor(find.text(s.synced));
      await tap(nav(s.navRecords));
      await waitFor(find.textContaining(s.received2));
      expect(find.textContaining(s.conflictState), findsNothing);
      await shot('$language-records');
      await tap(find.text(s.demoLeave));
      await waitFor(find.text(s.pairTitle));
      expect(find.text(s.demoBar), findsNothing);
      await tester.pump(const Duration(milliseconds: 1500));
      if (language == 'ar') {
        await tap(find.text(s.language));
        s = const Strings(Locale('en'));
      }
    }
  });
}
