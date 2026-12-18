import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'letterhead.dart';
import 'theme.dart';
import 'tokens.dart';

/// A receipt or voucher as it will be printed: white whatever the screen theme,
/// and captured through [boundary].
class Paper extends StatelessWidget {
  const Paper({super.key, required this.boundary, required this.children});
  final GlobalKey boundary;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        key: boundary,
        child: Theme(
          data: khazantiTheme(Brightness.light, colors: KColors.print),
          child: Builder(
            builder: (context) => Material(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children),
              ),
            ),
          ),
        ),
      );
}

/// The top of a receipt: whose it is, then what it is.
class PaperHeading extends StatelessWidget {
  const PaperHeading({super.key, required this.head, required this.title});
  final Letterhead head;
  final String title;

  @override
  Widget build(BuildContext context) => Column(children: [
        if (head.logo case final logo?)
          Padding(
              padding: const EdgeInsets.only(bottom: Space.s),
              child: Image.memory(logo,
                  height: 56, fit: BoxFit.contain, gaplessPlayback: true, filterQuality: FilterQuality.medium)),
        Text(head.business,
            textAlign: TextAlign.center, style: context.type.titleLarge!.copyWith(fontWeight: FontWeight.w700)),
        for (final small in [head.line, head.place])
          if (small.isNotEmpty) Text(small, textAlign: TextAlign.center, style: context.type.bodySmall),
        Text(title, textAlign: TextAlign.center, style: context.type.bodyMedium),
        const SizedBox(height: Space.s),
        const Divider(color: Colors.black, thickness: 1.5),
      ]);
}

/// Across a document that no longer counts.
class PaperStamp extends StatelessWidget {
  const PaperStamp(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Space.s),
        child: DecoratedBox(
          decoration: BoxDecoration(border: Border.all(width: 2)),
          child: Padding(
            padding: const EdgeInsets.all(Space.xs),
            child: Text(text,
                textAlign: TextAlign.center, style: context.type.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
          ),
        ),
      );
}

/// The paper goes into the PDF as a picture, so Arabic looks on paper exactly
/// as it does on screen. 80 mm wide, as long as it needs.
Future<List<int>> paperPdf(RenderRepaintBoundary boundary) async {
  final image = await boundary.toImage(pixelRatio: 3);
  final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  const width = 80 * PdfPageFormat.mm;
  final height = width * image.height / image.width;
  image.dispose();
  final document = pw.Document()
    ..addPage(pw.Page(
        pageFormat: PdfPageFormat(width, height),
        build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill)));
  return document.save();
}
