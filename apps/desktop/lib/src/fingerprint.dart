import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:khazanti_license_format/khazanti_license_format.dart';

/// Parts of this computer, hashed so the request carries no serial numbers.
/// A part that cannot be read is left out; MAC addresses are not used.
Future<Fingerprint> computerFingerprint() async {
  final parts = Platform.isMacOS ? await _macParts() : Platform.isWindows ? await _windowsParts() : <String, String?>{};
  return {
    for (final MapEntry(key: name, value: value) in parts.entries)
      if (value != null && value.trim().isNotEmpty)
        name: sha256.convert(utf8.encode('$productId|$name|${value.trim().toUpperCase()}')).toString()
  };
}

Future<String?> _find(String program, List<String> arguments, RegExp pattern) async {
  try {
    final result = await Process.run(program, arguments);
    return result.exitCode == 0 ? pattern.firstMatch('${result.stdout}')?.group(1) : null;
  } on ProcessException {
    return null;
  }
}

Future<Map<String, String?>> _macParts() async {
  const ioreg = '/usr/sbin/ioreg';
  const arguments = ['-rd1', '-c', 'IOPlatformExpertDevice'];
  return {
    'hardwareUuid': await _find(ioreg, arguments, RegExp(r'"IOPlatformUUID" = "([^"]+)"')),
    'serialNumber': await _find(ioreg, arguments, RegExp(r'"IOPlatformSerialNumber" = "([^"]+)"')),
    'bootVolume': await _find('/usr/sbin/diskutil', ['info', '/'], RegExp(r'Volume UUID:\s+(\S+)')),
  };
}

Future<Map<String, String?>> _windowsParts() async => {
      'machineGuid': await _find('reg', [r'query', r'HKLM\SOFTWARE\Microsoft\Cryptography', '/v', 'MachineGuid'],
          RegExp(r'MachineGuid\s+REG_SZ\s+(\S+)')),
      'smbiosUuid': await _find(
          'powershell',
          ['-NoProfile', '-Command', '(Get-CimInstance Win32_ComputerSystemProduct).UUID'],
          RegExp(r'([0-9A-Fa-f-]{36})')),
      'volumeSerial': await _find('cmd', ['/c', 'vol', 'C:'], RegExp(r'([0-9A-F]{4}-[0-9A-F]{4})')),
    };

/// The owner's public keys, given when the application is built:
/// `--dart-define=LICENSE_KEYS=<keyId>:<key>[,...]`. No key is kept in the code.
Map<String, List<int>> builtInLicenseKeys() {
  const value = String.fromEnvironment('LICENSE_KEYS');
  return {
    for (final entry in value.split(','))
      if (entry.split(':') case [final id, final key])
        id.trim(): base64Url.decode(base64Url.normalize(key.trim()))
  };
}
