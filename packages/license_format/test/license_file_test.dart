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

  test('the device code is frozen: changing it would strand every customer', () {
    final computer = DeviceFingerprint.fromIdentifiers(
        {'system_uuid': 'A1B2C3D4-0000-1111-2222-333344445555', 'baseboard_serial': 'MB-SERIAL-42'});
    expect(computer.deviceCode, 'S7MYB-Y9CQE-KM18B-WGR8Z-3ZZSE-RVGG7-YJ8PS-H6CE5-8KW9G-JMSFS-91ZC0');
    expect(DeviceCode.toFingerprintHex(computer.deviceCode), computer.hex);
  });

  test('a reinstalled system keeps its code, unless the board names itself badly', () {
    String hex(Map<String, String?> parts) => DeviceFingerprint.fromIdentifiers(parts).hex;
    const board = {'system_uuid': 'UUID-1', 'system_serial': 'SERIAL-1'};
    expect(hex({...board, 'machine_guid': 'first'}), hex({...board, 'machine_guid': 'second'}));
    const blank = {'system_uuid': '00000000-0000-0000-0000-000000000000', 'system_serial': 'Default string'};
    expect(hex({...blank, 'machine_guid': 'first'}), isNot(hex({...blank, 'machine_guid': 'second'})));
    expect(() => hex(blank), throwsA(isA<DeviceFingerprintException>()));
  });
}
