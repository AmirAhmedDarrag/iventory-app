import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:khazanti_desktop/src/hardware/smbios.dart';
import 'package:khazanti_license_format/khazanti_license_format.dart';

void main() {
  group('SMBIOS parser', () {
    Uint8List structure(int type, List<int> formatted, List<String> strings) {
      final out = <int>[type, formatted.length + 4, 0x00, 0x01, ...formatted];
      if (strings.isEmpty) return Uint8List.fromList([...out, 0, 0]);
      for (final s in strings) {
        out.addAll([...ascii.encode(s), 0]);
      }
      out.add(0);
      return Uint8List.fromList(out);
    }

    test('extracts system uuid/serial, baseboard serial and processor id', () {
      final uuid = [0x44, 0x45, 0x4C, 0x4C, 0x42, 0x00, 0x10, 0x35, 0x80, 0x51, 0xB4, 0xC0, 0x4F, 0x4A, 0x4E, 0x32];
      final table = BytesBuilder()
        ..add(structure(0, [1, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], ['Vendor', '1.0']))
        // type 1: manufacturer(1) product(2) version(3) serial(4) uuid wakeup sku family
        ..add(structure(1, [1, 2, 3, 4, ...uuid, 6, 0, 0], ['Dell Inc.', 'OptiPlex', 'v1', 'SYS-SERIAL-77']))
        ..add(structure(2, [1, 2, 3, 4, 0, 0], ['Dell', 'Board', 'A00', '/7XQ9K42/CNWS200/']))
        ..add(structure(4, [1, 3, 0xB3, 2, 0xEA, 0x06, 0x09, 0x00, 0xFF, 0xFB, 0xEB, 0xBF, 0, 0, 0, 0], ['CPU0', 'Intel']))
        ..add(structure(127, [], []));
      final raw = BytesBuilder()
        ..add([0, 3, 4, 0])
        ..add([0, 0, 0, 0]);
      final tableBytes = table.takeBytes();
      final header = raw.takeBytes();
      ByteData.sublistView(header).setUint32(4, tableBytes.length, Endian.little);

      final ids = SmbiosParser.parseRawSmbiosData(Uint8List.fromList([...header, ...tableBytes]));
      expect(ids[HardwareIdentifierKeys.systemUuid], '4C4C4544-0042-3510-8051-B4C04F4A4E32');
      expect(ids[HardwareIdentifierKeys.systemSerial], 'SYS-SERIAL-77');
      expect(ids[HardwareIdentifierKeys.baseboardSerial], '/7XQ9K42/CNWS200/');
      expect(ids[HardwareIdentifierKeys.processorId], 'BFEBFBFF000906EA');
      expect(DeviceFingerprint.fromIdentifiers(ids).isHardwareBound, isTrue);
    });

    test('survives truncated or garbage tables', () {
      expect(SmbiosParser.parseRawSmbiosData(Uint8List(0)), isEmpty);
      expect(() => SmbiosParser.parseRawSmbiosData(Uint8List.fromList(List.generate(64, (i) => i * 7))), returnsNormally);
    });
  });
}
