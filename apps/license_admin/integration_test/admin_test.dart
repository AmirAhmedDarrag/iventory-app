import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:khazanti_admin/main.dart';
import 'package:khazanti_admin/src/database.dart';
import 'package:khazanti_admin/src/store.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_license_format/khazanti_license_format.dart';

const shots = String.fromEnvironment('SHOTS');

/// The owner's real screens on the real encrypted database, issuing a licence
/// that a desktop then accepts. Temporary data and a throwaway key.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('set up, make the key, add a customer, sign a licence', (tester) async {
    final directory = Directory.systemTemp.createTempSync('khazanti_admin');
    final values = <String, String>{};
    final Vault vault = (read: (k) async => values[k], write: (k, v) async => values[k] = v);
    final store = AdminStore(openAdminDatabase(File('${directory.path}/admin.db'), 'test key'), vault);

    final desktop = DesktopDatabase(NativeDatabase.memory());
    final secrets = <String, String>{};
    Licensing licensing() => Licensing(desktop, AuditTrail(desktop),
        secrets: (read: (k) async => secrets[k], write: (k, v) async => secrets[k] = v),
        trustedKeys: {},
        fingerprint: () async =>
            DeviceFingerprint.fromIdentifiers({'system_uuid': 'uuid-1', 'system_serial': 'serial-1'}));

    final boundary = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: boundary, child: LicenseAdminApp(store: store)));

    // Signing and hashing take seconds, so wait for what comes after them.
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 600 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsWidgets);
    }

    Future<void> shot(String name) async {
      await tester.pumpAndSettle();
      if (shots.isEmpty) return;
      final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final png = await (await render.toImage(pixelRatio: 2)).toByteData(format: ui.ImageByteFormat.png);
      File('$shots/admin-$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    }

    Future<void> tap(Finder finder) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await waitFor(finder);
      await tester.ensureVisible(finder.last);
      await tester.pumpAndSettle();
      await tester.tap(finder.last);
      await tester.pumpAndSettle();
    }

    Future<void> type(String key, String text) async {
      final finder = find.byKey(ValueKey(key));
      await waitFor(finder);
      await tester.enterText(finder, text);
    }

    await waitFor(find.text('إنشاء الحساب'));
    await type('name', 'المالك');
    await type('password', 'test-password-1');
    await shot('setup');
    await tap(find.widgetWithText(FilledButton, 'إنشاء الحساب'));

    await tap(find.byIcon(Icons.key));
    await type('new-passphrase', 'a long test passphrase');
    await type('new-passphrase-again', 'a long test passphrase');
    await tap(find.widgetWithText(FilledButton, 'إنشاء المفتاح'));
    await waitFor(find.byKey(const ValueKey('build-value')));
    await shot('key');
    final built = tester.widget<SelectableText>(find.byKey(const ValueKey('build-value'))).data!;
    await tap(find.byType(BackButton));

    await tap(find.text('عميل جديد'));
    await type('customer-name', 'هاني');
    await type('customer-business', 'محلات هاني');
    await tap(find.widgetWithText(FilledButton, 'حفظ'));
    await tap(find.text('هاني'));
    await tap(find.text('رخصة جديدة'));

    await type('device', 'not a code');
    await waitFor(find.text('كود الجهاز غير صحيح. راجعه مع العميل.'));
    await type('device', await licensing().deviceCode());
    await waitFor(find.byIcon(Icons.computer));
    await type('passphrase', 'a long test passphrase');
    await shot('terms');
    await tap(find.widgetWithText(FilledButton, 'توقيع الرخصة'));
    await waitFor(find.byKey(const ValueKey('signed-file')));
    await shot('signed');

    // The desktop, built with the public half of that key, accepts the file.
    final signed = tester.widget<SelectableText>(find.byKey(const ValueKey('signed-file'))).data!;
    final [id, key] = built.split('=').last.split(':');
    final activated = Licensing(desktop, AuditTrail(desktop),
        secrets: (read: (k) async => secrets[k], write: (k, v) async => secrets[k] = v),
        trustedKeys: {id: base64Url.decode(base64Url.normalize(key))},
        fingerprint: () async =>
            DeviceFingerprint.fromIdentifiers({'system_uuid': 'uuid-1', 'system_serial': 'serial-1'}));
    await activated.import(signed);
    expect((await activated.status()).state, LicenseState.valid);

    await tap(find.byType(BackButton));
    await waitFor(find.text('سارية'));
    await shot('customer');
    await tap(find.text('سارية'));
    await shot('license');
    await tap(find.byType(BackButton));
    await tap(find.byType(BackButton));
    await tap(find.byTooltip('المظهر'));
    await tap(find.text('داكن'));
    expect(values['khazanti.admin.appearance'], 'dark');
    await shot('home-dark');
    await tap(find.byTooltip('المظهر'));
    await tap(find.text('فاتح'));

    // The customer forgot how to sign in: the code names them, the answer opens it.
    final accounts = Accounts(desktop, AuditTrail(desktop));
    final owner = await accounts.createOwner(username: 'hany', displayName: 'هاني', password: 'forgotten-1');
    final recovery = Recovery(accounts, activated);
    await tap(find.byTooltip('استرجاع دخول عميل'));
    await type('reset-code', await activated.deviceCode());
    await waitFor(find.text('كود الاسترجاع غير صحيح. يظهر للعميل عند «نسيت كلمة المرور».'));
    await type('reset-code', await recovery.code());
    await waitFor(find.text('محلات هاني'));
    await type('passphrase', 'a long test passphrase');
    await shot('reset');
    await tap(find.widgetWithText(FilledButton, 'توقيع الرد'));
    await waitFor(find.byKey(const ValueKey('signed-file')));
    final reply = tester.widget<SelectableText>(find.byKey(const ValueKey('signed-file'))).data!;
    await recovery.finish(reply, owner.userId, 'remembered-1');
    expect((await accounts.signIn('hany', 'remembered-1')).actor, isNotNull);

    await desktop.close();
    await store.db.close();
    directory.deleteSync(recursive: true);
  });
}
