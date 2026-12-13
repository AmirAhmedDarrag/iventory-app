import 'dart:convert';

import 'package:cryptography/cryptography.dart';

const licensePrefix = 'KZTL1';
const productId = 'khazanti.desktop';

enum LicenseRejection { malformed, unknownKey, badSignature, wrongProduct }

class LicenseException implements Exception {
  const LicenseException(this.reason);
  final LicenseRejection reason;
  @override
  String toString() => 'LicenseException(${reason.name})';
}

/// Reads `KZTL1.<payload>.<signature>` and returns the payload only if one of
/// the trusted keys signed exactly those bytes. Dates, device binding and
/// sequence are checked by the caller (docs/LICENSING.md §5).
Future<Map<String, Object?>> verifyLicenseFile(String text, Map<String, List<int>> trustedKeys) async {
  final parts = text.trim().split('.');
  if (parts.length != 3 || parts[0] != licensePrefix) {
    throw const LicenseException(LicenseRejection.malformed);
  }
  final List<int> signature;
  final Object? payload;
  try {
    signature = base64Url.decode(base64Url.normalize(parts[2]));
    payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
  } on FormatException {
    throw const LicenseException(LicenseRejection.malformed);
  }
  if (payload is! Map<String, Object?> || signature.length != 64) {
    throw const LicenseException(LicenseRejection.malformed);
  }
  final key = trustedKeys[payload['keyId']];
  if (key == null) throw const LicenseException(LicenseRejection.unknownKey);
  final valid = await Ed25519().verify(utf8.encode('${parts[0]}.${parts[1]}'),
      signature: Signature(signature, publicKey: SimplePublicKey(key, type: KeyPairType.ed25519)));
  if (!valid) throw const LicenseException(LicenseRejection.badSignature);
  if (payload['productId'] != productId) throw const LicenseException(LicenseRejection.wrongProduct);
  return payload;
}
