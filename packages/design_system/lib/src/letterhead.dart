import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

/// What stands at the top of everything printed: whose it is.
class Letterhead {
  const Letterhead({required this.business, this.line = '', this.place = '', this.logo});
  final String business;

  /// Small print under the name: address, phone, tax number.
  final String line;

  /// The warehouse the goods came from, when it is to be named.
  final String place;

  /// A PNG from [fitLogo].
  final Uint8List? logo;
}

/// A picture chosen as a logo, as a PNG no larger than paper needs. Throws a
/// [FormatException] when the file is not a picture.
Future<Uint8List> fitLogo(Uint8List file) async {
  const widest = 480, tallest = 240;
  final ui.Image image;
  try {
    final buffer = await ui.ImmutableBuffer.fromUint8List(file);
    final codec = await ui.instantiateImageCodecWithSize(buffer, getTargetSize: (width, height) {
      final scale = min(1.0, min(widest / width, tallest / height));
      return ui.TargetImageSize(width: max(1, (width * scale).round()), height: max(1, (height * scale).round()));
    });
    image = (await codec.getNextFrame()).image;
    codec.dispose();
  } on Exception {
    throw const FormatException('logo');
  }
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}
