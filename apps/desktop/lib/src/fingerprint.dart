import 'dart:convert';
import 'dart:io';

import 'package:khazanti_license_format/khazanti_license_format.dart';

import 'hardware/windows_hardware.dart';

/// Names this computer by the serial numbers of its main board, so a licence
/// survives reinstalling the system. Only their digest leaves this function.
Future<DeviceFingerprint> computerFingerprint() async => DeviceFingerprint.fromIdentifiers(Platform.isWindows
    ? readWindowsDeviceIdentifiers()
    : Platform.isMacOS
        ? await _macIdentifiers()
        : const {});

Future<Map<String, String?>> _macIdentifiers() async {
  final result = await Process.run('/usr/sbin/ioreg', const ['-rd1', '-c', 'IOPlatformExpertDevice']);
  String? find(String name) => RegExp('"$name" = "([^"]+)"').firstMatch('${result.stdout}')?.group(1);
  return {
    HardwareIdentifierKeys.systemUuid: find('IOPlatformUUID'),
    HardwareIdentifierKeys.systemSerial: find('IOPlatformSerialNumber'),
  };
}

/// The owner's public keys, `<keyId>:<key>[,...]`, as the License Administration
/// app shows them. Add a new key when changing keys; keep the old ones, or
/// licences already given out stop working. Public, so safe to commit.
const ownerLicenseKeys = 'klG_Lofwn:lG_LofwnwPuFWpYNK4543mswD888PGSrGy1LlTqlRoE';

/// [ownerLicenseKeys], or other keys for a trial build:
/// `--dart-define=LICENSE_KEYS=<keyId>:<key>`.
Map<String, List<int>> builtInLicenseKeys() {
  const value = String.fromEnvironment('LICENSE_KEYS', defaultValue: ownerLicenseKeys);
  return {
    for (final entry in value.split(','))
      if (entry.split(':') case [final id, final key])
        id.trim(): base64Url.decode(base64Url.normalize(key.trim()))
  };
}
