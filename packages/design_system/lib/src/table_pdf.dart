import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'tokens.dart';

/// A table on landscape A4 pages, header repeated on each.
///
/// Pages are drawn by the same text engine as the screens and placed in the PDF
/// as pictures, so Arabic is shaped correctly without shipping a font. The text
/// cannot be selected; use the Excel export for figures to work with.
Future<List<int>> tablePdf({
  required String title,
  required String subtitle,
  required List<String> columns,
  required List<List<String>> rows,
  required List<bool> numeric,
  required bool rightToLeft,
  List<String>? totals,
}) async {
  const format = PdfPageFormat.a4;
  // Drawn at twice the page size so it stays sharp on paper.
  const scale = 2.0, margin = 28.0, rowHeight = 18.0, top = 74.0;
  final width = format.height, height = format.width;
  final perPage = ((height - top - margin) / rowHeight).floor() - 1;
  final lines = [...rows, if (totals != null) totals];
  final pages = max(1, (lines.length / perPage).ceil());
  final direction = rightToLeft ? TextDirection.rtl : TextDirection.ltr;

  // Wider columns for longer contents, within limits.
  final weights = [
    for (var i = 0; i < columns.length; i++)
      lines.take(200).fold<int>(columns[i].length, (longest, row) => max(longest, row[i].length)).clamp(6, 28)
  ];
  final total = weights.fold<int>(0, (a, b) => a + b);
  final widths = [for (final w in weights) (width - 2 * margin) * w / total];

  final document = pw.Document(title: title);
  for (var page = 0; page < pages; page++) {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)
      ..scale(scale)
      ..drawRect(ui.Rect.fromLTWH(0, 0, width, height), ui.Paint()..color = const ui.Color(0xFFFFFFFF));

    void write(String text, double left, double y, double space,
        {double size = 8.5, bool bold = false, Color color = Palette.ink, bool centre = false}) {
      final painter = TextPainter(
          text: TextSpan(
              text: text,
              style: TextStyle(
                  fontFamily: Palette.fontFamily, fontSize: size, color: color, fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
          textDirection: direction,
          textAlign: centre ? TextAlign.center : TextAlign.start,
          maxLines: 1,
          ellipsis: '…')
        ..layout(minWidth: space, maxWidth: space);
      painter
        ..paint(canvas, ui.Offset(left, y))
        ..dispose();
    }

    write(title, margin, 22, width - 2 * margin, size: 16, bold: true, color: Palette.ink);
    write(subtitle, margin, 46, width - 2 * margin, size: 9, color: const Color(0xFF4C6269));
    write('${page + 1} / $pages', margin, height - 20, width - 2 * margin, size: 8);

    void line(List<String> cells, double y, {bool bold = false, Color color = Palette.ink}) {
      var x = rightToLeft ? width - margin : margin;
      for (var i = 0; i < cells.length; i++) {
        if (rightToLeft) x -= widths[i];
        write(cells[i], x + 5, y + 4, widths[i] - 10, bold: bold, color: color, centre: numeric[i]);
        if (!rightToLeft) x += widths[i];
      }
    }

    canvas.drawRect(ui.Rect.fromLTWH(margin, top, width - 2 * margin, rowHeight),
        ui.Paint()..color = Palette.ink);
    line(columns, top, bold: true, color: const Color(0xFFFFFFFF));
    final rule = ui.Paint()
      ..color = const ui.Color(0xFFD9E1E2)
      ..strokeWidth = 0.6;
    var y = top + rowHeight;
    for (var i = page * perPage; i < min(lines.length, (page + 1) * perPage); i++) {
      line(lines[i], y, bold: totals != null && i == lines.length - 1);
      y += rowHeight;
      canvas.drawLine(ui.Offset(margin, y), ui.Offset(width - margin, y), rule);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage((width * scale).round(), (height * scale).round());
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    image.dispose();
    picture.dispose();
    document.addPage(pw.Page(
        pageFormat: PdfPageFormat(width, height),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill)));
  }
  return document.save();
}
