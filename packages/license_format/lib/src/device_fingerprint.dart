import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Names of the identifiers the customer application collects.
///
/// Raw values never leave the machine: only the SHA-256 digest computed by
/// [DeviceFingerprint.fromIdentifiers] is shown to the customer or put into a
/// license.
abstract final class HardwareIdentifierKeys {
  /// SMBIOS type 1 system UUID (set by the motherboard vendor).
  static const systemUuid = 'system_uuid';

  /// SMBIOS type 1 system serial number (what WMI reports as the BIOS serial).
  static const systemSerial = 'system_serial';

  /// SMBIOS type 2 baseboard (motherboard) serial number.
  static const baseboardSerial = 'baseboard_serial';

  /// SMBIOS type 4 processor ID (CPUID signature and feature flags).
  static const processorId = 'processor_id';

  /// Windows `HKLM\SOFTWARE\Microsoft\Cryptography\MachineGuid`.
  /// Regenerated when Windows is reinstalled, so it is only used as a
  /// fallback on machines whose firmware reports no usable identifiers.
  static const machineGuid = 'machine_guid';

  static const strongHardware = [systemUuid, systemSerial, baseboardSerial];
  static const hardware = [...strongHardware, processorId];
}

class DeviceFingerprintException implements Exception {
  DeviceFingerprintException(this.message);

  final String message;

  @override
  String toString() => 'DeviceFingerprintException: $message';
}

/// A stable identifier of one computer that reveals none of its serial numbers.
class DeviceFingerprint {
  DeviceFingerprint._(this.bytes, this.components);

  /// Domain-separation prefix hashed in front of the identifiers so the
  /// digest is specific to this product and this fingerprint version.
  static const hashDomain = 'khazanti-device-fingerprint/v1';

  /// SHA-256 digest (32 bytes).
  final Uint8List bytes;

  /// Which identifier names went into the digest (names only, never values).
  final List<String> components;

  /// True when at least one firmware identifier was used, so reinstalling
  /// Windows keeps the same fingerprint.
  bool get isHardwareBound => components.any(HardwareIdentifierKeys.hardware.contains);

  /// Lowercase hex form stored in licenses (`device_fingerprint`).
  String get hex => _hex(bytes);

  /// Human-friendly code the customer copies and sends to the owner.
  String get deviceCode => DeviceCode.encode(bytes);

  /// Builds the fingerprint from raw identifiers.
  ///
  /// Selection policy (fingerprint version 1):
  /// 1. Normalize every value and drop placeholders such as
  ///    "To be filled by O.E.M." or all-zero UUIDs.
  /// 2. If at least one strong firmware identifier (system UUID, system
  ///    serial, baseboard serial) and at least two firmware identifiers in
  ///    total are usable, use only firmware identifiers. These survive a
  ///    Windows reinstall.
  /// 3. Otherwise also include the Windows MachineGuid so the fingerprint is
  ///    still unique; such a device needs a new license after a reinstall.
  factory DeviceFingerprint.fromIdentifiers(Map<String, String?> identifiers) {
    final usable = <String, String>{};
    identifiers.forEach((key, value) {
      final normalized = normalizeIdentifier(value);
      if (normalized != null) usable[key] = normalized;
    });

    final hardware = {
      for (final key in HardwareIdentifierKeys.hardware)
        if (usable.containsKey(key)) key: usable[key]!,
    };
    final strongCount = HardwareIdentifierKeys.strongHardware.where(hardware.containsKey).length;

    final selected = Map<String, String>.of(hardware);
    if (strongCount < 1 || hardware.length < 2) {
      final guid = usable[HardwareIdentifierKeys.machineGuid];
      if (guid != null) selected[HardwareIdentifierKeys.machineGuid] = guid;
    }
    if (selected.isEmpty) {
      throw DeviceFingerprintException('No usable device identifiers were found on this computer.');
    }

    final keys = selected.keys.toList()..sort();
    final input = StringBuffer('$hashDomain\n');
    for (final key in keys) {
      input.write('$key=${selected[key]}\n');
    }
    final digest = sha256.convert(utf8.encode(input.toString())).bytes;
    return DeviceFingerprint._(Uint8List.fromList(digest), List.unmodifiable(keys));
  }

  /// Trims, upper-cases and collapses whitespace. Returns null for empty or
  /// placeholder values that many vendors ship instead of a real identifier.
  static String? normalizeIdentifier(String? value) {
    if (value == null) return null;
    final cleaned = value
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ')
        .toUpperCase();
    if (cleaned.length < 3) return null;
    if (_placeholders.contains(cleaned)) return null;
    // "00000000-0000-...", "FFFFFFFF", "XXXXXXXX", "********" ...
    final significant = cleaned.replaceAll(RegExp(r'[\s\-_.:]'), '');
    if (significant.isEmpty || significant.split('').toSet().length == 1) return null;
    if (const {'0123456789', '123456789', '1234567890', '12345678'}.contains(significant)) return null;
    return cleaned;
  }

  static const _placeholders = {
    'TO BE FILLED BY O.E.M.',
    'TO BE FILLED BY OEM',
    'DEFAULT STRING',
    'DEFAULT',
    'NONE',
    'N/A',
    'NOT APPLICABLE',
    'NOT SPECIFIED',
    'NOT AVAILABLE',
    'NOT SETTABLE',
    'UNKNOWN',
    'INVALID',
    'OEM',
    'O.E.M.',
    'SERIAL',
    'SERIAL NUMBER',
    'SYSTEM SERIAL NUMBER',
    'SYSTEM SERIAL',
    'BASE BOARD SERIAL NUMBER',
    'BASEBOARD SERIAL NUMBER',
    'CHASSIS SERIAL NUMBER',
    'SYSTEM PRODUCT NAME',
    'EMPTY',
    'NULL',
  };
}

/// Encoding of a fingerprint for humans: Crockford Base32 of
/// `fingerprint (32 bytes) || first 2 bytes of SHA-256(fingerprint)`,
/// split into groups of five characters. The checksum catches typos.
abstract final class DeviceCode {
  static const _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  static const _checksumLength = 2;

  static String encode(List<int> fingerprint) {
    if (fingerprint.length != 32) {
      throw ArgumentError('Fingerprint must be 32 bytes');
    }
    final checksum = sha256.convert(fingerprint).bytes.sublist(0, _checksumLength);
    return _groups([...fingerprint, ...checksum]);
  }

  static String _groups(List<int> data) {
    final raw = _base32Encode(data);
    final groups = <String>[];
    for (var i = 0; i < raw.length; i += 5) {
      groups.add(raw.substring(i, i + 5 > raw.length ? raw.length : i + 5));
    }
    return groups.join('-');
  }

  /// Accepts a device code (any case, with or without dashes/spaces) or a
  /// 64-character hex fingerprint. Returns the 32 fingerprint bytes.
  static Uint8List decode(String input) {
    final compact = input.replaceAll(RegExp(r'[\s\-]'), '').toUpperCase();
    if (RegExp(r'^[0-9A-F]{64}$').hasMatch(compact)) {
      return Uint8List.fromList([
        for (var i = 0; i < 64; i += 2) int.parse(compact.substring(i, i + 2), radix: 16),
      ]);
    }
    final normalized = compact.replaceAll('O', '0').replaceAll(RegExp('[IL]'), '1');
    final bytes = _base32Decode(normalized);
    if (bytes == null || bytes.length != 32 + _checksumLength) {
      throw const FormatException('Device code has the wrong length or characters.');
    }
    final fingerprint = bytes.sublist(0, 32);
    final expected = sha256.convert(fingerprint).bytes.sublist(0, _checksumLength);
    for (var i = 0; i < _checksumLength; i++) {
      if (bytes[32 + i] != expected[i]) {
        throw const FormatException('Device code checksum does not match (typo?).');
      }
    }
    return Uint8List.fromList(fingerprint);
  }

  /// Convenience: decode to the hex form used inside licenses.
  static String toFingerprintHex(String input) => _hex(decode(input));

  static String _base32Encode(List<int> data) {
    final out = StringBuffer();
    var buffer = 0;
    var bits = 0;
    for (final byte in data) {
      buffer = (buffer << 8) | byte;
      bits += 8;
      while (bits >= 5) {
        out.write(_alphabet[(buffer >> (bits - 5)) & 31]);
        bits -= 5;
      }
      buffer &= (1 << bits) - 1;
    }
    if (bits > 0) out.write(_alphabet[(buffer << (5 - bits)) & 31]);
    return out.toString();
  }

  static List<int>? _base32Decode(String text) {
    final out = <int>[];
    var buffer = 0;
    var bits = 0;
    for (final char in text.split('')) {
      final value = _alphabet.indexOf(char);
      if (value < 0) return null;
      buffer = (buffer << 5) | value;
      bits += 5;
      if (bits >= 8) {
        out.add((buffer >> (bits - 8)) & 0xFF);
        bits -= 8;
      }
      buffer &= (1 << bits) - 1;
    }
    // Leftover padding bits must be zero, otherwise two codes could map to
    // the same bytes.
    if (buffer != 0) return null;
    return out;
  }
}

/// What a computer shows when its owner cannot sign in: which computer it is
/// and a number used once, in the same alphabet as [DeviceCode]. Longer than a
/// device code, so neither is taken for the other.
abstract final class ResetCode {
  static const nonceLength = 8;

  static List<int> _checksum(List<int> data) =>
      sha256.convert([...utf8.encode('khazanti-reset-v1'), ...data]).bytes.sublist(0, 2);

  static String encode(String device, List<int> nonce) {
    final fingerprint = DeviceCode.decode(device);
    if (nonce.length != nonceLength) throw ArgumentError('The number must be $nonceLength bytes');
    final data = [...fingerprint, ...nonce];
    return DeviceCode._groups([...data, ..._checksum(data)]);
  }

  /// The computer's fingerprint and the number, both in hex. Throws
  /// [FormatException] for anything else, a mistyped code included.
  static ({String device, String request}) decode(String input) {
    final compact = input.replaceAll(RegExp(r'[\s\-]'), '').toUpperCase();
    final bytes =
        DeviceCode._base32Decode(compact.replaceAll('O', '0').replaceAll(RegExp('[IL]'), '1'));
    if (bytes == null || bytes.length != 32 + nonceLength + 2) {
      throw const FormatException('Not a reset code.');
    }
    final data = bytes.sublist(0, 32 + nonceLength);
    final expected = _checksum(data);
    if (bytes[data.length] != expected[0] || bytes[data.length + 1] != expected[1]) {
      throw const FormatException('Reset code checksum does not match (typo?).');
    }
    return (device: _hex(data.sublist(0, 32)), request: _hex(data.sublist(32)));
  }
}

String _hex(List<int> bytes) => bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
