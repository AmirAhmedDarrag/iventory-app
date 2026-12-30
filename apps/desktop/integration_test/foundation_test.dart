import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_desktop/src/app.dart';
import 'package:khazanti_desktop/src/services.dart';
import 'package:khazanti_desktop/src/state.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:khazanti_desktop/src/screens/side_nav.dart';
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

/// The real desktop screens on the real database and server, with temporary data.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first run, add a representative, offer pairing, back up', (tester) async {
    final directory = Directory.systemTemp.createTempSync('khazanti_ui');
    late Services services;
    final boundary = GlobalKey();
    const s = Strings(Locale('ar'));
    final licensor = await TestOwner.create();

    await tester.pumpWidget(RepaintBoundary(
      key: boundary,
      child: ProviderScope(
        overrides: [
          servicesProvider.overrideWith((ref) async {
            services = await Services.open(
                directory: directory, secrets: MemorySecrets(), licenseKeys: licensor.keys);
            await services.startServer(port: 0, advertise: false);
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

    Future<void> shot(String name) async {
      await tester.pumpAndSettle();
      final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage();
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('${Directory.systemTemp.path}/khazanti-$name.png')
        ..writeAsBytesSync(png!.buffer.asUint8List());
      debugPrint('SHOT ${file.path}');
    }

    Future<void> type(String label, String text) =>
        tester.enterText(find.widgetWithText(TextField, label), text);
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder.first);
      await tester.pumpAndSettle();
      await tester.tap(finder.first);
      await tester.pumpAndSettle();
    }

    final codeField = find.byKey(const ValueKey('license-code'));
    Future<void> useCode(String text) async {
      // enterText alone does not focus a field it has typed into before.
      await tap(codeField);
      await tester.enterText(codeField, text);
      await tap(find.widgetWithText(OutlinedButton, s.licUseCode));
    }

    // Nothing opens before activation, done here as a customer would.
    final shownCode = find.byKey(const ValueKey('device-code'));
    await waitFor(shownCode);
    expect(find.text(s.firstRunTitle), findsNothing);
    final deviceCode = tester.widget<SelectableText>(shownCode).data!;
    await shot('activation');
    await useCode('not a licence');
    await waitFor(find.text(s.licBadFile));
    await shot('activation-error');
    await useCode(await licensor.license(deviceCode));
    await waitFor(find.text(s.licDone));
    await shot('activation-done');
    await tap(find.text(s.licStart));

    await waitFor(find.text(s.firstRunTitle));
    await type(s.businessName, 'شركة التجربة للتوزيع');
    await type(s.paperLine, '12 شارع الجمهورية، القاهرة');
    await type(s.displayName, 'أحمد');
    await type(s.username, 'owner');
    await type(s.password, 'test-password-1');
    await type(s.recoveryPassphrase, 'test recovery passphrase');
    await tester.ensureVisible(find.text(s.firstRunTitle));
    await shot('first-run');
    await tap(find.byType(CheckboxListTile));
    await tap(find.widgetWithText(FilledButton, s.create));

    await waitFor(find.text(s.serverRunning));
    await shot('home');

    await tap(find.text(s.navGroupSetup));
    await tap(find.descendant(of: find.byType(SideNav), matching: find.text(s.navLicense)));
    await waitFor(find.text(s.licValid));
    await shot('license-active');

    // A revocation shuts everything; the next licence opens it where it was.
    final page = find
        .descendant(of: find.byKey(const ValueKey('license-page')), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(codeField, 200, scrollable: page);
    await useCode(await licensor.revocation(sequence: 2));
    await waitFor(find.text(s.licActivateTitle));
    expect(find.byType(SideNav), findsNothing);
    await shot('activation-revoked');
    await useCode(await licensor.license(deviceCode));
    await waitFor(find.text(s.licOld));
    await useCode(await licensor.license(deviceCode, sequence: 3));
    await waitFor(find.text(s.licDone));
    await tap(find.text(s.licStart));
    await waitFor(find.byType(SideNav));
    expect(services.license.value.state, LicenseState.valid);

    await tap(find.text(s.navGroupSetup));
    await tap(find.descendant(of: find.byType(SideNav), matching: find.text(s.navDevices)));
    await waitFor(find.text(s.noRepresentatives));
    await tap(find.text(s.addRepresentative));
    await type(s.displayName, 'محمود');
    await type(s.representativeCode, 'R1');
    await type(s.username, 'rep1');
    await type(s.password, 'test-password-2');
    await tap(find.widgetWithText(FilledButton, s.save));
    // Hashing the password takes a moment; the button appears once it is saved.
    await waitFor(find.text(s.pairPhone));

    await tap(find.text(s.pairPhone));
    await waitFor(find.byType(QrImageView));
    await shot('pairing');
    await tap(find.text(s.close));

    // A seller, who then sees only their own pages.
    Future<void> goTo(String place) => tap(find.descendant(of: find.byType(SideNav), matching: find.text(place)));
    await goTo(s.navUsers);
    await waitFor(find.text(s.everythingAllowed));
    await tap(find.text(s.addStaff));
    await type(s.displayName, 'سعاد');
    await type(s.username, 'store1');
    await type(s.password, 'test-password-3');
    await shot('add-staff');
    // From the seller's usual, and a look at the warehouses too.
    Finder level(Permission p, String text) =>
        find.descendant(of: find.byKey(ValueKey(p)), matching: find.text(text));
    await tester.ensureVisible(level(Permission.stockView, s.levelView));
    await tap(level(Permission.stockView, s.levelView));
    await shot('permissions');
    // Profits bring the cost with them, and go with it.
    final profits = find.byKey(const ValueKey(Permission.profitView)), costs = find.byKey(const ValueKey(Permission.costsView));
    await tester.ensureVisible(profits);
    await tap(profits);
    expect(tester.widget<Switch>(costs).value, isTrue);
    await tap(costs);
    expect(tester.widget<Switch>(profits).value, isFalse);
    await tap(find.widgetWithText(FilledButton, s.save));
    await waitFor(find.text(s.changedAccess));
    await shot('users');
    await tap(find.byTooltip(s.more));
    await tap(find.text(s.newPassword));
    await type(s.newPassword, 'test-password-4');
    await tap(find.widgetWithText(FilledButton, s.save));
    await waitFor(find.text(s.passwordChanged));
    final stored = await services.accounts.signIn('store1', 'test-password-4');
    expect(stored.actor!.role, Role.seller);
    expect(stored.actor!.permissions, {...Role.seller.permissions, Permission.stockView});

    // A message at the foot lies over the account button until it goes.
    Future<void> openAccount([Strings words = s]) async {
      for (var i = 0; i < 100 && find.byType(SnackBar).evaluate().isNotEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tap(find.byTooltip(words.account));
    }

    // Signed in as them: their pages, their buttons, and no others.
    await openAccount();
    await tap(find.text(s.signOut));
    await waitFor(find.text(s.forgotLink));
    await type(s.username, 'store1');
    await type(s.password, 'test-password-4');
    await tap(find.widgetWithText(FilledButton, s.signIn));
    await waitFor(find.byType(SideNav));
    await waitFor(find.text(s.availableStock));
    await shot('seller-home');
    Finder inNav(String place) => find.descendant(of: find.byType(SideNav), matching: find.text(place));
    for (final place in [s.navSales, s.navParties, s.navProducts, s.navStock]) {
      expect(inNav(place), findsOneWidget, reason: place);
    }
    await tap(inNav(s.navGroupSetup));
    for (final place in [
      s.navPurchases, s.navFinance, s.navValuation, s.navMovement, s.navReports, s.navUsers, s.navDevices, s.navBackup, s.navAudit //
    ]) {
      expect(inNav(place), findsNothing, reason: place);
    }
    expect(find.text(s.newPurchase), findsNothing);
    expect(find.text(s.inventoryValue), findsNothing);
    await goTo(s.navParties);
    await waitFor(find.text(s.noCustomers));
    expect(find.text(s.addCustomer), findsNothing);
    expect(find.text(s.suppliers), findsNothing);

    await openAccount();
    await tap(find.text(s.signOut));
    await waitFor(find.text(s.forgotLink));
    await type(s.username, 'owner');
    await type(s.password, 'test-password-1');
    await tap(find.widgetWithText(FilledButton, s.signIn));
    await waitFor(find.byType(SideNav));
    await tap(find.text(s.navGroupSetup));

    await openAccount();
    await tap(find.text(s.changePassword));
    await type(s.currentPassword, 'not my password');
    await type(s.newPassword, 'test-password-5');
    await tap(find.widgetWithText(FilledButton, s.save));
    await waitFor(find.text(s.wrongPassword));
    await tap(find.text(s.cancel));

    await tap(find.descendant(of: find.byType(SideNav), matching: find.text(s.navBackup)));
    await waitFor(find.text(s.backupNow));
    await tap(find.text(s.backupNow));
    await waitFor(find.text(s.backupDone));
    await shot('backup');

    // Switching language flips the layout direction.
    await openAccount();
    await tap(find.text(s.language));
    await waitFor(find.text(const Strings(Locale('en')).navDevices));
    await shot('english');

    const en = Strings(Locale('en'));
    for (final (choice, name) in [(en.themeLight, 'light'), (en.themeDark, 'dark')]) {
      await openAccount(en);
      await tap(find.text(choice));
      await waitFor(find.text(en.backupNow));
      await shot(name);
    }
    expect(await services.settings.read('theme'), 'dark');

    // The owner forgot how to sign in. Once in each language.
    var old = 'test-password-1';
    for (final (words, next) in [(en, 'recovered-1'), (s, 'recovered-2')]) {
      await openAccount(en);
      await tap(find.text(en.signOut));
      await waitFor(find.text(en.forgotLink));
      if (words == s) {
        await tap(find.text('العربية'));
        await waitFor(find.text(s.forgotLink));
      }
      await shot('forgot-${words.locale.languageCode}-signin');
      await tap(find.text(words.forgotLink));
      final resetCode = find.byKey(const ValueKey('reset-code'));
      await waitFor(resetCode);
      await shot('forgot-${words.locale.languageCode}-code');
      Future<void> answer(String text) async {
        await tap(codeField);
        await tester.enterText(codeField, text);
        await tap(find.widgetWithText(OutlinedButton, words.forgotUse));
      }

      await answer(await licensor.license(deviceCode, sequence: 9));
      await waitFor(find.text(words.forgotBad));
      await answer(await licensor.reset(tester.widget<SelectableText>(resetCode).data!));
      await waitFor(find.text(words.forgotNew));
      expect(find.text('owner'), findsOneWidget);
      await type(words.newPassword, 'short');
      await tap(find.widgetWithText(FilledButton, words.forgotSave));
      await waitFor(find.text(words.passwordTooShort));
      await tap(find.widgetWithText(TextField, words.newPassword));
      await type(words.newPassword, next);
      await shot('forgot-${words.locale.languageCode}-password');
      await tap(find.widgetWithText(FilledButton, words.forgotSave));
      await waitFor(find.text(words.forgotLink));
      // The username is filled in; the old password no longer works.
      expect(find.widgetWithText(TextField, 'owner'), findsOneWidget);
      expect((await services.accounts.signIn('owner', old)).actor, isNull);
      await type(words.password, next);
      await tap(find.widgetWithText(FilledButton, words.signIn));
      await waitFor(find.byType(SideNav));
      old = next;
    }

    // The first page is still reading; the data closes after it is done.
    await waitFor(find.text(s.serverRunning));
    await tester.pumpAndSettle();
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
