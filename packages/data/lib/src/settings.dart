import 'package:uuid/uuid.dart';

import 'desktop_database.dart';

class AppSettings {
  AppSettings(this._db);

  static const serverEpochKey = 'server_epoch';
  static const businessNameKey = 'business_name';
  static const backupDirectoryKey = 'backup_directory';
  static const localeKey = 'locale';
  static const certificateKey = 'tls_certificate_pem';
  static const privateKeyKey = 'tls_private_key_pem';

  final DesktopDatabase _db;

  Future<String?> read(String key) async =>
      (await (_db.select(_db.applicationSettings)..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> write(String key, String value) => _db.into(_db.applicationSettings).insertOnConflictUpdate(
      ApplicationSettingsCompanion.insert(
          key: key, value: value, updatedAt: DateTime.now().toUtc().millisecondsSinceEpoch));

  /// Identifies this copy of the data. A restore replaces it, which tells phones
  /// to send their retained operations again.
  Future<String> serverEpoch() => _db.transaction(() async {
        final existing = await read(serverEpochKey);
        if (existing != null) return existing;
        final created = const Uuid().v4();
        await write(serverEpochKey, created);
        return created;
      });
}
