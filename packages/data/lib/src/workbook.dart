/// Excel workbooks, written and read. Only what this product needs: values,
/// a few looks, lists to choose from, and no formulas.
library;

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

const _head = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
const _main = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const _rel = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships';

/// The looks a cell may have, in the order of the style table below.
enum Look { plain, bold, money, date, time, boldMoney, text, heading, requiredHeading, example, wrapped, title }

/// A cell: a [String], a [num], or a [DateTime] as Excel counts days. Null is empty.
typedef CellOut = ({Object? value, Look look});

/// A column: how wide, how its empty cells behave, what may be chosen in them,
/// and what Excel says when one is pressed.
class ColumnOut {
  const ColumnOut({this.width = 18, this.look = Look.plain, this.options = const [], this.hintTitle = '', this.hint = ''});
  final double width;
  final Look look;
  final List<String> options;
  final String hintTitle, hint;
}

class SheetOut {
  const SheetOut(this.name, {required this.columns, required this.rows, this.frozen = true});
  final String name;
  final List<ColumnOut> columns;
  final List<List<CellOut>> rows;

  /// Whether the first row stays in sight.
  final bool frozen;
}

String _xml(String value) => value
    // Control characters are not allowed in XML at all.
    .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

String _column(int index) =>
    index < 26 ? String.fromCharCode(65 + index) : _column(index ~/ 26 - 1) + _column(index % 26);

final _dayZero = DateTime.utc(1899, 12, 30);

/// Excel counts days from 1899-12-30, in wall-clock time.
double _serial(DateTime at) =>
    DateTime.utc(at.year, at.month, at.day, at.hour, at.minute).difference(_dayZero).inMinutes / (24 * 60);

String _fill(String rgb) =>
    '<fill><patternFill patternType="solid"><fgColor rgb="FF$rgb"/><bgColor indexed="64"/></patternFill></fill>';

final _styles = '$_head<styleSheet xmlns="$_main">'
    '<numFmts count="2"><numFmt numFmtId="164" formatCode="yyyy-mm-dd"/>'
    '<numFmt numFmtId="165" formatCode="yyyy-mm-dd hh:mm"/></numFmts>'
    '<fonts count="5"><font><sz val="11"/><name val="Arial"/></font><font><b/><sz val="11"/><name val="Arial"/></font>'
    '<font><b/><sz val="11"/><color rgb="FFFFFFFF"/><name val="Arial"/></font>'
    '<font><i/><sz val="11"/><color rgb="FF8A979B"/><name val="Arial"/></font>'
    '<font><b/><sz val="16"/><color rgb="FF0E5A6B"/><name val="Arial"/></font></fonts>'
    '<fills count="5"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill>'
    '${_fill('0E5A6B')}${_fill('FFC65C')}${_fill('F4F7F7')}</fills>'
    '<borders count="1"><border/></borders><cellStyleXfs count="1"><xf/></cellStyleXfs>'
    '<cellXfs count="12"><xf/><xf fontId="1" applyFont="1"/><xf numFmtId="4" applyNumberFormat="1"/>'
    '<xf numFmtId="164" applyNumberFormat="1"/><xf numFmtId="165" applyNumberFormat="1"/>'
    '<xf numFmtId="4" fontId="1" applyNumberFormat="1" applyFont="1"/>'
    '<xf numFmtId="49" applyNumberFormat="1"/>'
    '<xf fontId="2" fillId="2" applyFont="1" applyFill="1"/><xf fontId="1" fillId="3" applyFont="1" applyFill="1"/>'
    '<xf numFmtId="49" fontId="3" fillId="4" applyNumberFormat="1" applyFont="1" applyFill="1"/>'
    '<xf applyAlignment="1"><alignment vertical="top" wrapText="1"/></xf><xf fontId="4" applyFont="1"/>'
    '</cellXfs></styleSheet>';

String _sheet(SheetOut sheet, bool rightToLeft) {
  final out = StringBuffer('$_head<worksheet xmlns="$_main">'
      '<sheetViews><sheetView workbookViewId="0"${rightToLeft ? ' rightToLeft="1"' : ''}>');
  if (sheet.frozen) out.write('<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/>');
  out.write('</sheetView></sheetViews><cols>');
  for (final (i, c) in sheet.columns.indexed) {
    out.write('<col min="${i + 1}" max="${i + 1}" width="${c.width}" style="${c.look.index}" customWidth="1"/>');
  }
  out.write('</cols><sheetData>');
  for (final (i, row) in sheet.rows.indexed) {
    out.write('<row r="${i + 1}">');
    for (final (j, cell) in row.indexed) {
      final ref = '${_column(j)}${i + 1}', style = cell.look.index;
      switch (cell.value) {
        case null:
          break;
        case final num n:
          out.write('<c r="$ref" s="$style"><v>$n</v></c>');
        case final DateTime at:
          out.write('<c r="$ref" s="$style"><v>${_serial(at)}</v></c>');
        case final value:
          out.write('<c r="$ref" s="$style" t="inlineStr"><is><t xml:space="preserve">${_xml('$value')}</t></is></c>');
      }
    }
    out.write('</row>');
  }
  out.write('</sheetData>');
  final helped = [for (final (i, c) in sheet.columns.indexed) if (c.options.isNotEmpty || c.hint.isNotEmpty) (i, c)];
  if (helped.isNotEmpty) {
    out.write('<dataValidations count="${helped.length}">');
    for (final (i, c) in helped) {
      out.write('<dataValidation ${c.options.isEmpty ? '' : 'type="list" '}allowBlank="1" showInputMessage="1" '
          '${c.options.isEmpty ? '' : 'showErrorMessage="1" '}'
          'promptTitle="${_xml(c.hintTitle)}" prompt="${_xml(c.hint)}" sqref="${_column(i)}2:${_column(i)}20000"');
      out.write(c.options.isEmpty ? '/>' : '><formula1>"${_xml(c.options.join(','))}"</formula1></dataValidation>');
    }
    out.write('</dataValidations>');
  }
  out.write('</worksheet>');
  return '$out';
}

List<int> writeWorkbook(List<SheetOut> sheets, {required bool rightToLeft}) {
  final numbers = [for (var i = 1; i <= sheets.length; i++) i];
  const types = 'application/vnd.openxmlformats-officedocument.spreadsheetml';
  final files = {
    '[Content_Types].xml': '$_head<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="$types.sheet.main+xml"/>'
        '${[for (final n in numbers) '<Override PartName="/xl/worksheets/sheet$n.xml" ContentType="$types.worksheet+xml"/>'].join()}'
        '<Override PartName="/xl/styles.xml" ContentType="$types.styles+xml"/>'
        '</Types>',
    '_rels/.rels': '$_head<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="$_rel/officeDocument" Target="xl/workbook.xml"/></Relationships>',
    'xl/workbook.xml': '$_head<workbook xmlns="$_main" xmlns:r="$_rel"><sheets>'
        '${[for (final n in numbers) '<sheet name="${_xml(sheets[n - 1].name)}" sheetId="$n" r:id="rId$n"/>'].join()}'
        '</sheets></workbook>',
    'xl/_rels/workbook.xml.rels': '$_head<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '${[for (final n in numbers) '<Relationship Id="rId$n" Type="$_rel/worksheet" Target="worksheets/sheet$n.xml"/>'].join()}'
        '<Relationship Id="rId0" Type="$_rel/styles" Target="styles.xml"/></Relationships>',
    'xl/styles.xml': _styles,
    for (final n in numbers) 'xl/worksheets/sheet$n.xml': _sheet(sheets[n - 1], rightToLeft),
  };
  final archive = Archive();
  for (final MapEntry(key: path, value: content) in files.entries) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(path, bytes.length, bytes));
  }
  return ZipEncoder().encode(archive);
}

// -------------------------------------------------------------------- Reading

/// A row as its number in Excel and its cells: [String], [num], [bool],
/// [DateTime] (UTC, as written) or null.
typedef RowIn = ({int number, List<Object?> cells});
typedef SheetIn = ({String name, List<RowIn> rows});

/// No real sheet of records unpacks to this much; a crafted one could.
const _largestPart = 200 * 1024 * 1024;

/// Reads the values of every sheet. Throws a [FormatException] for anything
/// that is not an .xlsx workbook, an old .xls or a locked one included.
List<SheetIn> readWorkbook(List<int> bytes) {
  try {
    return _read(bytes);
  } on FormatException {
    rethrow;
  } catch (_) {
    // Whatever the parsers trip over, the answer to the user is the same.
    throw const FormatException('workbook');
  }
}

List<SheetIn> _read(List<int> bytes) {
  if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4B) throw const FormatException('workbook');
  final archive = ZipDecoder().decodeBytes(bytes);
  XmlElement? part(String path) {
    final file = archive.findFile(path);
    if (file == null) return null;
    if (file.size > _largestPart) throw const FormatException('workbook');
    return XmlDocument.parse(utf8.decode(file.content as List<int>)).rootElement;
  }

  Iterable<XmlElement> children(XmlElement? parent, String name) =>
      parent?.childElements.where((e) => e.name.local == name) ?? const [];
  String? attribute(XmlElement e, String name) =>
      e.attributes.where((a) => a.name.local == name).firstOrNull?.value;
  String textOf(XmlElement e) => [
        // Runs of rich text, without the phonetic guides.
        for (final c in e.childElements)
          if (c.name.local == 't') c.innerText else if (c.name.local == 'r') textOf(c)
      ].join();

  final book = part('xl/workbook.xml');
  if (book == null) throw const FormatException('workbook');
  final from1904 =
      const {'1', 'true'}.contains(children(book, 'workbookPr').map((e) => attribute(e, 'date1904')).firstOrNull);
  final targets = {
    for (final r in children(part('xl/_rels/workbook.xml.rels'), 'Relationship'))
      attribute(r, 'Id'): attribute(r, 'Target') ?? ''
  };
  final shared = [for (final e in children(part('xl/sharedStrings.xml'), 'si')) textOf(e)];

  // Which looks show a date: a date is a number like any other otherwise.
  final styles = part('xl/styles.xml');
  final own = {
    for (final f in children(children(styles, 'numFmts').firstOrNull, 'numFmt'))
      attribute(f, 'numFmtId'): (attribute(f, 'formatCode') ?? '').replaceAll(RegExp(r'"[^"]*"|\\.|\[[^\]]*\]'), '')
  };
  final dates = [
    for (final x in children(children(styles, 'cellXfs').firstOrNull, 'xf'))
      switch (attribute(x, 'numFmtId')) {
        final id? when own.containsKey(id) => own[id]!.contains(RegExp('[yd]', caseSensitive: false)),
        final id? => (int.tryParse(id) ?? 0) >= 14 && (int.tryParse(id) ?? 0) <= 22 ||
            // The calendars of East Asian and Arabic Excels.
            (int.tryParse(id) ?? 0) >= 27 && (int.tryParse(id) ?? 0) <= 36,
        null => false,
      }
  ];

  Object? value(XmlElement cell) {
    final raw = children(cell, 'v').firstOrNull?.innerText;
    switch (attribute(cell, 't')) {
      case 's':
        return raw == null ? null : shared[int.parse(raw)];
      case 'inlineStr':
        return textOf(children(cell, 'is').first);
      case 'str':
        return raw;
      case 'b':
        return raw == '1';
      case 'e':
        // An error such as #N/A, kept so it is refused and not taken as empty.
        return raw;
      case 'd':
        return raw == null ? null : DateTime.parse('${raw.substring(0, 10)}T00:00:00Z');
    }
    if (raw == null || raw.isEmpty) return null;
    final number = num.parse(raw);
    final style = int.tryParse(attribute(cell, 's') ?? '') ?? 0;
    if (style < dates.length && dates[style]) {
      return _dayZero.add(Duration(minutes: ((number + (from1904 ? 1462 : 0)) * 24 * 60).round()));
    }
    return number;
  }

  int columnOf(String ref) {
    var n = 0;
    for (final unit in ref.codeUnits) {
      if (unit < 65 || unit > 90) break;
      n = n * 26 + unit - 64;
    }
    return n - 1;
  }

  final sheets = <SheetIn>[];
  for (final s in children(children(book, 'sheets').firstOrNull, 'sheet')) {
    final id = s.attributes.where((a) => a.name.local == 'id' && a.name.prefix != null).firstOrNull?.value;
    final target = targets[id] ?? '';
    final root = part(target.startsWith('/') ? target.substring(1) : 'xl/$target');
    final rows = <RowIn>[];
    var number = 0;
    for (final row in children(children(root, 'sheetData').firstOrNull, 'row')) {
      number = int.tryParse(attribute(row, 'r') ?? '') ?? number + 1;
      final cells = <Object?>[];
      for (final cell in children(row, 'c')) {
        final ref = attribute(cell, 'r');
        final at = ref == null ? cells.length : columnOf(ref);
        // Excel itself ends at 16384 columns; records end long before.
        if (at < 0 || at > 1000) continue;
        while (cells.length <= at) {
          cells.add(null);
        }
        final read = value(cell);
        cells[at] = read is String && read.trim().isEmpty ? null : read;
      }
      if (cells.any((c) => c != null)) rows.add((number: number, cells: cells));
    }
    sheets.add((name: attribute(s, 'name') ?? '', rows: rows));
  }
  return sheets;
}
