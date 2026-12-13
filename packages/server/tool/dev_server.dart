// A throwaway desktop for trying the phone app on a simulator. In memory, on
// loopback only, with test accounts that exist nowhere else. Approves every
// phone that pairs. Run: dart run tool/dev_server.dart
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_server/khazanti_server.dart';

const port = 8799;

Future<void> main() async {
  final started = DateTime.now();
  final database = DesktopDatabase(NativeDatabase.memory());
  final audit = AuditTrail(database);
  final settings = AppSettings(database);
  final accounts = Accounts(database, audit);
  final devices = DeviceRegistry(database, audit);
  final owner =
      await accounts.createOwner(username: 'dev-owner', displayName: 'Dev', password: 'dev-password-1');
  final representative = await accounts.createRepresentative(owner,
      username: 'dev-rep', displayName: 'مندوب تجريبي', password: 'dev-password-2', code: 'R1');
  final server = LocalServer(
      certificate: await ServerCertificate.loadOrCreate(settings),
      accounts: accounts,
      devices: devices,
      settings: settings,
      audit: audit,
      // Frozen, so the pairing code outlives a slow first build.
      clock: () => started);
  await server.start(address: InternetAddress.loopbackIPv4, port: port);
  server.onPairingRequest = () async {
    for (final d in await devices.all()) {
      if (d.device.status == 'pending') await devices.confirm(owner, d.device.id);
    }
  };
  final offer = server.createPairingOffer(owner, representative, ['127.0.0.1']);
  stdout.writeln('CODE ${base64.encode(utf8.encode(offer.encode()))}');
}
