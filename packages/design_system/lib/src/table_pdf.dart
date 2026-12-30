import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'letterhead.dart';
import 'tokens.dart';

/// A table on landscape A4 pages, or upright ones if [portrait], header repeated on each.
///
/// Pages are drawn by the same text engine as the screens and placed in the PDF
/// as pictures, so Arabic is shaped correctly without shipping a font. The text
/// cannot be selected; use the Excel export for figures to work with.
///
/// [head] is printed at the end of the title's line. Rows whose index is in
/// [strong] stand out. [flex] fixes the columns' shares. [onPage] is given each
/// page's picture, to show it on the screen.
Future<List<int>> tablePdf({
  required String title,
  required String subtitle,
  required List<String> columns,
  required List<List<String>> rows,
  required List<bool> numeric,
  required bool rightToLeft,
  List<String>? totals,
  Letterhead? head,
  Set<int> strong = const {},
  List<int>? flex,
  bool portrait = false,
  void Function(Uint8List png)? onPage,
}) async {
  const format = PdfPageFormat.a4;
  // Drawn at twice the page size so it stays sharp on paper.
  const scale = 2.0, margin = 28.0, rowHeight = 18.0, top = 74.0;
  final width = portrait ? format.width : format.height, height = portrait ? format.height : format.width;
  final perPage = ((height - top - margin) / rowHeight).floor() - 1;
  final lines = [...rows, if (totals != null) totals];
  final pages = max(1, (lines.length / perPage).ceil());
  final direction = rightToLeft ? TextDirection.rtl : TextDirection.ltr;

  // Wider columns for longer contents, within limits.
  final weights = flex ?? [
    for (var i = 0; i < columns.length; i++)
      lines.take(200).fold<int>(columns[i].length, (longest, row) => max(longest, row[i].length)).clamp(6, 28)
  ];
  final total = weights.fold<int>(0, (a, b) => a + b);
  final widths = [for (final w in weights) (width - 2 * margin) * w / total];

  ui.Image? logo;
  if (head?.logo case final png?) {
    logo = (await (await ui.instantiateImageCodec(png)).getNextFrame()).image;
  }

  final document = pw.Document(title: title);
  for (var page = 0; page < pages; page++) {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)
      ..scale(scale)
      ..drawRect(ui.Rect.fromLTWH(0, 0, width, height), ui.Paint()..color = const ui.Color(0xFFFFFFFF));

    void write(String text, double left, double y, double space,
        {double size = 8.5, bool bold = false, Color color = Palette.ink, bool centre = false, bool end = false}) {
      final painter = TextPainter(
          text: TextSpan(
              text: text,
              style: TextStyle(
                  fontFamily: Palette.fontFamily, fontSize: size, color: color, fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
          textDirection: direction,
          textAlign: centre ? TextAlign.center : end ? TextAlign.end : TextAlign.start,
          maxLines: 1,
          ellipsis: '…')
        ..layout(minWidth: space, maxWidth: space);
      painter
        ..paint(canvas, ui.Offset(left, y))
        ..dispose();
    }

    write(title, margin, 22, width - 2 * margin, size: 16, bold: true, color: Palette.ink);
    write(subtitle, margin, 46, width - 2 * margin, size: 9, color: const Color(0xFF4C6269));
    if (head != null) {
      var space = width / 2 - margin;
      if (logo case final logo?) {
        final size = applyBoxFit(BoxFit.contain, ui.Size(logo.width * 1.0, logo.height * 1.0), const ui.Size(80, 44)).destination;
        canvas.drawImageRect(
            logo,
            ui.Rect.fromLTWH(0, 0, logo.width * 1.0, logo.height * 1.0),
            ui.Rect.fromLTWH(rightToLeft ? margin : width - margin - size.width, 18, size.width, size.height),
            ui.Paint()..filterQuality = ui.FilterQuality.medium);
        space -= size.width + 10;
        write(head.business, rightToLeft ? margin + size.width + 10 : width / 2, 22, space, size: 13, bold: true, end: true);
        write(head.line, rightToLeft ? margin + size.width + 10 : width / 2, 46, space, color: const Color(0xFF4C6269), end: true);
      } else {
        write(head.business, rightToLeft ? margin : width / 2, 22, space, size: 13, bold: true, end: true);
        write(head.line, rightToLeft ? margin : width / 2, 46, space, color: const Color(0xFF4C6269), end: true);
      }
    }
    write('\u2066${page + 1} / $pages\u2069', margin, height - 20, width - 2 * margin, size: 8);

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
      if (strong.contains(i)) {
        canvas.drawRect(ui.Rect.fromLTWH(margin, y, width - 2 * margin, rowHeight),
            ui.Paint()..color = const Color(0x120A2E38));
      }
      line(lines[i], y, bold: strong.contains(i) || totals != null && i == lines.length - 1);
      y += rowHeight;
      canvas.drawLine(ui.Offset(margin, y), ui.Offset(width - margin, y), rule);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage((width * scale).round(), (height * scale).round());
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    image.dispose();
    picture.dispose();
    onPage?.call(png);
    document.addPage(pw.Page(
        pageFormat: PdfPageFormat(width, height),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill)));
  }
  logo?.dispose();
  return document.save();
}
