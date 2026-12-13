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

  Future<String> license(String request) async {
    final asked = await verifyActivationRequest(request);
    final now = DateTime.now().toUtc();
    final unsigned = unsignedText(licensePrefix, {
      'kind': 'license',
      'formatVersion': 1,
      'keyId': 'test',
      'productId': productId,
      'licenseId': 'test-license',
      'sequence': 1,
      'customerId': 'test-customer',
      'customerName': asked.businessName,
      'licenseType': 'annual',
      'issuedAt': now.millisecondsSinceEpoch,
      'startsAt': now.millisecondsSinceEpoch,
      'expiresAt': now.add(const Duration(days: 365)).millisecondsSinceEpoch,
      'maxRepDevices': 3,
      'features': const <String>[],
      'installId': asked.installId,
      'fingerprint': asked.fingerprint,
    });
    final signature = await Ed25519().sign(utf8.encode(unsigned), keyPair: _pair);
    return '$unsigned.${encodeSegment(signature.bytes)}';
  }
}
