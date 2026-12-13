/// A report as a real Excel workbook: one sheet, numbers as numbers.
library;

import 'dart:convert';

import 'package:archive/archive.dart';

import 'reports.dart';

const _head = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
const _main = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const _rel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';

String _xml(String value) => value
    // Control characters are not allowed in XML at all.
    .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _column(int index) =>
    index < 26 ? String.fromCharCode(65 + index) : _column(index ~/ 26 - 1) + _column(index % 26);

/// Excel counts days from 1899-12-30, in local wall-clock time.
double _serial(int epoch) {
  final at = DateTime.fromMillisecondsSinceEpoch(epoch);
  return DateTime.utc(at.year, at.month, at.day, at.hour, at.minute).difference(DateTime.utc(1899, 12, 30)).inMinutes /
      (24 * 60);
}

// Styles, by index: 0 text, 1 bold, 2 money, 3 date, 4 date and time, 5 bold money.
const _styles = '$_head<styleSheet xmlns="$_main">'
    '<numFmts count="2"><numFmt numFmtId="164" formatCode="yyyy-mm-dd"/>'
    '<numFmt numFmtId="165" formatCode="yyyy-mm-dd hh:mm"/></numFmts>'
    '<fonts count="2"><font><sz val="11"/><name val="Arial"/></font><font><b/><sz val="11"/><name val="Arial"/></font></fonts>'
    '<fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>'
    '<borders count="1"><border/></borders><cellStyleXfs count="1"><xf/></cellStyleXfs>'
    '<cellXfs count="6"><xf/><xf fontId="1" applyFont="1"/><xf numFmtId="4" applyNumberFormat="1"/>'
    '<xf numFmtId="164" applyNumberFormat="1"/><xf numFmtId="165" applyNumberFormat="1"/>'
    '<xf numFmtId="4" fontId="1" applyNumberFormat="1" applyFont="1"/></cellXfs></styleSheet>';

List<int> reportXlsx(ReportData report, {required bool arabic}) {
  final rows = StringBuffer();
  var line = 0;
  void row(List<String Function(String cell)> cells) {
    line++;
    rows.write('<row r="$line">');
    for (final (i, cell) in cells.indexed) {
      rows.write(cell('${_column(i)}$line'));
    }
    rows.write('</row>');
  }

  String Function(String) text(String value, [int style = 0]) =>
      (ref) => '<c r="$ref" s="$style" t="inlineStr"><is><t xml:space="preserve">${_xml(value)}</t></is></c>';
  String Function(String) value(num number, [int style = 0]) => (ref) => '<c r="$ref" s="$style"><v>$number</v></c>';
  String Function(String) cell(ReportColumn column, Object? v, {bool bold = false}) {
    if (v == null) return (_) => '';
    return switch (column.type) {
      ReportType.money => value((v as int) / 100, bold ? 5 : 2),
      ReportType.number => value(v as int, bold ? 1 : 0),
      ReportType.date => value(_serial(v as int), 3),
      ReportType.time => value(_serial(v as int), 4),
      ReportType.code => text(reportWord('$v', arabic)),
      ReportType.text => text('$v'),
    };
  }

  row([for (final c in report.columns) text(arabic ? c.ar : c.en, 1)]);
  for (final values in report.rows) {
    row([for (final (i, c) in report.columns.indexed) cell(c, values[i])]);
  }
  if (report.totals case final totals?) {
    row([
      for (final (i, c) in report.columns.indexed)
        i == 0 && totals[0] == null ? text(arabic ? 'الإجمالي' : 'Total', 1) : cell(c, totals[i], bold: true)
    ]);
  }

  final name = _xml((arabic ? report.kind.ar : report.kind.en));
  final files = {
    '[Content_Types].xml': '$_head<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
        '</Types>',
    '_rels/.rels': '$_head<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="$_rel/officeDocument" Target="xl/workbook.xml"/></Relationships>',
    'xl/workbook.xml': '$_head<workbook xmlns="$_main" xmlns:r="$_rel">'
        '<sheets><sheet name="$name" sheetId="1" r:id="rId1"/></sheets></workbook>',
    'xl/_rels/workbook.xml.rels': '$_head<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="$_rel/worksheet" Target="worksheets/sheet1.xml"/>'
        '<Relationship Id="rId2" Type="$_rel/styles" Target="styles.xml"/></Relationships>',
    'xl/styles.xml': _styles,
    'xl/worksheets/sheet1.xml': '$_head<worksheet xmlns="$_main">'
        '<sheetViews><sheetView workbookViewId="0"${arabic ? ' rightToLeft="1"' : ''}>'
        '<pane ySplit="1" topLeftCell="A2" state="frozen"/></sheetView></sheetViews>'
        '<cols><col min="1" max="${report.columns.length}" width="18" customWidth="1"/></cols>'
        '<sheetData>$rows</sheetData></worksheet>',
  };
  final archive = Archive();
  for (final MapEntry(key: path, value: content) in files.entries) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(path, bytes.length, bytes));
  }
  return ZipEncoder().encode(archive);
}
