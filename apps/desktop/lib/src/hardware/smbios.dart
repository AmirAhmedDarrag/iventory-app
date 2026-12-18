import 'dart:typed_data';

import 'package:khazanti_license_format/khazanti_license_format.dart';

/// Reads the firmware identifiers used for the device fingerprint out of the
/// raw SMBIOS table returned by Windows `GetSystemFirmwareTable('RSMB')`.
///
/// Pure Dart so it can be unit-tested on any platform.
abstract final class SmbiosParser {
  static const _headerSize = 8; // RawSMBIOSData header before the table.

  /// [raw] is the full `RawSMBIOSData` buffer (8-byte header + table).
  static Map<String, String?> parseRawSmbiosData(Uint8List raw) {
    if (raw.length < _headerSize) return const {};
    final view = ByteData.sublistView(raw);
    final declared = view.getUint32(4, Endian.little);
    final end = (_headerSize + declared).clamp(_headerSize, raw.length);
    return parseTable(Uint8List.sublistView(raw, _headerSize, end));
  }

  /// Walks SMBIOS structures in [table] (without the RawSMBIOSData header).
  static Map<String, String?> parseTable(Uint8List table) {
    final result = <String, String?>{};
    var offset = 0;
    while (offset + 4 <= table.length) {
      final type = table[offset];
      final length = table[offset + 1];
      if (length < 4 || offset + length > table.length) break;

      final strings = _readStrings(table, offset + length);
      String? stringAt(int fieldOffset) {
        if (fieldOffset >= length) return null;
        final index = table[offset + fieldOffset];
        if (index == 0 || index > strings.values.length) return null;
        return strings.values[index - 1];
      }

      switch (type) {
        case 1: // System Information
          result.putIfAbsent(HardwareIdentifierKeys.systemSerial, () => stringAt(0x07));
          if (length >= 0x19) {
            result.putIfAbsent(
              HardwareIdentifierKeys.systemUuid,
              () => formatUuid(Uint8List.sublistView(table, offset + 0x08, offset + 0x18)),
            );
          }
        case 2: // Baseboard Information
          result.putIfAbsent(HardwareIdentifierKeys.baseboardSerial, () => stringAt(0x07));
        case 4: // Processor Information (first socket only)
          if (length >= 0x10 && !result.containsKey(HardwareIdentifierKeys.processorId)) {
            result[HardwareIdentifierKeys.processorId] =
                formatProcessorId(Uint8List.sublistView(table, offset + 0x08, offset + 0x10));
          }
        case 127: // End-of-table
          return result;
      }
      offset = strings.nextOffset;
    }
    return result;
  }

  /// Same text Windows/WMI shows for `Win32_ComputerSystemProduct.UUID`:
  /// the first three fields are little-endian (SMBIOS 2.6+).
  static String formatUuid(Uint8List b) {
    String hex(Iterable<int> bytes) => bytes.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return [
      hex([b[3], b[2], b[1], b[0]]),
      hex([b[5], b[4]]),
      hex([b[7], b[6]]),
      hex(b.sublist(8, 10)),
      hex(b.sublist(10, 16)),
    ].join('-').toUpperCase();
  }

  /// Same text as WMI `Win32_Processor.ProcessorId` (EDX then EAX).
  static String formatProcessorId(Uint8List b) {
    final view = ByteData.sublistView(b);
    String dword(int at) => view.getUint32(at, Endian.little).toRadixString(16).padLeft(8, '0');
    return (dword(4) + dword(0)).toUpperCase();
  }

  static ({List<String> values, int nextOffset}) _readStrings(Uint8List table, int start) {
    final values = <String>[];
    var cursor = start;
    // A structure without strings ends with two zero bytes.
    if (cursor + 1 < table.length && table[cursor] == 0 && table[cursor + 1] == 0) {
      return (values: values, nextOffset: cursor + 2);
    }
    while (cursor < table.length) {
      final stringStart = cursor;
      while (cursor < table.length && table[cursor] != 0) {
        cursor++;
      }
      values.add(String.fromCharCodes(table.sublist(stringStart, cursor)));
      cursor++; // terminating zero
      if (cursor >= table.length || table[cursor] == 0) {
        cursor++; // final zero of the string set
        break;
      }
    }
    return (values: values, nextOffset: cursor);
  }
}
