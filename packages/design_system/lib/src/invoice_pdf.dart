import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'letterhead.dart';
import 'tokens.dart';

/// One invoice as it goes on paper. Every word is given, already translated.
class InvoiceSheet {
  const InvoiceSheet({
    required this.head,
    required this.title,
    required this.number,
    required this.customer,
    required this.details,
    required this.columns,
    required this.rows,
    required this.totals,
    this.settled = const [],
    this.blanks = const [],
    required this.signatures,
    this.note,
  });

  final Letterhead head;
  final String title, number;

  /// Label and value, in two columns under the heading.
  final List<(String, String)> customer, details;

  /// The product comes second, after the line's number, and has the most room.
  final List<String> columns;
  final List<List<String>> rows;

  /// The last one is what is owed.
  final List<(String, String)> totals;

  /// Under it: what has been paid and what is left.
  final List<(String, String)> settled;

  /// Filled in by hand at the customer's.
  final List<String> blanks;
  final List<String> signatures;
  final String? note;
}

/// Invoices on upright A4, each beginning on its own page, the table heading
/// repeated when one runs on. Drawn as pictures like [tablePdf], and in ink that
/// also reads on a black-and-white printer.
Future<List<int>> invoicesPdf(List<InvoiceSheet> sheets, {required bool rightToLeft, required String title}) async {
  const format = PdfPageFormat.a4;
  const scale = 2.5, margin = 36.0, headRow = 24.0, pad = 6.0;
  final width = format.width, height = format.height, inner = width - 2 * margin;
  final direction = rightToLeft ? TextDirection.rtl : TextDirection.ltr;
  const soft = Color(0xFF4C6269), faint = Color(0xFFB9C6C9), band = Color(0xFFEEF3F3);

  TextPainter words(String text, double space,
          {double size = 10, FontWeight weight = FontWeight.w400, Color color = Palette.ink, TextAlign align = TextAlign.start, int lines = 1}) =>
      TextPainter(
          text: TextSpan(
              text: text,
              style: TextStyle(
                  fontFamily: Palette.fontFamily, fontSize: size, height: 1.35, color: color, fontWeight: weight)),
          textDirection: direction,
          textAlign: align,
          maxLines: lines,
          ellipsis: '…')
        ..layout(minWidth: space, maxWidth: space);

  /// Where a box that begins [from] the reading side lies on the page.
  double x(double from, double space) => rightToLeft ? width - margin - from - space : margin + from;

  Future<ui.Image?> picture(Uint8List? png) async =>
      png == null ? null : (await (await ui.instantiateImageCodec(png)).getNextFrame()).image;

  final document = pw.Document(title: title);
  // Most often the same one on every sheet.
  Uint8List? logoBytes;
  ui.Image? logo;
  for (final sheet in sheets) {
    if (!identical(sheet.head.logo, logoBytes)) {
      logo?.dispose();
      logo = await picture(logoBytes = sheet.head.logo);
    }
    final mark = logo == null
        ? ui.Size.zero
        : applyBoxFit(BoxFit.contain, ui.Size(logo.width * 1.0, logo.height * 1.0), const ui.Size(112, 56)).destination;
    final beside = logo == null ? 0.0 : mark.width + 12;
    final nameSpace = inner * .62 - beside;
    final small = [for (final text in [sheet.head.line, sheet.head.place]) if (text.isNotEmpty) text];
    // As large as fits on one line, or two lines of a smaller size.
    final oneLine = TextPainter(
        text: TextSpan(
            text: sheet.head.business,
            style: const TextStyle(fontFamily: Palette.fontFamily, fontSize: 20, fontWeight: FontWeight.w700)),
        textDirection: direction)
      ..layout();
    final fits = oneLine.width <= nameSpace;
    oneLine.dispose();
    final underName = 30.0 + (fits ? 28 : 40);
    final ruleAt = max(92.0, underName + small.length * 14 + 8);

    final weights = [for (var i = 0; i < sheet.columns.length; i++) i == 0 ? .5 : i == 1 ? 4.2 : 1.35];
    final sum = weights.reduce((a, b) => a + b);
    final widths = [for (final w in weights) inner * w / sum];
    double rowHeight(List<String> row) {
      final name = words(row[1], widths[1] - 2 * pad, lines: 3);
      final tall = name.height + 10;
      name.dispose();
      return max(24, tall);
    }

    // Lay the rows out on pages before drawing, so "1 / 3" is known.
    final facts = max(sheet.customer.length, sheet.details.length);
    final firstTop = ruleAt + 28 + facts * 24;
    const nextTop = 92.0, foot = 44.0;
    final closing = 36.0 + (sheet.totals.length + sheet.settled.length) * 20 + sheet.blanks.length * 4 + (sheet.note == null ? 0 : 34) + 74;
    final pages = <List<List<String>>>[[]];
    var y = firstTop + headRow;
    for (final row in sheet.rows) {
      final tall = rowHeight(row);
      if (y + tall > height - foot) {
        pages.add([]);
        y = nextTop + headRow;
      }
      pages.last.add(row);
      y += tall;
    }
    // The totals and signatures stay together.
    if (y + closing > height - foot) pages.add([]);

    var index = 0;
    for (final (page, rows) in pages.indexed) {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder)
        ..scale(scale)
        ..drawRect(ui.Rect.fromLTWH(0, 0, width, height), ui.Paint()..color = const ui.Color(0xFFFFFFFF));
      void write(String text, double from, double top, double space,
          {double size = 10, FontWeight weight = FontWeight.w400, Color color = Palette.ink, TextAlign align = TextAlign.start, int lines = 1}) {
        words(text, space, size: size, weight: weight, color: color, align: align, lines: lines)
          ..paint(canvas, ui.Offset(x(from, space), top))
          ..dispose();
      }

      void rule(double top, {double from = 0, double? space, double thick = .7, Color color = faint}) {
        final left = x(from, space ?? inner);
        canvas.drawLine(ui.Offset(left, top), ui.Offset(left + (space ?? inner), top),
            ui.Paint()
              ..color = color
              ..strokeWidth = thick);
      }

      final half = inner / 2;
      if (page == 0) {
        if (logo case final logo?) {
          canvas.drawImageRect(
              logo,
              ui.Rect.fromLTWH(0, 0, logo.width * 1.0, logo.height * 1.0),
              ui.Rect.fromLTWH(x(0, mark.width), 28 + (56 - mark.height) / 2, mark.width, mark.height),
              ui.Paint()..filterQuality = ui.FilterQuality.medium);
        }
        write(sheet.head.business, beside, 30, nameSpace,
            size: fits ? 20 : 14, weight: FontWeight.w700, lines: fits ? 1 : 2);
        for (final (i, text) in small.indexed) {
          write(text, beside, underName + i * 14, nameSpace, size: 9, color: soft);
        }
      } else {
        write(sheet.head.business, 0, 30, inner * .62, size: 14, weight: FontWeight.w700, lines: 2);
      }
      write(sheet.title, inner * .64, 30, inner * .36, size: 12, color: soft, align: TextAlign.end);
      write(sheet.number, inner * .64, 46, inner * .36, size: 15, weight: FontWeight.w700, align: TextAlign.end);
      double top;
      if (page == 0) {
        rule(ruleAt, thick: 1.6, color: Palette.ink);
        for (final (column, facts) in [sheet.customer, sheet.details].indexed) {
          for (final (i, (label, value)) in facts.indexed) {
            write(label, column * half, ruleAt + 12 + i * 24, 72, size: 9, color: soft);
            write(value, column * half + 74, ruleAt + 10 + i * 24, half - 84,
                size: 10.5, weight: i == 0 ? FontWeight.w700 : FontWeight.w500, lines: 1);
          }
        }
        top = firstTop;
      } else {
        rule(80, thick: 1.6, color: Palette.ink);
        top = nextTop;
      }

      if (rows.isNotEmpty) {
        canvas.drawRect(ui.Rect.fromLTWH(margin, top, inner, headRow), ui.Paint()..color = band);
        rule(top, color: Palette.ink, thick: 1);
        void cells(List<String> row, double top, {bool head = false}) {
          var from = 0.0;
          for (final (i, cell) in row.indexed) {
            write(cell, from + pad, top + 5, widths[i] - 2 * pad,
                size: head ? 9 : 10,
                weight: head || i == row.length - 1 ? FontWeight.w700 : FontWeight.w400,
                align: i == 1 ? TextAlign.start : TextAlign.center,
                lines: !head && i == 1 ? 3 : 1);
            from += widths[i];
          }
        }

        cells(sheet.columns, top, head: true);
        top += headRow;
        rule(top, color: Palette.ink, thick: 1);
        for (final row in rows) {
          cells(['${++index}', ...row.skip(1)], top);
          top += rowHeight(row);
          rule(top);
        }
      }

      if (page == pages.length - 1) {
        top += 14;
        final begin = top;
        const box = 218.0;
        for (final (i, (label, value)) in [...sheet.totals, ...sheet.settled].indexed) {
          final last = i == sheet.totals.length - 1;
          final tall = last ? 26.0 : 20.0;
          if (last) {
            canvas.drawRect(ui.Rect.fromLTWH(x(inner - box, box), top, box, tall), ui.Paint()..color = band);
          }
          write(label, inner - box + pad, top + (last ? 4 : 2), 90,
              size: last ? 12 : 10, weight: last ? FontWeight.w700 : FontWeight.w400, color: last ? Palette.ink : soft);
          write(value, inner - box + 96, top + (last ? 3 : 2), box - 96 - pad,
              size: last ? 13 : 10, weight: last ? FontWeight.w700 : FontWeight.w500, align: TextAlign.end);
          top += tall;
        }
        for (final (i, label) in sheet.blanks.indexed) {
          write(label, 0, begin + 2 + i * 26, 62, size: 10, color: soft);
          rule(begin + 18 + i * 26, from: 64, space: 150, color: soft);
        }
        top = max(top, begin + sheet.blanks.length * 26) + 12;
        if (sheet.note case final note?) {
          write(note, 0, top, inner, size: 9.5, color: soft, lines: 2);
          top += 34;
        }
        final each = inner / sheet.signatures.length;
        for (final (i, label) in sheet.signatures.indexed) {
          write(label, i * each, top + 4, each - 24, size: 10, color: soft);
          rule(top + 54, from: i * each, space: each - 40, color: soft);
        }
      }
      if (pages.length > 1) {
        write('\u2066${page + 1} / ${pages.length}\u2069', 0, height - 28, inner,
            size: 8.5, color: soft, align: TextAlign.center);
      }

      final drawing = recorder.endRecording();
      final image = await drawing.toImage((width * scale).round(), (height * scale).round());
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      image.dispose();
      drawing.dispose();
      document.addPage(pw.Page(
          pageFormat: format,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill)));
    }
  }
  logo?.dispose();
  return document.save();
}
