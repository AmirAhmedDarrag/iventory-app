import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'src/app.dart';
import 'src/database.dart';
import 'src/store.dart';

export 'src/app.dart';

/// Kept on this phone only: not restored to another one by a device backup.
const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device));

Future<AdminStore> openStore() async {
  final Vault vault = (
    read: (key) => _storage.read(key: key),
    write: (key, value) => _storage.write(key: key, value: value),
  );
  const keyName = 'khazanti.admin.database_key';
  var key = await vault.read(keyName);
  if (key == null) {
    final random = Random.secure();
    key = base64.encode(List.generate(32, (_) => random.nextInt(256)));
    await vault.write(keyName, key);
  }
  final directory = await getApplicationSupportDirectory();
  await Directory(directory.path).create(recursive: true);
  return AdminStore(openAdminDatabase(File(p.join(directory.path, 'admin.db')), key), vault);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(LicenseAdminApp(store: await openStore()));
}
