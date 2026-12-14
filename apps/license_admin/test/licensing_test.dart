/// The two applications together: the admin app signs, the desktop checks.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khazanti_admin/src/database.dart' show AdminDatabase;
import 'package:khazanti_admin/src/signing.dart';
import 'package:khazanti_admin/src/store.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_license_format/khazanti_license_format.dart';

const passphrase = 'a long signing passphrase';
const day = Duration(days: 1);
const computer = {'system_uuid': 'UUID-1', 'system_serial': 'SERIAL-1'};

({Map<String, String> values, Vault vault}) memoryVault() {
  final values = <String, String>{};
  return (values: values, vault: (read: (k) async => values[k], write: (k, v) async => values[k] = v));
}

Matcher rejects(LicenseRejection reason) =>
    throwsA(isA<LicenseException>().having((e) => e.reason, 'reason', reason));
Matcher adminFails(AdminError error) =>
    throwsA(isA<AdminException>().having((e) => e.error, 'error', error));
final blocked = throwsA(isA<LicenseBlocked>());

void main() {
  var now = DateTime.utc(2026, 1, 10);
  DateTime clock() => now;
  const hasher = PasswordHasher(memoryKiB: 1024, iterations: 1);

  late AdminStore admin;
  late SigningKey key;
  late String customer;
  late DesktopDatabase db;
  late Licensing licensing;
  late Catalog catalog;
  late Actor owner;
  late Map<String, String> secrets;
  var hardware = computer;

  Licensing desktop(DesktopDatabase database, Map<String, String> store) => Licensing(
        database,
        AuditTrail(database, clock: clock),
        secrets: (read: (k) async => store[k], write: (k, v) async => store[k] = v),
        trustedKeys: {key.keyId: key.publicKey},
        fingerprint: () async => DeviceFingerprint.fromIdentifiers(hardware),
        clock: clock,
      );

  setUp(() async {
    now = DateTime.utc(2026, 1, 10);
    hardware = computer;
    admin = AdminStore(AdminDatabase(NativeDatabase.memory()), memoryVault().vault,
        clock: clock, hasher: hasher);
    await admin.createAdmin('Owner', 'admin password');
    key = await admin.createKey(passphrase);
    customer = await admin.saveCustomer(name: 'Hany', businessName: 'Hany Stores');

    db = DesktopDatabase(NativeDatabase.memory());
    secrets = {};
    licensing = desktop(db, secrets);
    final audit = AuditTrail(db, clock: clock);
    catalog = Catalog(db, audit);
    owner = await Accounts(db, audit, hasher: hasher)
        .createOwner(username: 'boss', displayName: 'Boss', password: 'correct horse');
  });
  tearDown(() async {
    await db.close();
    await admin.db.close();
  });

  Terms terms([LicenseType type = LicenseType.monthly, int phones = 2]) =>
      (type: type, endsAt: null, maxRepDevices: phones, features: const <String>[]);
  Future<String> issue([LicenseType type = LicenseType.monthly]) async => admin.issue(
      customerId: customer,
      deviceCode: await licensing.deviceCode(),
      terms: terms(type),
      passphrase: passphrase);
  Future<LicenseState> state() async => (await licensing.enforce()).state;
  Future<String> work() => catalog.saveCategory(owner, 'Category ${now.microsecondsSinceEpoch}');
  Future<String> licenseId() async => (await admin.licenses(customer)).single.licenseId;

  test('request, sign, import: the desktop starts working', () async {
    expect(await state(), LicenseState.unlicensed);
    await expectLater(work(), blocked);

    await licensing.import(await issue());

    final status = await licensing.enforce();
    expect(status.state, LicenseState.valid);
    expect(status.license!.customerName, 'Hany Stores');
    expect(status.license!.expiresAt, DateTime.utc(2026, 2, 10).millisecondsSinceEpoch);
    expect(db.maxRepDevices, 2);
    await work();
  });

  test('an edited, re-signed or foreign file is refused and changes nothing', () async {
    final file = await issue();
    final parts = file.split('.');
    final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))))
        as Map<String, Object?>;
    final longer = encodeSegment(utf8.encode(jsonEncode({...payload, 'maxRepDevices': 500})));
    await expectLater(licensing.import('${parts[0]}.$longer.${parts[2]}'), rejects(LicenseRejection.badSignature));

    // Someone else's key, claiming to be ours.
    final forger = await SigningKey.create('another passphrase');
    final forged = await forger.sign(payload, 'another passphrase');
    await expectLater(licensing.import(forged), rejects(LicenseRejection.unknownKey));
    final disguised = unsignedText(licensePrefix, {...payload, 'keyId': key.keyId});
    await expectLater(licensing.import('$disguised.${forged.split('.').last}'),
        rejects(LicenseRejection.badSignature));
    await expectLater(licensing.import('hello'), rejects(LicenseRejection.malformed));
    expect(await state(), LicenseState.unlicensed);

    // A long code that was wrapped on the way still works.
    await licensing.import('${file.substring(0, 40)}\n  ${file.substring(40)}\n');
    expect(await state(), LicenseState.valid);
  });

  test('a licence works on its computer only, and again after reinstalling', () async {
    final file = await issue();
    await licensing.import(file);

    // Nothing is left of the first installation: the same file is enough.
    final again = DesktopDatabase(NativeDatabase.memory());
    addTearDown(again.close);
    final reinstalled = desktop(again, {});
    await reinstalled.import(file);
    expect((await reinstalled.status()).state, LicenseState.valid);
    expect(await reinstalled.licenseText(), file);
    await reinstalled.import(file);

    // The database and secrets copied to another computer.
    hardware = {'system_uuid': 'UUID-2', 'system_serial': 'SERIAL-2'};
    licensing = desktop(db, secrets);
    expect(await state(), LicenseState.otherComputer);
    await expectLater(work(), blocked);
    final other = DesktopDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    await expectLater(desktop(other, {}).import(file), rejects(LicenseRejection.wrongDevice));

    // The owner moves the same licence to it.
    final moved = await admin.issue(
        customerId: customer,
        deviceCode: await licensing.deviceCode(),
        terms: terms(),
        passphrase: passphrase,
        replacing: await licenseId());
    await licensing.import(moved);
    expect(await state(), LicenseState.valid);

    // A computer that cannot be identified stays shut.
    hardware = {'system_serial': 'To be filled by O.E.M.'};
    expect((await desktop(db, secrets).status()).state, LicenseState.otherComputer);
  });

  test('reminder, then the licence ends on its day; renewal brings it back', () async {
    final first = await issue();
    await licensing.import(first);

    now = DateTime.utc(2026, 2, 1);
    expect(await state(), LicenseState.expiringSoon);
    await work();
    now = DateTime.utc(2026, 2, 10);
    expect(await state(), LicenseState.expired);
    await expectLater(work(), blocked);
    // Nothing is deleted.
    expect(await db.select(db.categories).get(), isNotEmpty);
    await expectLater(licensing.import(first), rejects(LicenseRejection.expired));

    final renewed = await admin.reissue(
        licenseId: await licenseId(), terms: terms(), passphrase: passphrase, renew: true);
    await licensing.import(renewed);
    expect(await state(), LicenseState.valid);
    await work();
    // The earlier file cannot be brought back; the current one does no harm.
    await expectLater(licensing.import(first), rejects(LicenseRejection.oldSequence));
    await licensing.import(renewed);
  });

  test('an ended licence brought back with the clock set back stays ended', () async {
    final first = await issue(), second = await issue();
    await licensing.import(first);
    await licensing.import(second);
    now = DateTime.utc(2026, 3, 1);
    expect(await state(), LicenseState.expired);
    now = DateTime.utc(2026, 1, 15);
    await expectLater(licensing.import(first), rejects(LicenseRejection.expired));
    await expectLater(licensing.import(second), rejects(LicenseRejection.expired));
    expect(await state(), LicenseState.expired);
  });

  test('renewing early adds the period to what is left', () async {
    await issue();
    now = now.add(day);
    await admin.reissue(licenseId: await licenseId(), terms: terms(), passphrase: passphrase, renew: true);
    expect((await admin.licenses(customer)).single.expiresAt, DateTime.utc(2026, 3, 10).millisecondsSinceEpoch);
  });

  test('changing phones or moving computers adds no time', () async {
    await licensing.import(await issue());
    final paidFor = DateTime.utc(2026, 2, 10).millisecondsSinceEpoch;
    now = DateTime.utc(2026, 1, 25);
    final more = await admin.reissue(
        licenseId: await licenseId(), terms: terms(LicenseType.monthly, 9), passphrase: passphrase, renew: false);
    await licensing.import(more);
    expect((await licensing.enforce()).license!.expiresAt, paidFor);
    await admin.issue(
        customerId: customer,
        deviceCode: await licensing.deviceCode(),
        terms: terms(),
        passphrase: passphrase,
        replacing: await licenseId());
    expect((await admin.licenses(customer)).single.expiresAt, paidFor);
  });

  test('the renewal list holds what ends soon, not the revoked or the lifetime', () async {
    Future<String> issue(LicenseType type) async {
      await admin.issue(
          customerId: customer,
          deviceCode: await licensing.deviceCode(),
          terms: (type: type, endsAt: null, maxRepDevices: 2, features: const []),
          passphrase: passphrase);
      return (await admin.licenses(customer)).last.licenseId;
    }

    await issue(LicenseType.lifetime);
    await issue(LicenseType.annual);
    final trial = await issue(LicenseType.trial);
    final soon = await admin.expiring();
    expect(soon.single.license.licenseType, 'trial');
    expect(soon.single.customer.name, 'Hany');
    // Just ended still matters; long ended does not.
    now = now.add(day * 20);
    expect(await admin.expiring(), hasLength(1));
    now = now.add(day * 60);
    expect(await admin.expiring(), isEmpty);
    now = now.subtract(day * 80);
    await admin.revoke(licenseId: trial, reason: 'x', passphrase: passphrase);
    expect(await admin.expiring(), isEmpty);
  });

  test('a month added to the end of January ends in February', () {
    expect(endOf(terms(), DateTime.utc(2026, 1, 31)), DateTime.utc(2026, 2, 28));
    expect(endOf(terms(LicenseType.annual), DateTime.utc(2028, 2, 29)), DateTime.utc(2029, 2, 28));
  });

  test('turning the clock back does not revive a licence', () async {
    await licensing.import(await issue());
    now = DateTime.utc(2026, 3, 1);
    expect(await state(), LicenseState.expired);

    now = DateTime.utc(2026, 1, 15);
    final status = await licensing.enforce();
    expect(status.state, LicenseState.expired);
    expect(status.clockBehind, isTrue);

    // Clearing the mark in the database is not enough: the secure store has it.
    await db.customStatement("DELETE FROM application_settings WHERE key = 'license_trusted_time'");
    expect(await state(), LicenseState.expired);
  });

  test('a revocation applies once imported, and only to its licence', () async {
    final file = await issue();
    await licensing.import(file);
    final revocation = await admin.revoke(
        licenseId: await licenseId(), reason: 'not paid', passphrase: passphrase);
    expect(await state(), LicenseState.valid);

    await licensing.import(revocation);
    expect(await state(), LicenseState.revoked);
    await expectLater(work(), blocked);
    await expectLater(licensing.import(file), rejects(LicenseRejection.oldSequence));
    expect(await state(), LicenseState.revoked);
  });

  test('an older copy of the database gets the newest licence back', () async {
    await licensing.import(await issue());
    await licensing.import(
        await admin.revoke(licenseId: await licenseId(), reason: 'not paid', passphrase: passphrase));
    // As after restoring a backup made before any licence: the secure store stays.
    final older = DesktopDatabase(NativeDatabase.memory());
    addTearDown(older.close);
    final restored = desktop(older, secrets);
    await restored.reapply();
    expect((await restored.status()).state, LicenseState.revoked);
    await restored.reapply();
  });

  test('the licence limits the number of representative phones', () async {
    await licensing.import(await admin.issue(
        customerId: customer,
        deviceCode: await licensing.deviceCode(),
        terms: terms(LicenseType.lifetime, 1),
        passphrase: passphrase));
    await licensing.enforce();
    final accounts = Accounts(db, AuditTrail(db), hasher: hasher);
    final devices = DeviceRegistry(db, AuditTrail(db));
    Future<String> pair(String name) async {
      final representative = await accounts.createRepresentative(owner,
          username: name, displayName: name, password: 'password-1', code: name);
      return (await devices.registerPending(
              representativeId: representative,
              publicKey: Uint8List.fromList(List.filled(32, name.length)),
              platform: 'android',
              name: name))
          .id;
    }

    final first = await pair('a'), second = await pair('bb');
    await devices.confirm(owner, first);
    await expectLater(devices.confirm(owner, second),
        throwsA(isA<LicenseBlocked>().having((e) => e.deviceLimit, 'deviceLimit', isTrue)));
    await devices.suspend(owner, first);
    await devices.confirm(owner, second);
  });

  test('the key signs only with its passphrase and is never stored in clear', () async {
    final device = await licensing.deviceCode();
    await expectLater(
        admin.issue(customerId: customer, deviceCode: device, terms: terms(), passphrase: 'wrong passphrase'),
        throwsA(isA<WrongPassphrase>()));
    expect(await admin.licenses(customer), isEmpty);
    final seed = await unseal(key.sealedSeed, passphrase);
    expect(key.encode(), isNot(contains(base64.encode(seed))));
    await expectLater(admin.createKey(passphrase), adminFails(AdminError.keyExists));

    // One mistyped letter is noticed; case, spaces and dashes do not matter.
    final wrong = (device.startsWith('0') ? '1' : '0') + device.substring(1);
    expect(() => admin.readDevice(wrong), adminFails(AdminError.badRequest));
    expect(admin.readDevice(device.toLowerCase().replaceAll('-', ' ')), DeviceCode.toFingerprintHex(device));
  });

  test('wrong sign-in passwords lock the admin app for longer each time', () async {
    admin.adminId = null;
    for (var i = 0; i < AdminStore.maxAttempts; i++) {
      await expectLater(admin.signIn('nope'), adminFails(AdminError.wrongPassword));
    }
    await expectLater(admin.signIn('admin password'), adminFails(AdminError.locked));
    now = now.add(const Duration(minutes: 2));
    await admin.signIn('admin password');
  });

  group('forgotten sign-in', () {
    late Accounts accounts;
    late Recovery recovery;
    setUp(() async {
      accounts = Accounts(db, AuditTrail(db, clock: clock), hasher: hasher, clock: clock);
      recovery = Recovery(accounts, licensing, clock: clock);
      await licensing.import(await issue());
    });
    Future<String> answer([String? code]) async =>
        admin.signReset(code: code ?? await recovery.code(), passphrase: passphrase);

    test('the product owner answers, the owner sets a new password, once', () async {
      final code = await recovery.code();
      expect(await recovery.code(), code, reason: 'the same until used');
      expect((await admin.resetCustomer(code.toLowerCase())).name, 'Hany');
      final reply = await answer(code);
      final found = (await recovery.check(reply)).single;
      expect(found.username, 'boss');

      await expectLater(recovery.finish(reply, found.id, 'short'), throwsA(isA<AccountException>()));
      await recovery.finish(reply, found.id, 'a new password');
      expect((await accounts.signIn('boss', 'correct horse')).actor, isNull);
      expect((await accounts.signIn('boss', 'a new password')).actor?.role, Role.owner);
      final actions = await db.customSelect('SELECT action FROM audit_logs').get();
      expect(actions.map((r) => r.read<String>('action')), contains('user.password_recovered'));

      await expectLater(recovery.finish(reply, found.id, 'another password'), rejects(LicenseRejection.oldSequence));
      expect(await recovery.code(), isNot(code));
      await expectLater(recovery.check(reply), rejects(LicenseRejection.oldSequence));
    });

    test('it lifts a lock, and only the owner comes back this way', () async {
      final clerk = await accounts.createUser(owner,
          username: 'clerk', displayName: 'Clerk', password: 'clerk password', role: Role.storekeeper);
      for (var i = 0; i < 6; i++) {
        await accounts.signIn('boss', 'nope');
      }
      expect((await accounts.signIn('boss', 'correct horse')).lockedUntil, isNotNull);
      final reply = await answer();
      expect((await recovery.check(reply)).map((u) => u.username), ['boss']);
      await expectLater(recovery.finish(reply, clerk, 'a new password'), throwsA(isA<AccountException>()));
      await recovery.finish(reply, owner.userId, 'a new password');
      expect((await accounts.signIn('boss', 'a new password')).actor, isNotNull);
    });

    test('refuses old codes, other computers, other keys and licences', () async {
      final late = await answer();
      now = now.add(const Duration(days: 8));
      await expectLater(recovery.check(late), rejects(LicenseRejection.oldSequence));

      final code = await recovery.code();
      await expectLater(recovery.check(await issue()), rejects(LicenseRejection.malformed));
      await expectLater(licensing.import(await answer(code)), rejects(LicenseRejection.malformed));
      final stranger = await SigningKey.create(passphrase);
      final (:device, :request) = ResetCode.decode(code);
      Future<String> forged(String device) => stranger.sign(
          {'kind': 'password_reset', 'productId': productId, 'device': device, 'request': request}, passphrase);
      await expectLater(recovery.check(await forged(device)), rejects(LicenseRejection.unknownKey));
      final elsewhere = await key.sign({
        'kind': 'password_reset',
        'productId': productId,
        'device': '1' * 64,
        'request': request,
      }, passphrase);
      await expectLater(recovery.check(elsewhere), rejects(LicenseRejection.wrongDevice));

      // The admin app tells the codes apart and knows its own computers.
      await expectLater(admin.resetCustomer(await licensing.deviceCode()), adminFails(AdminError.badReset));
      expect(() => admin.readDevice(code), adminFails(AdminError.badRequest));
      await expectLater(admin.resetCustomer(ResetCode.encode('2' * 64, List.filled(8, 1))),
          adminFails(AdminError.unknownComputer));
      await expectLater(admin.signReset(code: code, passphrase: 'wrong passphrase'), throwsA(isA<WrongPassphrase>()));
    });
  });

  test('a backup carries the key and the records to another phone', () async {
    await licensing.import(await issue());
    final backup = await admin.backup(passphrase);
    expect(backup, isNot(contains('Hany')));

    final next = AdminStore(AdminDatabase(NativeDatabase.memory()), memoryVault().vault,
        clock: clock, hasher: hasher);
    addTearDown(next.db.close);
    await expectLater(next.restore(backup, 'wrong passphrase'), throwsA(isA<WrongPassphrase>()));
    await next.restore(backup, passphrase);
    await next.signIn('admin password');
    final renewed = await next.reissue(
        licenseId: (await next.licenses(customer)).single.licenseId,
        terms: terms(LicenseType.annual),
        passphrase: passphrase,
        renew: true);
    await licensing.import(renewed);
    expect(await state(), LicenseState.valid);
    await expectLater(next.restore(backup, passphrase), adminFails(AdminError.notEmpty));
  });
}
