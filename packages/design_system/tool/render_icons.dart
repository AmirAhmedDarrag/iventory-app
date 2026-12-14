// Draws the platform icons from the same painter the apps use.
// Run from packages/design_system:  flutter test tool/render_icons.dart
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';

/// [fill] paints an opaque square (iOS forbids transparency); [inset] is the
/// empty margin macOS icons keep around the tile.
Future<Uint8List> render(int size, {required BrandTile tile, bool fill = false, double inset = 0}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (fill) canvas.drawColor(tile.ground, BlendMode.src);
  final margin = size * inset;
  canvas.translate(margin, margin);
  paintTile(canvas, Size.square(size - 2 * margin), tile);
  final image = await recorder.endRecording().toImage(size, size);
  return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
}

/// A .ico file whose entries are PNG images.
Uint8List ico(Map<int, Uint8List> images) {
  final header = ByteData(6 + 16 * images.length)
    ..setUint16(2, 1, Endian.little)
    ..setUint16(4, images.length, Endian.little);
  var offset = header.lengthInBytes;
  var entry = 6;
  for (final MapEntry(key: size, value: png) in images.entries) {
    header
      ..setUint8(entry, size % 256)
      ..setUint8(entry + 1, size % 256)
      ..setUint16(entry + 4, 1, Endian.little)
      ..setUint16(entry + 6, 32, Endian.little)
      ..setUint32(entry + 8, png.length, Endian.little)
      ..setUint32(entry + 12, offset, Endian.little);
    offset += png.length;
    entry += 16;
  }
  return Uint8List.fromList([...header.buffer.asUint8List(), for (final png in images.values) ...png]);
}

int pngWidth(File file) => ByteData.sublistView(file.readAsBytesSync()).getUint32(16);

void main() {
  test('render icons', () async {
    const apps = {
      'desktop': BrandTile.desktop,
      'representative': BrandTile.representative,
      'license_admin': BrandTile.admin,
    };
    var written = 0;
    for (final MapEntry(key: app, value: tile) in apps.entries) {
      final root = Directory('../../apps/$app');
      if (app != 'desktop') {
        // The tile of the launch screen, 96 points a side.
        const densities = {'mdpi': 1.0, 'hdpi': 1.5, 'xhdpi': 2.0, 'xxhdpi': 3.0, 'xxxhdpi': 4.0};
        for (final MapEntry(key: density, value: ratio) in densities.entries) {
          File('${root.path}/android/app/src/main/res/drawable-$density/launch_mark.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(await render((96 * ratio).round(), tile: tile));
        }
        for (final (suffix, ratio) in [('', 1), ('@2x', 2), ('@3x', 3)]) {
          File('${root.path}/ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage$suffix.png')
              .writeAsBytesSync(await render(96 * ratio, tile: tile));
        }
      }
      for (final file in root.listSync(recursive: true).whereType<File>()) {
        final path = file.path;
        if (path.contains('/build/') || path.contains('/ephemeral/')) continue;
        final isIos = path.contains('/ios/Runner/Assets.xcassets/AppIcon');
        final isMac = path.contains('/macos/Runner/Assets.xcassets/AppIcon');
        final isAndroid = path.contains('/res/mipmap-') && path.endsWith('ic_launcher.png');
        if (path.endsWith('.png') && (isIos || isMac || isAndroid)) {
          file.writeAsBytesSync(await render(pngWidth(file),
              tile: tile, fill: isIos, inset: isMac ? .09 : 0));
          written++;
        } else if (path.endsWith('app_icon.ico')) {
          file.writeAsBytesSync(ico({
            for (final size in [16, 32, 48, 256]) size: await render(size, tile: tile)
          }));
          written++;
        }
      }
    }
    expect(written, greaterThan(20));
    // ignore: avoid_print
    print('wrote $written icons');
  });
}
