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
    await shot('home');

    for (final (choice, name) in [(s.themeLight, 'light'), (s.themeDark, 'dark')]) {
      await tester.tap(find.byTooltip(s.appearance));
      await tester.pumpAndSettle();
      await tester.tap(find.text(choice));
      await tester.pumpAndSettle();
      await shot(name);
    }
  });
}
