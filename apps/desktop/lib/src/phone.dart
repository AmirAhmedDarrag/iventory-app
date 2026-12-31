import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Whether this is the Android build. What needs a computer (its serial numbers,
/// its folders, being the server the phones reach) is not offered there.
bool onPhone = Platform.isAndroid;

const _files = MethodChannel('khazanti/files');

String _type(String name) => switch (p.extension(name).toLowerCase()) {
      '.pdf' => 'application/pdf',
      '.xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      _ => 'application/octet-stream',
    };

/// Offers the file to the other applications on the phone, or with [open] shows
/// it in its reader, which is where it is printed from. False when none takes it.
Future<bool> handOver(String name, List<int> bytes, {bool open = false, String? text}) async {
  final folder = Directory(p.join((await getTemporaryDirectory()).path, 'shared'));
  // One at a time: papers are not left lying about.
  if (folder.existsSync()) folder.deleteSync(recursive: true);
  folder.createSync(recursive: true);
  final file = await File(p.join(folder.path, name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '-')))
      .writeAsBytes(bytes, flush: true);
  return await _files.invokeMethod<bool>(
          open ? 'open' : 'share', {'path': file.path, 'type': _type(name), if (text != null) 'text': text}) ??
      false;
}

/// Shows an address in the application it belongs to, or in the browser.
Future<bool> openLink(String url) async => await _files.invokeMethod<bool>('link', {'url': url}) ?? false;

const _camera = MethodChannel('khazanti/camera');

/// Reads one QR code with the camera, [hint] written over it. Null when they
/// went back without one.
Future<String?> scanCode(String hint) => _camera.invokeMethod<String>('scan', {'hint': hint});

/// What the phone calls itself, for the list of phones on the computer.
Future<String> phoneModel() async => (await _camera.invokeMethod<String>('model')) ?? 'Android';

@visibleForTesting
void pretendPhone({required bool phone}) => onPhone = phone;
