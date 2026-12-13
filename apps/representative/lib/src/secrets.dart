import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keychain on iOS, Keystore-backed storage on Android.
abstract interface class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class KeychainStore implements SecretStore {
  static const _storage = FlutterSecureStorage(
      iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device));

  @override
  Future<String?> read(String key) => _storage.read(key: key);
  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

const databaseKeyName = 'khazanti.rep.database_key';
const deviceSeedName = 'khazanti.rep.device_seed';
const pairingTokenName = 'khazanti.rep.pairing_token';
