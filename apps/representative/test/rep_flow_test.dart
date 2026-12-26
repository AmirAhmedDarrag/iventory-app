import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';
import 'package:khazanti_rep/src/rep_controller.dart';
import 'package:khazanti_rep/src/secrets.dart';
import 'package:khazanti_server/khazanti_server.dart';

const hasher = PasswordHasher(memoryKiB: 1024, iterations: 1);

class MemorySecrets implements SecretStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

/// The phone's logic against a real desktop server over TLS on loopback.
void main() {
  late DesktopDatabase central;
  late RepresentativeDatabase local;
  late DeviceRegistry devices;
  late LocalServer server;
  late Actor boss;
  late String representativeId;
  late RepController phone;

  setUp(() async {
    central = DesktopDatabase(NativeDatabase.memory());
    local = RepresentativeDatabase(NativeDatabase.memory());
    final audit = AuditTrail(central);
    final settings = AppSettings(central);
    final accounts = Accounts(central, audit, hasher: hasher);
    devices = DeviceRegistry(central, audit);
    boss = await accounts.createOwner(username: 'boss', displayName: 'Boss', password: 'correct horse');
    representativeId = await accounts.createRepresentative(boss,
        username: 'ali', displayName: 'Ali', password: 'password-1', code: 'R1');
    server = LocalServer(
        certificate: await ServerCertificate.loadOrCreate(settings),
        accounts: accounts,
        devices: devices,
        settings: settings,
        snapshots: FieldSnapshot(central),
        copies: OfficeCopy(central),
inbox: Inbox(central, audit, Inventory(central, audit, Catalog(central, audit)),
            attachments: Directory.systemTemp.createTempSync('khazanti-inbox')),
audit: audit);
    await server.start(address: InternetAddress.loopbackIPv4, port: 0);
    phone = RepController(
        database: local, secrets: MemorySecrets(), discover: () async => [], hasher: hasher, retryDelays: const []);
  });
  tearDown(() async {
    phone.dispose();
    await server.stop();
    await central.close();
    await local.close();
  });

  Future<void> pairAndApprove() async {
    await phone.pair(server.createPairingOffer(boss, representativeId, ['127.0.0.1']),
        platform: 'android', deviceName: 'Phone');
    expect(phone.stage, Stage.waitingApproval);
    await devices.confirm(boss, (await devices.all()).single.device.id);
    await phone.checkApproval();
    expect(phone.stage, Stage.signedOut);
  }

  test('pairs, signs in, then signs in again with the desktop off', () async {
    await pairAndApprove();
    await phone.signIn('ali', 'password-1');
    expect((phone.stage, phone.connected, phone.representativeCode), (Stage.signedIn, true, 'R1'));

    phone.signOut();
    await server.stop();
    await expectLater(phone.signIn('ali', 'wrong-password'), throwsA(isA<WrongCredentials>()));
    await phone.signIn('ALI', 'password-1');
    expect((phone.stage, phone.connected), (Stage.signedIn, false));
  });

  test('the first sign-in cannot happen offline', () async {
    await pairAndApprove();
    await server.stop();
    await expectLater(phone.signIn('ali', 'password-1'), throwsA(isA<NeedsNetwork>()));
  });

  test('a revoked phone loses its offline sign-in once it hears about it', () async {
    await pairAndApprove();
    await phone.signIn('ali', 'password-1');
    phone.signOut();
    await devices.revoke(boss, (await devices.all()).single.device.id);
    await expectLater(phone.signIn('ali', 'password-1'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', ApiErrorCode.deviceNotAuthorized)));
    await server.stop();
    await expectLater(phone.signIn('ali', 'password-1'), throwsA(isA<NeedsNetwork>()));
  });

  test('keeps its state across a restart and can be unpaired', () async {
    await pairAndApprove();
    final restarted = RepController(database: local, secrets: MemorySecrets(), discover: () async => []);
    await restarted.load();
    expect(restarted.stage, Stage.signedOut);
    restarted.dispose();
    await phone.unpair();
    expect(phone.stage, Stage.unpaired);
    expect(await local.setting('device_id'), isNull);
  });
}
