import 'package:flutter/material.dart';

import 'tokens.dart';

/// The three products share one mark and differ by its tile.
enum BrandTile {
  desktop(Palette.ink, Palette.paper, Palette.mango),
  representative(Palette.mango, Palette.ink, Palette.paper),
  admin(Palette.paper, Palette.ink, Palette.faience);

  const BrandTile(this.ground, this.letter, this.dot);
  final Color ground, letter, dot;
}

/// The letter خ as an open cabinet; its dot is the thing in its place. Drawn on
/// a 96 unit square, as in brand/mark.svg. It is a letter, so it never mirrors.
void paintMark(Canvas canvas, Size size, {required Color letter, required Color dot}) {
  canvas.save();
  canvas.scale(size.width / 96);
  const r = Radius.circular;
  canvas
    ..drawPath(
        Path()
          ..moveTo(16, 37)
          ..lineTo(80, 37)
          ..lineTo(80, 50)
          ..lineTo(41, 50)
          ..lineTo(41, 58)
          ..arcToPoint(const Offset(54, 71), radius: r(13), clockwise: false)
          ..lineTo(80, 71)
          ..lineTo(80, 84)
          ..lineTo(52, 84)
          ..arcToPoint(const Offset(28, 60), radius: r(24))
          ..lineTo(28, 50)
          ..lineTo(16, 50)
          ..close(),
        Paint()..color = letter)
    ..drawRect(const Rect.fromLTWH(46, 13, 18, 18), Paint()..color = dot);
  canvas.restore();
}

/// The mark on its tile. [corner] is a fraction of the side; 0 fills a square.
void paintTile(Canvas canvas, Size size, BrandTile tile, {double corner = .22}) {
  final side = size.width;
  canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(side * corner)), Paint()..color = tile.ground);
  canvas
    ..save()
    ..translate(side * .1, side * .09);
  paintMark(canvas, Size.square(side * .8), letter: tile.letter, dot: tile.dot);
  canvas.restore();
}

/// خزانتي lettered on the grid of the mark, 46 by 22 units, as in brand/wordmark.svg.
void paintWordmark(Canvas canvas, Size size, {required Color letters, required Color dots}) {
  canvas.save();
  canvas.scale(size.height / 22);
  const r = Radius.circular(2);
  final path = Path()
    // خ and ز
    ..moveTo(36, 6)
    ..lineTo(45, 6)
    ..lineTo(45, 10)
    ..arcToPoint(const Offset(43, 12), radius: r)
    ..lineTo(34, 12)
    ..moveTo(34, 8)
    ..lineTo(34, 15)
    ..arcToPoint(const Offset(32, 17), radius: r)
    ..lineTo(29, 17)
    // ا
    ..moveTo(26, 1)
    ..lineTo(26, 13)
    // ن ت ي
    ..moveTo(22, 7)
    ..lineTo(22, 10)
    ..arcToPoint(const Offset(20, 12), radius: r)
    ..lineTo(8, 12)
    ..moveTo(14, 7)
    ..lineTo(14, 12)
    ..moveTo(8, 8)
    ..lineTo(8, 15)
    ..arcToPoint(const Offset(6, 17), radius: r)
    ..lineTo(3, 17)
    ..arcToPoint(const Offset(1, 15), radius: r)
    ..lineTo(1, 11);
  canvas.drawPath(
      path,
      Paint()
        ..color = letters
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2);
  final dot = Paint()..color = dots;
  for (final (x, y) in const [
    (39.5, 1.0),
    (33.0, 3.2),
    (21.0, 2.6),
    (14.6, 2.6),
    (11.4, 2.6),
    (1.9, 19.6),
    (5.1, 19.6)
  ]) {
    canvas.drawRect(Rect.fromLTWH(x, y, 2.2, 2.2), dot);
  }
  canvas.restore();
}

class _Paint extends CustomPainter {
  const _Paint(this.key, this.draw);
  final Object key;
  final void Function(Canvas, Size) draw;
  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size);
  @override
  bool shouldRepaint(_Paint old) => old.key != key;
}

/// The mark on its tile, as the application icon shows it.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 64, this.tile = BrandTile.desktop});
  final double size;
  final BrandTile tile;

  @override
  Widget build(BuildContext context) => Semantics(
      label: 'خزانتي',
      image: true,
      child: CustomPaint(
          size: Size.square(size), painter: _Paint((tile, size), (c, s) => paintTile(c, s, tile))));
}

/// The letter alone, for an ink panel or a printed page.
class BrandLetter extends StatelessWidget {
  const BrandLetter({super.key, this.size = 32, this.color, this.dot = Palette.mango});
  final double size;
  final Color? color;
  final Color dot;

  @override
  Widget build(BuildContext context) {
    final letter = color ?? context.k.text;
    return ExcludeSemantics(
      child: CustomPaint(
          size: Size.square(size),
          painter: _Paint((letter, dot, size), (c, s) => paintMark(c, s, letter: letter, dot: dot))),
    );
  }
}

/// The lettered name: Arabic in the brand's own lettering, or Latin in Plex.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.height = 28, this.color});
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? context.k.text;
    if (Localizations.localeOf(context).languageCode != 'ar') {
      return Text('khazanti',
          textDirection: TextDirection.ltr,
          style: TextStyle(
              fontFamily: Palette.fontFamily,
              fontSize: height * .86,
              height: 1.1,
              letterSpacing: -height * .02,
              fontWeight: FontWeight.w700,
              color: ink));
    }
    // In one colour the dots would be lost on white, so they follow the ink there.
    final dots = ink.computeLuminance() > .5 ? Palette.mango : ink;
    return Semantics(
        label: 'خزانتي',
        image: true,
        child: CustomPaint(
            size: Size(height * 46 / 22, height),
            painter: _Paint((ink, height), (c, s) => paintWordmark(c, s, letters: ink, dots: dots))));
  }
}
