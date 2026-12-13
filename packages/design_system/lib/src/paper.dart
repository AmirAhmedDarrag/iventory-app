import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'theme.dart';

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
          data: khazantiTheme(Brightness.light),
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
