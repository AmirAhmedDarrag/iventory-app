import 'dart:convert';

import 'package:cryptography/cryptography.dart';

/// Licences and revocations, signed by the product owner.
const licensePrefix = 'KZTL1';

const productId = 'khazanti.desktop';

enum LicenseRejection {
  malformed,
  unknownKey,
  badSignature,
  wrongProduct,
  wrongDevice,
  expired,
  oldSequence,
  unknownLicense,
}

class LicenseException implements Exception {
  const LicenseException(this.reason);
  final LicenseRejection reason;
  @override
  String toString() => 'LicenseException(${reason.name})';
}

const _malformed = LicenseException(LicenseRejection.malformed);

String encodeSegment(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

List<int> _decode(String segment) {
  try {
    return base64Url.decode(base64Url.normalize(segment));
  } on FormatException {
    throw _malformed;
  }
}

/// The bytes a signature must cover, for a payload about to be signed.
String unsignedText(String prefix, Map<String, Object?> payload) =>
    '$prefix.${encodeSegment(utf8.encode(jsonEncode(payload)))}';

({Map<String, Object?> payload, List<int> signature, List<int> signed}) _split(String text, String prefix) {
  // Copying a long code often wraps it.
  final parts = text.replaceAll(RegExp(r'\s'), '').split('.');
  if (parts.length != 3 || parts[0] != prefix) throw _malformed;
  final Object? payload;
  try {
    payload = jsonDecode(utf8.decode(_decode(parts[1])));
  } on FormatException {
    throw _malformed;
  }
  final signature = _decode(parts[2]);
  if (payload is! Map<String, Object?> || signature.length != 64) throw _malformed;
  return (payload: payload, signature: signature, signed: utf8.encode('${parts[0]}.${parts[1]}'));
}

Future<bool> _signedBy(List<int> signed, List<int> signature, List<int> publicKey) => Ed25519().verify(signed,
    signature: Signature(signature, publicKey: SimplePublicKey(publicKey, type: KeyPairType.ed25519)));

/// Reads `KZTL1.<payload>.<signature>` and returns the payload only if one of
/// the trusted keys signed exactly those bytes. Dates, device binding and
/// sequence are checked by the caller (docs/LICENSING.md §5).
Future<Map<String, Object?>> verifyLicenseFile(String text, Map<String, List<int>> trustedKeys) async {
  final file = _split(text, licensePrefix);
  final key = trustedKeys[file.payload['keyId']];
  if (key == null) throw const LicenseException(LicenseRejection.unknownKey);
  if (!await _signedBy(file.signed, file.signature, key)) {
    throw const LicenseException(LicenseRejection.badSignature);
  }
  if (file.payload['productId'] != productId) throw const LicenseException(LicenseRejection.wrongProduct);
  return file.payload;
}

enum LicenseType { trial, monthly, quarterly, annual, custom, lifetime }

class License {
  License._(this.payload,
      {required this.licenseId,
      required this.sequence,
      required this.customerId,
      required this.customerName,
      required this.type,
      required this.issuedAt,
      required this.startsAt,
      required this.expiresAt,
      required this.maxRepDevices,
      required this.features,
      required this.device});

  final Map<String, Object?> payload;
  final String licenseId, customerId, customerName;
  final int sequence, maxRepDevices;
  final LicenseType type;

  /// Milliseconds since the epoch, UTC. [expiresAt] is null for lifetime.
  final int issuedAt, startsAt;
  final int? expiresAt;
  final List<String> features;

  /// The one computer this licence is for: its fingerprint, 64 hex digits.
  final String device;

  static License parse(Map<String, Object?> payload) {
    if (payload
        case {
          'kind': 'license',
          'formatVersion': 2,
          'licenseId': final String licenseId,
          'sequence': final int sequence,
          'customerId': final String customerId,
          'customerName': final String customerName,
          'licenseType': final String typeName,
          'issuedAt': final int issuedAt,
          'startsAt': final int startsAt,
          'maxRepDevices': final int devices,
          'features': final List<Object?> features,
          'device': final String device,
        }) {
      final type = LicenseType.values.asNameMap()[typeName];
      final expiresAt = payload['expiresAt'];
      // Only a lifetime licence may be without an end.
      if (type == null || expiresAt is! int? || (type == LicenseType.lifetime) != (expiresAt == null)) {
        throw _malformed;
      }
      return License._(payload,
          licenseId: licenseId,
          sequence: sequence,
          customerId: customerId,
          customerName: customerName,
          type: type,
          issuedAt: issuedAt,
          startsAt: startsAt,
          expiresAt: expiresAt,
          maxRepDevices: devices,
          features: features.whereType<String>().toList(),
          device: device);
    }
    throw _malformed;
  }
}

/// The product owner's answer to one [ResetCode]: lets the owner account of that
/// computer choose a new password, once. It carries no password itself.
typedef PasswordReset = ({String device, String request});

PasswordReset parsePasswordReset(Map<String, Object?> payload) {
  if (payload case {'kind': 'password_reset', 'device': final String device, 'request': final String request}) {
    return (device: device, request: request);
  }
  throw _malformed;
}

typedef Revocation = ({String licenseId, int sequence, int revokedAt, String reason});

Revocation parseRevocation(Map<String, Object?> payload) {
  if (payload
      case {
        'kind': 'revocation',
        'licenseId': final String licenseId,
        'sequence': final int sequence,
        'revokedAt': final int revokedAt,
        'reason': final String reason
      }) {
    return (licenseId: licenseId, sequence: sequence, revokedAt: revokedAt, reason: reason);
  }
  throw _malformed;
}
