import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:test/test.dart';

void main() {
  useBundledSqlite();
  late DesktopDatabase db;
  late Reports reports;
  late Actor owner;

  setUp(() async {
    db = DesktopDatabase(NativeDatabase.memory());
    final audit = AuditTrail(db);
    final catalog = Catalog(db, audit);
    final inventory = Inventory(db, audit, catalog);
    reports = Reports(db);
    owner = await Accounts(db, audit, hasher: const PasswordHasher(memoryKiB: 1024, iterations: 1))
        .createOwner(username: 'boss', displayName: 'Boss', password: 'correct horse');
    final piece = await catalog.saveUnit(owner, nameAr: 'قطعة', nameEn: 'Piece', symbol: 'pc');
    final warehouse = await inventory.saveWarehouse(owner, code: 'main', name: 'الرئيسي');
    final supplier = await inventory.saveSupplier(owner, name: 'المورد');
    final tea = await catalog.saveProduct(owner,
        ProductInput(sku: 'TEA', nameAr: 'شاي <&>', units: [UnitInput(unitId: piece, factor: 1)]));
    await inventory.receive(owner,
        warehouseId: warehouse,
        supplierId: supplier,
        lines: [ReceiptLine(productId: tea, quantity: 100, unitCost: 500 * 10000)]);
    await CustomerBook(db, audit).save(owner, const CustomerInput(name: 'محل'));
  });
  tearDown(() => db.close());

  test('every report runs and has one cell for each column', () async {
    for (final kind in ReportKind.values) {
      final report = await reports.run(owner, kind);
      for (final row in report.rows) {
        expect(row.length, report.columns.length, reason: kind.name);
      }
    }
  });

  test('inventory adds up to what was received, at its cost', () async {
    final report = await reports.run(owner, ReportKind.inventory);
    expect(report.rows.single, ['الرئيسي', 'TEA', 'شاي <&>', 'sellable', 100, 0, 50000]);
    expect(report.totals, [null, null, null, null, 100, 0, 50000]);
  });

  test('a period that has nothing in it is empty', () async {
    final report = await reports.run(owner, ReportKind.movements,
        from: DateTime(2000), to: DateTime(2000, 1, 2));
    expect(report.rows, isEmpty);
    expect(report.totals, isNull);
  });

  test('profit is for those who handle money', () async {
    Actor as(Role role) => Actor(userId: owner.userId, role: role, displayName: 'x');
    await expectLater(reports.run(as(Role.storekeeper), ReportKind.profit), throwsA(isA<AccessDenied>()));
    await reports.run(as(Role.accountant), ReportKind.profit);
    await reports.run(as(Role.storekeeper), ReportKind.inventory);
    // What stock is worth is what it cost: someone who may only count it is not told.
    final counter = Actor(
        userId: owner.userId, displayName: 'x', role: Role.seller, chosen: const {Permission.stockView});
    final full = await reports.run(owner, ReportKind.inventory), short = await reports.run(counter, ReportKind.inventory);
    expect(full.columns.last.en, 'Value');
    expect(short.columns.last.en, 'Reserved');
    expect(short.rows.map((r) => r.length).toSet(), {short.columns.length});
    await expectLater(reports.run(counter, ReportKind.sales), throwsA(isA<AccessDenied>()));
  });

  test('notices follow their causes and the reader\'s job', () async {
    final notices = Notices(db);
    Actor as(Role role) => Actor(userId: owner.userId, role: role, displayName: 'x');
    expect((await notices.load(owner)).map((n) => n.kind), [NoticeKind.noBackup]);
    await db.customStatement('UPDATE products SET min_stock = 500');
    expect((await notices.load(as(Role.storekeeper))).map((n) => n.kind), [NoticeKind.lowStock]);
    expect(await notices.load(as(Role.accountant)), isEmpty);
  });

  test('the Excel file is a workbook with numbers as numbers and text escaped', () async {
    final bytes = reportXlsx(await reports.run(owner, ReportKind.inventory), arabic: true);
    final files = ZipDecoder().decodeBytes(bytes);
    String read(String name) => utf8.decode(files.findFile(name)!.content as List<int>);
    final sheet = read('xl/worksheets/sheet1.xml');
    expect(sheet, contains('rightToLeft="1"'));
    expect(sheet, contains('شاي &lt;&amp;&gt;'));
    expect(sheet, contains('<v>500.0</v>'));
    expect(read('xl/workbook.xml'), contains('المخزون'));
    expect(files.findFile('[Content_Types].xml'), isNotNull);
  });
}
