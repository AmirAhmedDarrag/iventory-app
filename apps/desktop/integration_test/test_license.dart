import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:khazanti_license_format/khazanti_license_format.dart';

/// Stands in for the product owner with a throwaway key. Release builds do not
/// trust it.
class TestOwner {
  TestOwner._(this._pair, this.keys);
  final SimpleKeyPair _pair;
  final Map<String, List<int>> keys;

  static Future<TestOwner> create() async {
    final pair = await Ed25519().newKeyPair();
    return TestOwner._(pair, {'test': (await pair.extractPublicKey()).bytes});
  }

  Future<String> license(String deviceCode, {int sequence = 1}) {
    final now = DateTime.now().toUtc();
    return _sign({
      'kind': 'license',
      'formatVersion': 2,
      'keyId': 'test',
      'productId': productId,
      'licenseId': 'test-license',
      'sequence': sequence,
      'customerId': 'test-customer',
      'customerName': 'شركة النور للتوزيع',
      'licenseType': 'annual',
      'issuedAt': now.millisecondsSinceEpoch,
      'startsAt': now.millisecondsSinceEpoch,
      'expiresAt': now.add(const Duration(days: 365)).millisecondsSinceEpoch,
      'maxRepDevices': 3,
      'features': const <String>[],
      'device': DeviceCode.toFingerprintHex(deviceCode),
    });
  }

  Future<String> reset(String code) {
    final (:device, :request) = ResetCode.decode(code);
    return _sign({
      'kind': 'password_reset',
      'keyId': 'test',
      'productId': productId,
      'device': device,
      'request': request,
      'issuedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<String> revocation({required int sequence}) => _sign({
        'kind': 'revocation',
        'keyId': 'test',
        'productId': productId,
        'licenseId': 'test-license',
        'sequence': sequence,
        'revokedAt': DateTime.now().millisecondsSinceEpoch,
        'reason': 'test',
      });

  Future<String> _sign(Map<String, Object?> payload) async {
    final unsigned = unsignedText(licensePrefix, payload);
    final signature = await Ed25519().sign(utf8.encode(unsigned), keyPair: _pair);
    return '$unsigned.${encodeSegment(signature.bytes)}';
  }
}
