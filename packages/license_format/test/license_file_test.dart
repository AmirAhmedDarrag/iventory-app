import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:khazanti_license_format/khazanti_license_format.dart';
import 'package:test/test.dart';

String encode(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

void main() {
  late SimpleKeyPair pair;
  late Map<String, List<int>> trusted;

  setUp(() async {
    pair = await Ed25519().newKeyPair(); // test key, never shipped
    trusted = {'test': (await pair.extractPublicKey()).bytes};
  });

  Future<String> sign(Map<String, Object?> payload) async {
    final signed = '$licensePrefix.${encode(utf8.encode(jsonEncode(payload)))}';
    final signature = await Ed25519().sign(utf8.encode(signed), keyPair: pair);
    return '$signed.${encode(signature.bytes)}';
  }

  final payload = {'keyId': 'test', 'productId': productId, 'expiresAt': 100};
  Matcher rejected(LicenseRejection r) =>
      throwsA(isA<LicenseException>().having((e) => e.reason, 'reason', r));

  test('accepts a correctly signed file', () async {
    expect(await verifyLicenseFile(await sign(payload), trusted), payload);
  });

  test('rejects an edited expiry date', () async {
    final parts = (await sign(payload)).split('.');
    parts[1] = encode(utf8.encode(jsonEncode({...payload, 'expiresAt': 999})));
    await expectLater(verifyLicenseFile(parts.join('.'), trusted), rejected(LicenseRejection.badSignature));
  });

  test('rejects unknown keys, other products and rubbish', () async {
    await expectLater(verifyLicenseFile(await sign({...payload, 'keyId': 'other'}), trusted),
        rejected(LicenseRejection.unknownKey));
    await expectLater(verifyLicenseFile(await sign({...payload, 'productId': 'x'}), trusted),
        rejected(LicenseRejection.wrongProduct));
    await expectLater(verifyLicenseFile('KZTL1.!!.??', trusted), rejected(LicenseRejection.malformed));
  });
}
