import 'package:uuid/uuid.dart';

import 'desktop_database.dart';

/// The top of every printed paper. [logo] is empty or a PNG as base64.
typedef PaperHead = ({String business, String line, String logo, bool warehouse});

class AppSettings {
  AppSettings(this._db);

  static const serverEpochKey = 'server_epoch';
  static const businessNameKey = 'business_name';
  /// On everything printed, beside [businessNameKey]: a PNG as base64, one line
  /// under the name (address, phone, tax number), and '1' to name the warehouse.
  static const logoKey = 'invoice_logo';
  static const paperLineKey = 'invoice_line';
  static const paperWarehouseKey = 'invoice_warehouse';
  static const backupDirectoryKey = 'backup_directory';
  static const localeKey = 'locale';
  static const certificateKey = 'tls_certificate_pem';
  static const privateKeyKey = 'tls_private_key_pem';

  final DesktopDatabase _db;

  Future<String?> read(String key) async =>
      (await (_db.select(_db.applicationSettings)..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<PaperHead> paperHead() async => (
        business: await read(businessNameKey) ?? '',
        line: await read(paperLineKey) ?? '',
        logo: await read(logoKey) ?? '',
        warehouse: await read(paperWarehouseKey) == '1',
      );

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
