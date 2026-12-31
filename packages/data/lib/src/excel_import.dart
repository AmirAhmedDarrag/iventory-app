import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'audit.dart';
import 'catalog.dart';
import 'customers.dart';
import 'desktop_database.dart';
import 'distribution.dart';
import 'excel_sheets.dart';
import 'finance.dart';
import 'inventory.dart';
import 'parties.dart';
import 'office_invoices.dart';
import 'records.dart';
import 'workbook.dart';

/// A row that cannot be entered, and why. [row] is its number in Excel, or null
/// for the sheet as a whole.
typedef ImportProblem = ({ExcelSheet sheet, int? row, Words why});
typedef ImportCount = ({int added, int updated, int skipped});

class ImportReport {
  ImportReport({required this.counts, required this.problems, required this.notes, required this.importedBefore});
  final Map<ExcelSheet, ImportCount> counts;
  final List<ImportProblem> problems;

  /// What was left out and may not have been meant to be.
  final List<Words> notes;

  /// When this very file was entered before. Entering it again would repeat its
  /// receipts, invoices and vouchers.
  final DateTime? importedBefore;

  bool get isEmpty => counts.values.every((c) => c.added + c.updated + c.skipped == 0);
  bool get ready => problems.isEmpty && !isEmpty;
}

/// Enters a filled copy of the example workbook, through the same doors and
/// checks as the screens use. All of it goes in, or none.
class ExcelImport {
  ExcelImport(
      {required this.accounts,
      required this.catalog,
      required this.customers,
      required this.officeInvoices});
  final Accounts accounts;
  final Catalog catalog;
  final CustomerBook customers;
  final OfficeInvoices officeInvoices;

  Distribution get distribution => officeInvoices.distribution;
  Inventory get inventory => officeInvoices.inventory;
  Finance get finance => officeInvoices.finance;
  DesktopDatabase get db => catalog.db;
  AuditTrail get audit => catalog.audit;

  /// The sheets this person may fill in. The one of suppliers is read from older
  /// files only: they are customers.
  static List<ExcelSheet> sheetsFor(Actor actor) =>
      [for (final s in ExcelSheet.values) if (s != ExcelSheet.suppliers && actor.may(s.permission)) s];

  /// The example workbook: how to fill it in, then a sheet for each of [sheets].
  static List<int> template(Iterable<ExcelSheet> sheets, {required bool arabic}) {
    String t(String ar, String en) => arabic ? ar : en;
    CellOut c(Object? value, [Look look = Look.plain]) => (value: value, look: look);
    return writeWorkbook(rightToLeft: arabic, [
      SheetOut(t(_guide.ar, _guide.en), frozen: false, columns: const [
        ColumnOut(width: 26),
        ColumnOut(width: 26),
        ColumnOut(width: 12),
        ColumnOut(width: 80),
      ], rows: [
        [c(t('إدخال البيانات من Excel', 'Entering data from Excel'), Look.title)],
        [],
        for (final step in arabic
            ? const [
                '1. املأ الأوراق التي تحتاجها فقط، واترك الباقي فارغًا.',
                '2. الأعمدة الصفراء مطلوبة. لا تغير أسماء الأعمدة ولا أسماء الأوراق.',
                '3. الصفوف المكتوب في أولها «مثال» للتوضيح ولا تُدخل. اكتب بياناتك تحتها، ولا تكتب شيئًا في عمود «مثال».',
                '4. المنتج أو العميل المسجل من قبل تُعدل بياناته، والخانة الفارغة تبقى كما هي.',
                '5. احفظ الملف، ثم اختره من شاشة «إدخال من Excel». يراجعه البرنامج ويعرض لك النتيجة قبل أن يسجل أي شيء.',
              ]
            : const [
                '1. Fill in only the sheets you need and leave the rest empty.',
                '2. Yellow columns are required. Do not rename columns or sheets.',
                '3. Rows that begin with "Example" only show the way and are not entered. Write below them, and leave the "Example" column empty.',
                '4. A product or customer already recorded is updated, and an empty cell leaves what is there.',
                '5. Save the file and choose it on the "Enter from Excel" page. It is checked and shown to you before anything is recorded.',
              ])
          [c(step)],
        [],
        [
          c(t('الورقة', 'Sheet'), Look.heading),
          c(t('العمود', 'Column'), Look.heading),
          c(t('مطلوب', 'Required'), Look.heading),
          c(t('الشرح', 'Meaning'), Look.heading),
        ],
        for (final s in sheets) ...[
          [c(s.label(arabic), Look.bold), c(null), c(null), c(t(s.aboutAr, s.aboutEn), Look.bold)],
          for (final x in s.columns)
            [c(null), c(t(x.ar, x.en)), c(x.required ? t('نعم', 'Yes') : null), c(_explain(x, arabic), Look.wrapped)],
        ],
      ]),
      for (final s in sheets)
        SheetOut(s.label(arabic), columns: [
          const ColumnOut(width: 9),
          for (final x in s.columns)
            ColumnOut(
                width: x.width,
                look: x.look,
                options: [for (final o in x.options) t(o.$2, o.$3)],
                hintTitle: t(x.ar, x.en),
                hint: t(x.hintAr, x.hintEn)),
        ], rows: [
          [
            c(t(_example.ar, _example.en), Look.heading),
            for (final x in s.columns) c(x.heading(arabic), x.required ? Look.requiredHeading : Look.heading),
          ],
          for (final row in excelExamples(s, arabic))
            [
              c(t(_example.ar, _example.en), Look.example),
              for (final x in s.columns)
                c(switch (row[x.key]) {
                  final DateTime d => d.toIso8601String().substring(0, 10),
                  final v => v?.toString(),
                }, Look.example),
            ],
        ]),
    ]);
  }

  static final _guide = w('تعليمات', 'Instructions');
  static final _example = w('مثال', 'Example');

  static String _explain(ExcelColumn x, bool arabic) => [
        arabic ? x.hintAr : x.hintEn,
        if (x.options.isNotEmpty) x.options.map((o) => arabic ? o.$2 : o.$3).join(arabic ? '، ' : ', '),
      ].where((e) => e.isNotEmpty).join(' ');

  /// Goes through everything as if entering it, and takes it all back.
  Future<ImportReport> check(Actor actor, Uint8List file, {void Function(double done)? progress}) =>
      _go(actor, file, keep: false, progress: progress);

  /// Enters the file. When anything in it is refused nothing is kept, and the
  /// report says what.
  Future<ImportReport> enter(Actor actor, Uint8List file, {void Function(double done)? progress}) =>
      _go(actor, file, keep: true, progress: progress);

  Future<ImportReport> _go(Actor actor, Uint8List file,
      {required bool keep, void Function(double done)? progress}) async {
    if (!db.licensed) throw const LicenseBlocked();
    final hash = sha256.convert(file).toString();
    final before = await (db.select(db.auditLogs)
          ..where((a) => a.action.equals('excel.imported') & a.entityId.equals(hash))
          ..orderBy([(a) => OrderingTerm.desc(a.seq)])
          ..limit(1))
        .getSingleOrNull();
    final workbook = await _readAside(file);
    final run = _Run(this, actor, progress);
    run.read(workbook);
    try {
      await db.transaction(() async {
        await run.enter();
        if (!keep || run.problems.isNotEmpty) throw const _TakeBack();
        await audit.record('excel.imported', userId: actor.userId, entity: 'excel', entityId: hash, detail: {
          for (final MapEntry(:key, :value) in run.counts.entries) key.name: value.added + value.updated,
        });
      });
    } on _TakeBack {
      // As intended.
    }
    return ImportReport(
        counts: run.counts,
        problems: run.problems,
        notes: run.notes,
        importedBefore: before == null ? null : DateTime.fromMillisecondsSinceEpoch(before.at, isUtc: true).toLocal());
  }
}

/// Off the interface's own thread. Here, so nothing but the file goes along.
Future<List<SheetIn>> _readAside(Uint8List file) => Isolate.run(() => readWorkbook(file));

class _TakeBack implements Exception {
  const _TakeBack();
}

/// Something about a row that only a person can put right.
class _Problem implements Exception {
  const _Problem(this.why);
  final Words why;
}

/// Follows from a problem already told, so it is not told again.
class _Follows implements Exception {
  const _Follows();
}

Never _refuse(String ar, String en) => throw _Problem(w(ar, en));

String _western(String text) => text.replaceAllMapped(RegExp('[٠-٩]'), (m) => '${m[0]!.codeUnitAt(0) - 0x660}');

/// For finding records again: case and spacing do not matter.
String _key(String text) => text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// For headings and choices: nor do the ways of writing a letter.
String _loose(String text) => _western(text.toLowerCase())
    .replaceAll(RegExp('[ًٌٍَُِّْـ]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp(r'[^a-z0-9%ء-ي]'), '');

class _Row {
  _Row(this.sheet, this.number, this._cells);
  final ExcelSheet sheet;
  final int number;
  final Map<String, Object> _cells;

  Never _bad(String key, String ar, String en) {
    final column = sheet.columns.firstWhere((c) => c.key == key);
    _refuse('${column.ar}: $ar', '${column.en}: $en');
  }

  String? text(String key) => switch (_cells[key]) {
        null => null,
        final double n when n == n.roundToDouble() && n.abs() < 1e15 => '${n.toInt()}',
        final num n => '$n',
        final DateTime d => d.toIso8601String().substring(0, 10),
        final bool b => b ? '1' : '0',
        final v => switch ('$v'.trim()) { '' => null, final t => t },
      };

  String need(String key) => text(key) ?? _bad(key, 'خانة مطلوبة', 'this is required');

  /// Pounds or percent, as hundredths.
  int? hundredths(String key, {bool signed = false}) {
    final value = _cells[key];
    if (value is num) {
      final n = value * 100;
      // What a formula leaves behind the second decimal is not a price.
      if ((n - n.roundToDouble()).abs() > 1e-4 || n.abs() > 1e14 || (n < 0 && !signed)) {
        _bad(key, 'اكتب رقمًا بخانتين عشريتين على الأكثر', 'write a number with two decimals at most');
      }
      return n.round();
    }
    var typed = text(key);
    if (typed == null) return null;
    typed = _western(typed);
    // 1,250.00 as well as 1250.00.
    if (RegExp(r'^-?\d{1,3}(,\d{3})+(\.\d+)?$').hasMatch(typed)) typed = typed.replaceAll(',', '');
    final minus = signed && typed.startsWith('-');
    final read = parseHundredths(minus ? typed.substring(1) : typed) ??
        _bad(key, '«$typed» ليس رقمًا صحيحًا', '"$typed" is not a valid number');
    return minus ? -read : read;
  }

  int? whole(String key) {
    final value = hundredths(key);
    if (value == null) return null;
    if (value % 100 != 0) _bad(key, 'اكتب رقمًا بدون كسور', 'write a whole number');
    return value ~/ 100;
  }

  int quantity(String key, {bool zero = false}) {
    final value = whole(key) ?? _bad(key, 'خانة مطلوبة', 'this is required');
    if (value == 0 && !zero) _bad(key, 'يجب أن تكون أكبر من صفر', 'must be more than zero');
    return value;
  }

  double? degrees(String key, double limit) {
    final typed = text(key);
    if (typed == null) return null;
    final value = double.tryParse(_western(typed));
    if (value == null || value.abs() > limit) _bad(key, 'قيمة غير صحيحة', 'that value is not valid');
    return value;
  }

  String? choice(String key) {
    final typed = text(key);
    if (typed == null) return null;
    final column = sheet.columns.firstWhere((c) => c.key == key);
    for (final (code, ar, en) in column.options) {
      if ([code, ar, en].any((o) => _loose(o) == _loose(typed))) return code;
    }
    _bad(key, '«$typed» ليس من الاختيارات: ${column.options.map((o) => o.$2).join('، ')}',
        '"$typed" is not one of: ${column.options.map((o) => o.$3).join(', ')}');
  }

  bool? yes(String key) => switch (choice(key)) { null => null, final c => c == '1' };

  /// yyyy-MM-dd.
  String? date(String key) {
    final value = _cells[key];
    if (value == null) return null;
    if (value is DateTime) return value.toIso8601String().substring(0, 10);
    final typed = _western(text(key)!);
    final match = RegExp(r'^(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})$').firstMatch(typed);
    // Day first, as it is written here.
    final other = match == null ? RegExp(r'^(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})$').firstMatch(typed) : null;
    final (year, month, day) = match != null
        ? (int.parse(match[1]!), int.parse(match[2]!), int.parse(match[3]!))
        : other != null
            ? (int.parse(other[3]!), int.parse(other[2]!), int.parse(other[1]!))
            : (0, 0, 0);
    final read = DateTime.utc(year, month, day);
    if (year == 0 || read.month != month || read.day != day) {
      _bad(key, '«$typed» ليس تاريخًا. اكتبه مثل 2027-06-30', '"$typed" is not a date. Write it like 2027-06-30');
    }
    return read.toIso8601String().substring(0, 10);
  }
}

/// Records by the names people write for them.
class _Index {
  final _found = <String, String?>{};

  /// Names a problem was already told about.
  final _broken = <String>{};

  void add(String id, Iterable<String?> names) {
    for (final name in names.nonNulls) {
      final key = _key(name);
      // Two records by one name: neither is meant until the name says which.
      _found[key] = _found.containsKey(key) && _found[key] != id ? null : id;
    }
  }

  bool has(String name) => _found.containsKey(_key(name));
  bool clear(String name) => _found[_key(name)] != null;
  String? peek(String name) => _found[_key(name)];
  void spoil(String? name) {
    if (name != null) _broken.add(_key(name));
  }

  String find(String name, String ar, String en) {
    final key = _key(name), id = _found[key];
    if (id != null) return id;
    if (_broken.contains(key)) throw const _Follows();
    if (_found.containsKey(key)) {
      _refuse('أكثر من $ar باسم «$name». اكتب الكود بدل الاسم.', 'More than one $en is named "$name". Write the code instead.');
    }
    _refuse('لا يوجد $ar باسم أو كود «$name»', 'There is no $en "$name"');
  }
}

typedef _UnitOf = ({String id, int factor});

class _Run {
  _Run(this._to, this._actor, this._progress);
  final ExcelImport _to;
  final Actor _actor;
  final void Function(double)? _progress;

  final problems = <ImportProblem>[];
  final notes = <Words>[];
  final counts = <ExcelSheet, ImportCount>{};
  final _rows = <ExcelSheet, List<_Row>>{};
  var _done = 0, _total = 0;

  final _warehouses = _Index(), _suppliers = _Index(), _units = _Index(), _categories = _Index(), _brands = _Index();
  final _products = _Index(), _representatives = _Index(), _customers = _Index(), _routes = _Index(), _trips = _Index();
  final _expenses = _Index();
  final _users = <String>{};
  late List<Warehouse> _allWarehouses;

  DesktopDatabase get _db => _to.db;

  // ---------------------------------------------------------------- Reading

  void read(List<SheetIn> workbook) {
    for (final source in workbook) {
      final name = _loose(source.name);
      final sheet = ExcelSheet.values.where((s) => name == _loose(s.ar) || name == _loose(s.en)).firstOrNull;
      if (sheet == null) {
        if (name != _loose(ExcelImport._guide.ar) && name != _loose(ExcelImport._guide.en) && source.rows.isNotEmpty) {
          notes.add(w('لم نقرأ الورقة «${source.name}» لأن اسمها ليس من أوراق النموذج.',
              'The sheet "${source.name}" was not read: it is not one of the example\'s.'));
        }
        continue;
      }
      if (source.rows.isEmpty) continue;
      final columns = <int, String>{};
      int? example;
      for (final (i, cell) in source.rows.first.cells.indexed) {
        if (cell == null) continue;
        final heading = _loose('$cell');
        if (heading == _loose(ExcelImport._example.ar) || heading == _loose(ExcelImport._example.en)) {
          example = i;
          continue;
        }
        final column = sheet.columns.where((c) => heading == _loose(c.ar) || heading == _loose(c.en) || c.older != null && heading == _loose(c.older!)).firstOrNull;
        if (column == null) {
          notes.add(w('ورقة ${sheet.ar}: لم نقرأ العمود «$cell» لأنه ليس من أعمدة النموذج.',
              '${sheet.en}: the column "$cell" was not read: it is not one of the example\'s.'));
        } else {
          columns[i] = column.key;
        }
      }
      final rows = <_Row>[];
      for (final row in source.rows.skip(1)) {
        final cells = {
          for (final MapEntry(key: i, value: key) in columns.entries)
            if (i < row.cells.length && row.cells[i] != null) key: row.cells[i]!
        };
        if (cells.isEmpty) continue;
        final read = _Row(sheet, row.number, cells);
        final mark = example == null || example >= row.cells.length ? null : row.cells[example];
        if (mark != null &&
            (_loose('$mark') == _loose(ExcelImport._example.ar) || _loose('$mark') == _loose(ExcelImport._example.en))) {
          if (!_isExample(read)) {
            notes.add(w('ورقة ${sheet.ar}، صف ${row.number}: مكتوب في أوله «مثال» فلن يُدخل. امسح الكلمة إن كان من بياناتك.',
                '${sheet.en}, row ${row.number}: marked "Example", so it is not entered. Clear the word if the row is yours.'));
          }
          continue;
        }
        rows.add(read);
      }
      if (rows.isEmpty) continue;
      if (!_actor.may(sheet.permission)) {
        problems.add((sheet: sheet, row: null, why: w('ليس لديك صلاحية لهذه الورقة', 'You are not allowed to enter this sheet')));
        continue;
      }
      final missing = [for (final c in sheet.columns) if (c.required && !columns.containsValue(c.key)) c];
      if (missing.isNotEmpty) {
        problems.add((
          sheet: sheet,
          row: null,
          why: w('أعمدة ناقصة: ${missing.map((c) => c.ar).join('، ')}. استخدم ملف النموذج كما هو.',
              'Missing columns: ${missing.map((c) => c.en).join(', ')}. Use the example file as it is.')
        ));
        continue;
      }
      _rows[sheet] = [...?_rows[sheet], ...rows];
    }
    _total = _rows.values.fold(0, (sum, r) => sum + r.length);
  }

  /// Whether a row marked as an example is still as it was given.
  static bool _isExample(_Row row) {
    for (final arabic in [true, false]) {
      for (final given in excelExamples(row.sheet, arabic)) {
        final same = _Row(row.sheet, 0, given);
        if (row.sheet.columns.every((c) => row.text(c.key) == same.text(c.key))) return true;
      }
    }
    return false;
  }

  // ---------------------------------------------------------------- Entering

  Future<void> enter() async {
    await _learn();
    final steps = <ExcelSheet, Future<void> Function(List<_Row>)>{
      ExcelSheet.warehouses: _enterWarehouses,
      ExcelSheet.suppliers: _enterSuppliers,
      ExcelSheet.products: _enterProducts,
      ExcelSheet.stock: _enterStock,
      ExcelSheet.users: _enterUsers,
      ExcelSheet.representatives: _enterRepresentatives,
      ExcelSheet.customers: _enterCustomers,
      ExcelSheet.routes: _enterRoutes,
      ExcelSheet.trips: _enterTrips,
      ExcelSheet.loads: _enterLoads,
      ExcelSheet.prepared: _enterPrepared,
      ExcelSheet.sales: _enterSales,
      ExcelSheet.receipts: _enterReceipts,
      ExcelSheet.payments: _enterPayments,
      ExcelSheet.adjustments: _enterAdjustments,
      ExcelSheet.count: _enterCount,
    };
    for (final sheet in ExcelSheet.values) {
      if (_rows[sheet] case final rows?) await steps[sheet]!(rows);
    }
    problems.sort((a, b) =>
        a.sheet != b.sheet ? a.sheet.index.compareTo(b.sheet.index) : (a.row ?? 0).compareTo(b.row ?? 0));
  }

  /// What is already recorded, by every name it may be called.
  Future<void> _learn() async {
    _allWarehouses = await _to.inventory.warehouses();
    for (final x in _allWarehouses) {
      _warehouses.add(x.id, [x.code, x.name]);
    }
    for (final x in await _to.inventory.suppliers()) {
      if (x.name == openingStockSupplier) _suppliers.add(x.id, [x.name]);
    }
    for (final x in await _to.catalog.units()) {
      _units.add(x.id, {_key(x.nameAr), _key(x.nameEn), _key(x.symbol)});
    }
    for (final x in await _to.catalog.categories()) {
      _categories.add(x.id, [x.nameAr]);
    }
    for (final x in await _to.catalog.brands()) {
      _brands.add(x.id, [x.nameAr]);
    }
    for (final x in await _to.catalog.products(includeArchived: true)) {
      _products.add(x.id, [x.sku]);
    }
    for (final x in await _to.accounts.representatives()) {
      _representatives.add(x.representative.id, {_key(x.representative.code), _key(x.user.displayName)});
    }
    for (final x in await _db.select(_db.users).get()) {
      _users.add(_key(x.username));
    }
    for (final x in await (_db.select(_db.customers)..where((c) => c.status.isNotValue('archived'))).get()) {
      _customers.add(x.id, {_key(x.code), _key(x.name)});
      _suppliers.add(x.id, {_key(x.code), _key(x.name)});
    }
    for (final x in await _to.distribution.routes()) {
      _routes.add(x.id, [x.name]);
    }
    for (final x in await _to.distribution.trips()) {
      _trips.add(x.trip.id, [x.trip.number]);
    }
    for (final x in await _to.finance.categories()) {
      _expenses.add(x.id, [x.nameAr]);
    }
  }

  void _count(ExcelSheet sheet, {int added = 0, int updated = 0, int skipped = 0}) {
    final now = counts[sheet] ?? (added: 0, updated: 0, skipped: 0);
    counts[sheet] = (added: now.added + added, updated: now.updated + updated, skipped: now.skipped + skipped);
  }

  /// Runs [body] for [row] and keeps what it wrote only when it succeeds.
  /// Returns null after a problem, which is then in the report.
  Future<T?> _try<T extends Object>(_Row row, Future<T> Function() body) async {
    try {
      return await _db.transaction(body);
    } on _Follows {
      return null;
    } on _Problem catch (e) {
      problems.add((sheet: row.sheet, row: row.number, why: e.why));
    } on RecordException catch (e) {
      problems.add((sheet: row.sheet, row: row.number, why: _why(e)));
    } on AccountException catch (e) {
      problems.add((sheet: row.sheet, row: row.number, why: _whyNot(e.error)));
    }
    return null;
  }

  /// [_try] for a sheet whose rows stand alone.
  Future<void> _each(List<_Row> rows, Future<void> Function(_Row row) body) async {
    for (final row in rows) {
      await _try(row, () async {
        await body(row);
        return true;
      });
      _passed(1);
    }
  }

  void _passed(int rows) {
    _done += rows;
    _progress?.call(_total == 0 ? 1 : _done / _total);
  }

  /// Rows of one document, by what they share, in the order they are written.
  static Map<String, List<_Row>> _groups(Iterable<_Row> rows, String? Function(_Row) by) {
    final groups = <String, List<_Row>>{};
    for (final row in rows) {
      (groups[_key(by(row) ?? '')] ??= []).add(row);
    }
    return groups;
  }

  // Finding what a row means

  String _warehouseOf(_Row row, [String key = 'warehouse']) {
    final name = row.text(key);
    if (name != null) return _warehouses.find(name, 'مخزن', 'warehouse');
    if (_allWarehouses.length == 1) return _allWarehouses.single.id;
    if (_allWarehouses.isEmpty) _refuse('سجل مخزنًا أولًا', 'Record a warehouse first');
    row._bad(key, 'لديك أكثر من مخزن، فاكتب اسمه', 'there is more than one, so write which');
  }

  Future<Product> _productOf(_Row row) async {
    final id = _products.find(row.need('sku'), 'منتج', 'product');
    return (_db.select(_db.products)..where((p) => p.id.equals(id))).getSingle();
  }

  Future<_UnitOf> _unitOf(_Row row, String productId) async {
    final units = await _to.catalog.unitsOf(productId);
    final name = row.text('unit');
    if (name == null) return (id: units.first.unit.id, factor: 1);
    final found = units
        .where((u) => [u.kind.nameAr, u.kind.nameEn, u.kind.symbol].any((n) => _key(n) == _key(name)))
        .firstOrNull;
    if (found == null) {
      row._bad('unit', 'هذا المنتج لا يُباع بوحدة «$name». وحداته: ${units.map((u) => u.kind.nameAr).join('، ')}',
          'this product has no unit "$name". It has: ${units.map((u) => u.kind.nameEn).join(', ')}');
    }
    return (id: found.unit.id, factor: found.unit.factor);
  }

  Future<String> _batchOf(_Row row, String warehouseId, Bucket bucket, String productId) async {
    final held = await _to.inventory.batchesIn(warehouseId, bucket, productId);
    final number = row.text('batch');
    if (held.isEmpty) _refuse('لا يوجد رصيد من هذا المنتج في المخزن', 'The warehouse holds none of this product');
    if (number == null) {
      if (held.length == 1) return held.single.id;
      row._bad('batch', 'للمنتج أكثر من تشغيلة: ${held.map((b) => b.batchNo).join('، ')}',
          'there is more than one batch: ${held.map((b) => b.batchNo).join(', ')}');
    }
    final batch = held.where((b) => _key(b.batchNo) == _key(number)).firstOrNull;
    return batch?.id ??
        row._bad('batch', 'لا يوجد رصيد من التشغيلة «$number»', 'the warehouse holds none of batch "$number"');
  }

  Future<String> _named(_Index index, String name, Future<String> Function() create) async {
    if (index.clear(name)) return index.peek(name)!;
    final id = await create();
    // Only once its row succeeds may others use it.
    _fresh.add((index, id, name));
    return id;
  }

  final _fresh = <(_Index, String, String)>[];
  void _settle(bool kept) {
    if (kept) {
      for (final (index, id, name) in _fresh) {
        index.add(id, [name]);
      }
    }
    _fresh.clear();
  }

  // Each sheet

  Future<void> _enterWarehouses(List<_Row> rows) async {
    await _each(rows, (row) async {
      final code = row.need('code'), name = row.need('name');
      if (_warehouses.has(code)) return _count(row.sheet, skipped: 1);
      try {
        final id = await _to.inventory.saveWarehouse(_actor, code: code, name: name, address: row.text('address'));
        _warehouses.add(id, {_key(code), _key(name)});
        _count(row.sheet, added: 1);
      } catch (_) {
        _warehouses
          ..spoil(code)
          ..spoil(name);
        rethrow;
      }
    });
    _allWarehouses = await _to.inventory.warehouses();
  }

  /// Whom goods are bought from is a customer like everyone else. Files made
  /// before that have them on a sheet of their own.
  Future<void> _enterSuppliers(List<_Row> rows) => _each(rows, (row) async {
        final name = row.need('name');
        if (_suppliers.has(name)) return _count(row.sheet, skipped: 1);
        final id = await _to.inventory.saveSupplier(_actor, name: name, phone: row.text('phone'));
        _suppliers.add(id, [name]);
        _customers.add(id, [name]);
        _count(row.sheet, added: 1);
      });

  Future<void> _enterProducts(List<_Row> rows) async {
    for (final group in _groups(rows, (r) => r.text('sku')).values) {
      final row = group.first;
      final id = await _try(row, () => _product(group));
      _settle(id != null);
      if (id == null) {
        _products.spoil(row.text('sku'));
      } else {
        _products.add(id, [row.need('sku')]);
      }
      _passed(group.length);
    }
  }

  Future<String> _product(List<_Row> rows) async {
    final sku = rows.first.need('sku'), id = _products.peek(sku);
    final old = id == null ? null : await (_db.select(_db.products)..where((p) => p.id.equals(id))).getSingle();
    // Written once in any of the product's rows.
    T? first<T extends Object>(T? Function(_Row) read) => rows.map(read).nonNulls.firstOrNull;
    Future<String?> named(_Index index, String key, Future<String> Function(Actor, String) create) async {
      final name = first((r) => r.text(key));
      return name == null ? null : _named(index, name, () => create(_actor, name));
    }

    final units = <String, UnitInput>{
      if (id != null)
        for (final u in await _to.catalog.unitsOf(id))
          u.unit.unitId: UnitInput(
              unitId: u.unit.unitId,
              factor: u.unit.factor,
              barcode: u.unit.barcode,
              salePrice: u.salePrice,
              minSalePrice: u.minSalePrice)
    };
    final written = <String>{};
    for (final row in rows) {
      final name = row.text('unit') ?? (old == null ? row.need('unit') : null);
      final unitId = name == null
          ? old!.baseUnitId
          : await _named(_units, name, () => _to.catalog.saveUnit(_actor, nameAr: name, nameEn: name, symbol: name));
      if (!written.add(unitId)) {
        problems.add((
          sheet: row.sheet,
          row: row.number,
          why: w('نفس الوحدة مكتوبة مرتين للمنتج «$sku»', 'The product "$sku" has this unit twice')
        ));
        throw const _Follows();
      }
      final was = units[unitId];
      final factor = row.whole('factor') ??
          was?.factor ??
          (units.isEmpty ? 1 : row._bad('factor', 'اكتب كم قطعة في هذه الوحدة', 'write how many pieces this unit holds'));
      units[unitId] = UnitInput(
          unitId: unitId,
          factor: factor,
          barcode: row.text('barcode') ?? was?.barcode,
          salePrice: row.hundredths('sale') ?? was?.salePrice,
          minSalePrice: row.hundredths('minimum') ?? was?.minSalePrice);
    }
    final ordered = units.values.toList()..sort((a, b) => a.factor.compareTo(b.factor));
    if (ordered.first.factor != 1) {
      _refuse('أضف صفًا للوحدة الأساسية، وعدد القطع فيها 1', 'Add a row for the base unit, holding 1 piece');
    }
    final expiry = first((r) => r.yes('expiry'));
    final saved = await _to.catalog.saveProduct(
        _actor,
        ProductInput(
          sku: old?.sku ?? sku,
          nameAr: first((r) => r.text('name')) ?? old?.nameAr ?? rows.first.need('name'),
          nameEn: first((r) => r.text('nameEn')) ?? old?.nameEn,
          categoryId: await named(_categories, 'category', _to.catalog.saveCategory) ?? old?.categoryId,
          brandId: await named(_brands, 'brand', _to.catalog.saveBrand) ?? old?.brandId,
          taxRateBp: first((r) => r.hundredths('tax')) ?? old?.taxRateBp ?? 0,
          minStock: first((r) => r.whole('minStock')) ?? old?.minStock ?? 0,
          tracksExpiry: expiry ?? old?.tracksExpiry == 1,
          units: ordered,
        ),
        id: id);
    _count(ExcelSheet.products, added: old == null ? 1 : 0, updated: old == null ? 0 : 1);
    return saved;
  }

  Future<void> _enterStock(List<_Row> rows) async {
    // One receipt for what came from one supplier into one warehouse.
    for (final group in _groups(rows, (r) => '${r.text('warehouse')}\n${r.text('supplier')}').values) {
      final lines = <ReceiptLine>[];
      for (final row in group) {
        final line = await _try(row, () async {
          _warehouseOf(row);
          final product = await _productOf(row), unit = await _unitOf(row, product.id);
          final quantity = toBaseQuantity(row.quantity('quantity'), unit.factor);
          final cost = row.hundredths('cost') ?? row._bad('cost', 'خانة مطلوبة', 'this is required');
          final batch = row.text('batch'), expiry = row.date('expiry');
          if (product.tracksExpiry == 1 && (batch == null || expiry == null)) {
            _refuse('هذا المنتج له تاريخ صلاحية: اكتب رقم التشغيلة وتاريخ الصلاحية',
                'This product expires: write its batch and expiry date');
          }
          return ReceiptLine(
              productId: product.id,
              quantity: quantity,
              unitCost: divideRounded(cost * 10000, unit.factor),
              batchNo: batch,
              expiryDate: expiry);
        });
        if (line == null) {
          _products.spoil(row.text('sku'));
        } else {
          lines.add(line);
        }
        _passed(1);
      }
      if (lines.isEmpty) continue;
      final row = group.first;
      final kept = await _try(row, () async {
        final supplier = row.text('supplier') ?? openingStockSupplier;
        await _to.inventory.receive(_actor,
            warehouseId: _warehouseOf(row),
            supplierId: await _named(_suppliers, supplier, () async {
              final id = await _to.inventory.saveSupplier(_actor, name: supplier);
              if (supplier != openingStockSupplier) _customers.add(id, [supplier]);
              return id;
            }),
            lines: lines);
        return true;
      });
      _settle(kept != null);
      if (kept != null) _count(row.sheet, added: lines.length);
    }
  }

  Future<void> _enterUsers(List<_Row> rows) => _each(rows, (row) async {
        final username = row.need('username'), name = row.need('name');
        if (_users.contains(_key(username))) return _count(row.sheet, skipped: 1);
        await _to.accounts.createUser(_actor,
            username: username,
            displayName: name,
            password: row.need('password'),
            role: Role.parse(row.choice('role') ?? row.need('role')));
        _users.add(_key(username));
        _count(row.sheet, added: 1);
      });

  Future<void> _enterRepresentatives(List<_Row> rows) async {
    for (final row in rows) {
      final saved = await _try(row, () async {
        final code = row.need('code').toUpperCase();
        final old =
            await (_db.select(_db.representatives)..where((r) => r.code.equals(code))).getSingleOrNull();
        final id = old?.id ??
            await _to.accounts.createRepresentative(_actor,
                username: row.need('username'), displayName: row.need('name'), password: row.need('password'), code: code);
        await _to.customers.setRepresentativeTerms(_actor, id,
            warehouseId: row.text('warehouse') == null ? old?.warehouseId : _warehouseOf(row),
            maxDiscountBp: row.hundredths('discount') ?? old?.maxDiscountBp ?? 0,
            mayOverridePrice: row.yes('override') ?? old?.mayOverridePrice == 1,
            maySellOnCredit: row.yes('credit') ?? old?.maySellOnCredit == 1,
            salesTarget: row.hundredths('salesTarget') ?? old?.salesTarget,
            collectionTarget: row.hundredths('collectionTarget') ?? old?.collectionTarget);
        return (id: id, created: old == null);
      });
      if (saved == null) {
        _representatives
          ..spoil(row.text('code'))
          ..spoil(row.text('name'));
      } else {
        if (saved.created) _representatives.add(saved.id, {_key(row.need('code')), _key(row.need('name'))});
        _count(row.sheet, added: saved.created ? 1 : 0, updated: saved.created ? 0 : 1);
      }
      _passed(1);
    }
  }

  Future<void> _enterCustomers(List<_Row> rows) async {
    final named = <String>{};
    for (final row in rows) {
      final saved = await _try(row, () async {
        final code = row.text('code');
        var id = code == null ? null : _customers.peek(code);
        if (code == null) {
          final name = row.need('name');
          // Two shops by one name are told apart by their codes, not merged.
          if (!named.add(_key(name)) || (_customers.has(name) && !_customers.clear(name))) {
            _refuse('الاسم «$name» مكرر. اكتب لكل عميل كودًا ليُفرق بينهما.',
                'The name "$name" is repeated. Give each customer a code to tell them apart.');
          }
          id = _customers.peek(name);
        }
        final old = id == null ? null : await (_db.select(_db.customers)..where((c) => c.id.equals(id!))).getSingle();
        final place = id == null
            ? null
            : await (_db.select(_db.customerAddresses)
                  ..where((a) => a.customerId.equals(id!) & a.isPrimary.equals(1)))
                .getSingleOrNull();
        final representative = row.text('representative');
        final customerId = await _to.customers.save(
            _actor,
            CustomerInput(
              code: code,
              name: row.text('name') ?? old?.name ?? row.need('name'),
              category: row.text('category') ?? old?.category,
              phone: row.text('phone') ?? old?.phone,
              phone2: row.text('phone2') ?? old?.phone2,
              address: row.text('address') ?? place?.address,
              latitude: row.degrees('latitude', 90) ?? place?.latitude,
              longitude: row.degrees('longitude', 180) ?? place?.longitude,
              representativeId: representative == null
                  ? old?.representativeId
                  : _representatives.find(representative, 'مندوب', 'representative'),
              creditLimit: row.hundredths('credit') ?? old?.creditLimit ?? 0,
            ),
            id: id);
        final opening = row.hundredths('opening', signed: true) ?? 0;
        if (opening != 0) {
          final recorded = await (_db.select(_db.customerAccountTransactions)
                ..where((t) => t.customerId.equals(customerId) & t.type.equals('opening')))
              .getSingleOrNull();
          if (recorded != null && recorded.amount != opening) {
            row._bad('opening', 'مسجل له من قبل ${formatMoney(recorded.amount)} ولا يمكن تغييره',
                '${formatMoney(recorded.amount)} is already recorded and cannot change');
          }
          if (recorded == null) await _to.customers.setOpeningBalance(_actor, customerId, opening);
        }
        return (id: customerId, created: old == null);
      });
      if (saved == null) {
        _customers
          ..spoil(row.text('code'))
          ..spoil(row.text('name'));
      } else {
        for (final index in [_customers, _suppliers]) {
          index.add(saved.id, [row.text('code'), row.text('name')].whereType<String>().map(_key).toSet());
        }
        _count(row.sheet, added: saved.created ? 1 : 0, updated: saved.created ? 0 : 1);
      }
      _passed(1);
    }
  }

  Future<void> _enterRoutes(List<_Row> rows) async {
    for (final group in _groups(rows, (r) => r.text('route')).values) {
      final stops = <(int, String)>[];
      for (final row in group) {
        final stop = await _try(row, () async {
          row.need('route');
          final customer = _customers.find(row.need('customer'), 'عميل', 'customer');
          if (stops.any((s) => s.$2 == customer)) {
            _refuse('العميل مكتوب مرتين على نفس الخط', 'The customer is on the route twice');
          }
          return (row.whole('order') ?? 1 << 30, customer);
        });
        if (stop != null) stops.add(stop);
        _passed(1);
      }
      final row = group.first, name = row.text('route');
      if (stops.length < group.length || name == null) {
        _routes.spoil(name);
        continue;
      }
      final written = stops.indexed.toList()
        ..sort((a, b) => a.$2.$1 != b.$2.$1 ? a.$2.$1.compareTo(b.$2.$1) : a.$1.compareTo(b.$1));
      final ids = [for (final (_, (_, id)) in written) id];
      final old = _routes.peek(name);
      final id = await _try(row, () async {
        // A route already there keeps its customers, and takes these after them.
        final now = old == null ? const <Customer>[] : await _to.distribution.routeCustomers(old);
        return _to.distribution.saveRoute(_actor,
            id: old, name: name, customerIds: {for (final c in now) c.id, ...ids}.toList());
      });
      if (id == null) {
        _routes.spoil(name);
      } else {
        _routes.add(id, [name]);
        _count(row.sheet, added: old == null ? 1 : 0, updated: old == null ? 0 : 1);
      }
    }
  }

  Future<void> _enterTrips(List<_Row> rows) async {
    final written = <String>{};
    for (final row in rows) {
      final id = await _try(row, () async {
        final ref = row.need('ref');
        if (!written.add(_key(ref)) || _trips.has(ref)) {
          row._bad('ref', '«$ref» مكتوب لرحلة أخرى', '"$ref" is already another trip');
        }
        final route = row.text('route');
        return _to.distribution.createTrip(_actor,
            representativeId: _representatives.find(row.need('representative'), 'مندوب', 'representative'),
            warehouseId: _warehouseOf(row),
            date: row.date('date') ?? row.need('date'),
            routeId: route == null ? null : _routes.find(route, 'خط سير', 'route'));
      });
      if (id == null) {
        _trips.spoil(row.text('ref'));
      } else {
        _trips.add(id, [row.need('ref')]);
        _count(row.sheet, added: 1);
      }
      _passed(1);
    }
  }

  String _tripOf(_Row row) => _trips.find(row.need('trip'), 'رحلة', 'trip');

  Never _short(String warehouseId, int available, int factor) {
    final left = available ~/ factor;
    _refuse('الكمية لا تكفي. المتاح في المخزن $left من هذه الوحدة',
        'Not enough stock. The warehouse can give $left of this unit');
  }

  Future<int> _available(String warehouseId, String productId) async =>
      (await _to.inventory.available(warehouseId, productId)).fold<int>(0, (sum, b) => sum + b.available);

  Future<void> _enterLoads(List<_Row> rows) => _each(rows, (row) async {
        final tripId = _tripOf(row), product = await _productOf(row), unit = await _unitOf(row, product.id);
        final trip = (await _to.distribution.trips(id: tripId)).single.trip;
        final quantity = toBaseQuantity(row.quantity('quantity'), unit.factor);
        final available = await _available(trip.warehouseId, product.id);
        if (available < quantity) _short(trip.warehouseId, available, unit.factor);
        // On top of what the load already has.
        final order = await _to.distribution.openOrder(tripId);
        final has = order == null
            ? 0
            : (await _to.distribution.lines(order.id)).where((l) => l.productId == product.id).fold(0, (s, l) => s + l.requested);
        await _to.distribution.requestLoad(_actor, tripId: tripId, productId: product.id, quantity: has + quantity);
        _count(row.sheet, added: 1);
      });

  /// The items of an invoice written over several rows. Null when one of them
  /// is refused.
  Future<List<OfficeLineInput>?> _lines(List<_Row> rows, Future<String> Function(_Row) warehouseOf) async {
    final lines = <OfficeLineInput>[];
    final taken = <String, int>{};
    for (final row in rows) {
      final line = await _try(row, () async {
        row.need('ref');
        for (final shared in const ['trip', 'customer', 'warehouse']) {
          if (!row.sheet.columns.any((c) => c.key == shared)) continue;
          final own = row.text(shared), its = rows.first.text(shared);
          if (own != null && its != null && _key(own) != _key(its)) {
            row._bad(shared, 'مختلف عن أول صف في نفس الفاتورة', 'differs from the first row of this invoice');
          }
        }
        final warehouse = await warehouseOf(rows.first);
        final product = await _productOf(row), unit = await _unitOf(row, product.id);
        final quantity = row.quantity('quantity'), base = toBaseQuantity(quantity, unit.factor);
        final available = await _available(warehouse, product.id) - (taken[product.id] ?? 0);
        if (available < base) _short(warehouse, available, unit.factor);
        taken[product.id] = (taken[product.id] ?? 0) + base;
        return OfficeLineInput(
            productUnitId: unit.id,
            quantity: quantity,
            price: row.hundredths('price'),
            discount: row.hundredths('discount') ?? 0);
      });
      if (line != null) lines.add(line);
      _passed(1);
    }
    return lines.length < rows.length ? null : lines;
  }

  Future<void> _enterPrepared(List<_Row> rows) async {
    for (final group in _groups(rows, (r) => r.text('ref')).values) {
      final row = group.first;
      final lines = await _lines(
          group, (first) async => (await _to.distribution.trips(id: _tripOf(first))).single.trip.warehouseId);
      if (lines == null) continue;
      final saved = await _try(
          row,
          () => _to.officeInvoices.save(_actor,
              tripId: _tripOf(row),
              customerId: _customers.find(row.need('customer'), 'عميل', 'customer'),
              lines: lines,
              note: group.map((r) => r.text('note')).nonNulls.firstOrNull));
      if (saved != null) _count(row.sheet, added: 1);
    }
  }

  Future<void> _enterSales(List<_Row> rows) async {
    for (final group in _groups(rows, (r) => r.text('ref')).values) {
      final row = group.first;
      final lines = await _lines(group, (first) async => _warehouseOf(first));
      if (lines == null) continue;
      final saved = await _try(row, () {
        // The payment is written once, in any of the invoice's rows.
        final payer = group.where((r) => r.text('paid') != null).firstOrNull ?? row;
        final full = const {'كامل', 'full'}.any((o) => _loose(o) == _loose(payer.text('paid') ?? ''));
        return _to.officeInvoices.sell(_actor,
            warehouseId: _warehouseOf(row),
            customerId: _customers.find(row.need('customer'), 'عميل', 'customer'),
            lines: lines,
            paid: full ? null : payer.hundredths('paid') ?? 0,
            method: payer.choice('method') ?? 'cash',
            reference: payer.text('reference'));
      });
      if (saved != null) _count(row.sheet, added: 1);
    }
  }

  Future<void> _enterReceipts(List<_Row> rows) => _each(rows, (row) async {
        await _to.finance.receive(_actor,
            customerId: _customers.find(row.need('customer'), 'عميل', 'customer'),
            amount: row.hundredths('amount') ?? row._bad('amount', 'خانة مطلوبة', 'this is required'),
            method: row.choice('method') ?? 'cash',
            reference: row.text('reference'));
        _count(row.sheet, added: 1);
      });

  Future<void> _enterPayments(List<_Row> rows) async {
    for (final row in rows) {
      final saved = await _try(row, () async {
        final category = row.need('category');
        return _to.finance.pay(_actor,
            categoryId: await _named(_expenses, category, () => _to.finance.saveCategory(_actor, category)),
            amount: row.hundredths('amount') ?? row._bad('amount', 'خانة مطلوبة', 'this is required'),
            description: row.text('note'));
      });
      _settle(saved != null);
      if (saved != null) _count(row.sheet, added: 1);
      _passed(1);
    }
  }

  Future<void> _enterAdjustments(List<_Row> rows) => _each(rows, (row) async {
        final kind = row.choice('kind') ?? row.need('kind');
        final warehouse = _warehouseOf(row), product = await _productOf(row), unit = await _unitOf(row, product.id);
        final quantity = toBaseQuantity(row.quantity('quantity'), unit.factor);
        if (kind == 'transfer') {
          row.need('to');
          await _to.inventory.transfer(_actor,
              fromWarehouseId: warehouse,
              toWarehouseId: _warehouseOf(row, 'to'),
              productId: product.id,
              quantity: quantity);
        } else {
          final from = Bucket.values.byName(row.choice('from_state') ?? 'sellable');
          final batch = await _batchOf(row, warehouse, from, product.id), reason = row.need('reason');
          if (kind == 'write_off') {
            await _to.inventory.writeOff(_actor,
                warehouseId: warehouse,
                productId: product.id,
                batchId: batch,
                bucket: from,
                quantity: quantity,
                reason: reason);
          } else {
            await _to.inventory.reclassify(_actor,
                warehouseId: warehouse,
                productId: product.id,
                batchId: batch,
                from: from,
                to: Bucket.values.byName(row.choice('to_state') ?? row.need('to_state')),
                quantity: quantity,
                reason: reason);
          }
        }
        _count(row.sheet, added: 1);
      });

  Future<void> _enterCount(List<_Row> rows) async {
    for (final group in _groups(rows, (r) => r.text('warehouse')).values) {
      final counted = <(String, String), int>{};
      var refused = false;
      for (final row in group) {
        final line = await _try(row, () async {
          final warehouse = _warehouseOf(row), product = await _productOf(row), unit = await _unitOf(row, product.id);
          return (
            (product.id, await _batchOf(row, warehouse, Bucket.sellable, product.id)),
            toBaseQuantity(row.quantity('quantity', zero: true), unit.factor)
          );
        });
        // Counted as cartons in one row and pieces in another.
        if (line == null) {
          refused = true;
        } else {
          counted[line.$1] = (counted[line.$1] ?? 0) + line.$2;
        }
        _passed(1);
      }
      if (refused) continue;
      final kept = await _try(group.first, () async {
        final id = await _to.inventory.openCount(_actor, _warehouseOf(group.first));
        await _to.inventory.postCount(_actor, id, {
          for (final l in await _to.inventory.countLines(id))
            l.item.id: counted[(l.item.productId, l.item.batchId)] ?? l.item.expectedQty
        });
        return true;
      });
      if (kept != null) _count(group.first.sheet, added: group.length);
    }
  }

  // ---------------------------------------------------------------- Words

  static Words _whyNot(AccountError error) => switch (error) {
        AccountError.usernameTaken => w('اسم المستخدم مأخوذ', 'The username is taken'),
        AccountError.codeTaken => w('كود المندوب مأخوذ', 'The representative code is taken'),
        AccountError.weakPassword => w('كلمة المرور أقل من 8 حروف', 'The password is shorter than 8 letters'),
        _ => w('كود المندوب حروف إنجليزية وأرقام فقط، حتى 8', 'The code is up to 8 English letters and digits'),
      };

  static Words _why(RecordException e) => switch ((e.error, e.field)) {
        (_, 'barcode') => w('الباركود مستخدم لمنتج آخر', 'The barcode belongs to another product'),
        (RecordError.inUse, 'units') => w('لا تتغير الوحدة الأساسية لمنتج مسجل', 'The base unit of a recorded product cannot change'),
        (RecordError.inUse, 'factor') =>
          w('لا يتغير عدد القطع في الوحدة بعد وجود حركة على المنتج', 'The pieces in a unit cannot change once the product has moved'),
        (RecordError.invalid, 'factor') => w('عدد القطع في الوحدة غير صحيح', 'The pieces in the unit are not valid'),
        (RecordError.invalid, 'code') =>
          w('لا يوجد عميل بهذا الكود. أكواد CUS يعطيها البرنامج: اترك الخانة فارغة.', 'No customer has this code. CUS codes are given by the system: leave it empty.'),
        (RecordError.invalid, 'expiry') =>
          w('التشغيلة مسجلة من قبل بتاريخ صلاحية آخر', 'The batch is already recorded with another expiry date'),
        (RecordError.invalid, 'discount') => w('الخصم أكبر من 100%', 'The discount is above 100%'),
        (RecordError.required, 'price') => w('المنتج ليس له سعر بيع، فاكتب السعر', 'The product has no sale price, so write one'),
        (_, 'minimum') => w('السعر بعد الخصم أقل من أقل سعر بيع', 'The price after discount is below the minimum'),
        (_, 'credit_limit') => w('الباقي يتجاوز حد ائتمان العميل', 'The rest is over the customer\'s credit limit'),
        (_, 'paid') => w('المدفوع أكبر من إجمالي الفاتورة', 'More was paid than the invoice comes to'),
        (_, 'reference') => w('اكتب رقم التحويل البنكي', 'Write the bank transfer\'s number'),
        (_, 'balance') => w('رصيد الخزنة لا يكفي لهذا المبلغ', 'The cashbox does not hold that much'),
        (_, 'customer') => w('العميل غير مفعّل', 'The customer is not active'),
        (_, 'product') => w('المنتج مؤرشف', 'The product is archived'),
        (RecordError.inUse, 'trip') => w('الرحلة انتهت ولا تقبل إضافة', 'The trip is over and takes nothing more'),
        (RecordError.inUse, 'representative') =>
          w('المندوب على رحلة أخرى لم تنته', 'The representative is on another trip'),
        (RecordError.invalid, 'warehouse') => w('المخزنان متماثلان', 'Both warehouses are the same'),
        (RecordError.invalid, 'bucket') => w('الحالة الجديدة هي نفس الحالة الآن', 'The new state is the present one'),
        (RecordError.inUse, 'count') => w('يوجد جرد مفتوح لهذا المخزن', 'A count is already open for this warehouse'),
        (RecordError.insufficientStock, 'whole_units') =>
          w('لا توجد وحدات كاملة كافية في تشغيلة واحدة. اكتبها بالوحدة الأصغر.', 'No batch holds enough whole units; write it in the smaller unit'),
        (RecordError.insufficientStock, _) => w('الكمية المتاحة لا تكفي', 'Not enough stock'),
        (RecordError.duplicate, _) => w('القيمة مستخدمة بالفعل', 'That value is already used'),
        (RecordError.required, _) => w('بيانات ناقصة', 'Something required is missing'),
        _ => w('قيمة غير صحيحة', 'A value is not valid'),
      };
}
