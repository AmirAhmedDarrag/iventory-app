import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_data/src/excel_sheets.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:test/test.dart';

void main() {
  late DesktopDatabase db;
  late Accounts accounts;
  late Catalog catalog;
  late Inventory inventory;
  late CustomerBook customers;
  late Finance finance;
  late Distribution distribution;
  late OfficeInvoices office;
  late ExcelImport excel;
  late Actor owner;

  setUp(() async {
    db = DesktopDatabase(NativeDatabase.memory())..licensed = true;
    final audit = AuditTrail(db);
    accounts = Accounts(db, audit);
    catalog = Catalog(db, audit);
    inventory = Inventory(db, audit, catalog);
    customers = CustomerBook(db, audit);
    finance = Finance(db, audit);
    distribution = Distribution(db, audit, inventory);
    office = OfficeInvoices(db, audit, distribution: distribution, finance: finance);
    excel = ExcelImport(accounts: accounts, catalog: catalog, customers: customers, officeInvoices: office);
    owner = await accounts.createOwner(username: 'owner', displayName: 'Owner', password: 'password-1');
  });
  tearDown(() => db.close());

  /// A workbook with these rows under the example's headings.
  Uint8List file(Map<ExcelSheet, List<Map<String, Object?>>> sheets, {bool arabic = true, Set<String> without = const {}}) =>
      Uint8List.fromList(writeWorkbook(rightToLeft: arabic, [
        for (final MapEntry(key: sheet, value: rows) in sheets.entries)
          SheetOut(sheet.label(arabic), columns: const [], rows: [
            [
              (value: arabic ? 'مثال' : 'Example', look: Look.plain),
              for (final c in sheet.columns)
                if (!without.contains(c.key)) (value: c.heading(arabic), look: Look.plain)
            ],
            for (final row in rows)
              [
                (value: row['example'], look: Look.plain),
                for (final c in sheet.columns)
                  if (!without.contains(c.key))
                    (value: row[c.key], look: row[c.key] is DateTime ? Look.date : Look.plain)
              ],
          ])
      ]));
  List<String> why(ImportReport r) => [for (final p in r.problems) '${p.sheet.name} ${p.row}: ${p.why.en}'];

  test('a workbook reads back what was written, dates and text included', () {
    final day = DateTime.utc(2027, 6, 30);
    final read = readWorkbook(writeWorkbook(rightToLeft: true, [
      SheetOut('أ & ب', columns: const [], rows: [
        [(value: 'نص <1>', look: Look.plain), (value: null, look: Look.plain), (value: 12.5, look: Look.money)],
        [],
        [(value: day, look: Look.date), (value: '0100', look: Look.text)],
      ]),
      const SheetOut('two', columns: [], rows: []),
    ]));
    expect(read.map((s) => s.name), ['أ & ب', 'two']);
    expect(read.first.rows.map((r) => r.number), [1, 3]);
    expect(read.first.rows.first.cells, ['نص <1>', null, 12.5]);
    expect(read.first.rows.last.cells, [day, '0100']);
    expect(() => readWorkbook([1, 2, 3, 4, 5]), throwsFormatException);
    expect(() => readWorkbook([0x50, 0x4B, 3, 4, 5, 6]), throwsFormatException);
  });

  for (final arabic in [true, false]) {
    test('the example, its marks cleared, is entered whole (${arabic ? 'Arabic' : 'English'})', () async {
      // As given, there is nothing in it to enter.
      final given = Uint8List.fromList(ExcelImport.template(ExcelSheet.values, arabic: arabic));
      final untouched = await excel.check(owner, given);
      expect((untouched.isEmpty, untouched.problems.length, untouched.notes.length), (true, 0, 0));

      final filled = file(arabic: arabic, {
        for (final s in ExcelSheet.values) s: excelExamples(s, arabic),
      });
      final report = await excel.check(owner, filled);
      expect(why(report), isEmpty);
      expect(report.ready, isTrue);
      expect(report.counts.keys.toSet(), ExcelSheet.values.toSet());
      // Checking leaves nothing behind.
      expect(await catalog.products(), isEmpty);
      expect(await db.customSelect('SELECT * FROM document_sequences').get(), isEmpty);

      final steps = <double>[];
      final entered = await excel.enter(owner, filled, progress: steps.add);
      expect(entered.problems, isEmpty);
      expect(entered.importedBefore, isNull);
      expect(steps.last, 1);

      final tea = (await catalog.products(search: 'TEA250')).single;
      expect((tea.taxRateBp, tea.minStock), (1400, 48));
      expect((await catalog.unitsOf(tea.id)).map((u) => (u.unit.factor, u.salePrice, u.minSalePrice, u.unit.barcode)),
          [(1, 3250, 3000, '6220000000017'), (12, 37500, 35000, '6220000000024')]);
      final warehouses = await inventory.warehouses();
      final main = warehouses.firstWhere((w) => w.code == 'MAIN').id;
      // 40 cartons in, 10 pieces sold, 3 cartons to the branch; the load only holds them.
      final held = (await inventory.stock(main)).where((r) => r.sku == 'TEA250').fold(0, (s, r) => s + r.quantity);
      expect(held, 480 - 10 - 36);
      expect(await inventory.averageCost(main, tea.id), 30000 * 10000 ~/ 12);
      final milk = (await inventory.stock(main)).where((r) => r.sku == 'MILK1');
      expect(milk.map((r) => (r.bucket, r.quantity, r.expiryDate)).toSet(),
          {(Bucket.sellable, 97, '2027-06-30'), (Bucket.damaged, 2, '2027-06-30')});

      final book = await customers.list();
      final shop = book.firstWhere((c) => c.customer.code == 'C-101');
      expect(shop.balance, 75000 - 25000);
      expect(book.last.customer.code.startsWith('CUS-') || book.first.customer.code.startsWith('CUS-'), isTrue);
      final trip = (await distribution.trips()).single;
      expect(trip.trip.scheduledDate, '2027-01-15');
      final load = await distribution.lines((await distribution.openOrder(trip.trip.id))!.id);
      expect(load.map((l) => l.requested).toSet(), {7 * 12, 24 + 6});
      expect((await office.ofTrip(trip.trip.id)).single.items, hasLength(2));
      // 10 x 32.50 and 14% tax, then the receipt, less the fuel.
      expect(await finance.balance(Finance.mainBoxId), 37050 + 25000 - 10000);
      expect((await accounts.signIn('mona', 'change-me-1')).actor!.role, Role.accountant);

      // The same file again is recognised.
      expect((await excel.check(owner, filled)).importedBefore, isNotNull);
      expect(await audit(db), isNull);
    });
  }

  test('one bad row keeps everything out, and every bad row is told once, with its number', () async {
    final report = await excel.enter(
        owner,
        file({
          ExcelSheet.warehouses: [
            {'code': 'M', 'name': 'الرئيسي'}
          ],
          ExcelSheet.products: [
            {'sku': 'A', 'name': 'أ', 'unit': 'قطعة', 'sale': '12,50', 'barcode': 1.0},
            {'sku': 'B', 'name': 'ب', 'unit': 'قطعة', 'sale': 'غالي'},
            {'sku': 'C', 'name': 'ج', 'unit': 'قطعة', 'barcode': '1'},
            {'sku': 'D', 'unit': 'قطعة'},
            {'sku': 'E', 'name': 'هـ', 'unit': 'كرتونة', 'factor': 12},
            {'sku': 'F', 'name': 'و', 'unit': 'قطعة', 'expiry': 'ربما'},
          ],
          ExcelSheet.stock: [
            {'sku': 'A', 'quantity': 5, 'cost': 10, 'expiry': '31/02/2027'},
            // B was already told about.
            {'sku': 'B', 'quantity': 5, 'cost': 10},
            {'sku': 'Z', 'quantity': 5, 'cost': 10},
          ],
          ExcelSheet.customers: [
            {'name': 'محل'},
            {'name': 'محل'},
          ],
        }));
    expect(why(report), [
      contains('products 3: Sale price: "غالي" is not a valid number'),
      contains('products 4: The barcode belongs to another product'),
      contains('products 5: Product name: this is required'),
      contains('products 6: Add a row for the base unit'),
      contains('products 7: Has expiry: "ربما" is not one of: Yes, No'),
      contains('stock 2: Expiry date: "31/02/2027" is not a date'),
      contains('stock 4: There is no product "Z"'),
      contains('customers 3: The name "محل" is repeated'),
    ]);
    expect(report.ready, isFalse);
    expect(await catalog.products(), isEmpty);
    expect(await inventory.warehouses(), isEmpty);
  });

  test('what is recorded is updated, and an empty cell leaves what is there', () async {
    await excel.enter(
        owner,
        file({
          ExcelSheet.products: [
            {'sku': 'A', 'name': 'أ', 'category': 'قسم', 'unit': 'قطعة', 'sale': 10, 'tax': 14},
            {'sku': 'A', 'unit': 'علبة', 'factor': 6, 'sale': 55},
          ],
          ExcelSheet.customers: [
            {'code': 'X1', 'name': 'محل', 'phone': '0100', 'address': 'القاهرة', 'credit': 500, 'opening': -20},
          ],
        }));
    final report = await excel.enter(
        owner,
        file({
          ExcelSheet.products: [
            {'sku': 'a', 'sale': 11},
          ],
          ExcelSheet.customers: [
            {'code': 'X1', 'credit': 900, 'opening': -20},
          ],
        }));
    expect(why(report), isEmpty);
    expect(report.counts[ExcelSheet.products], (added: 0, updated: 1, skipped: 0));
    final product = (await catalog.products()).single;
    expect((product.sku, product.nameAr, product.taxRateBp, product.categoryId != null), ('A', 'أ', 1400, true));
    expect((await catalog.unitsOf(product.id)).map((u) => u.salePrice), [1100, 5500]);
    final shop = (await customers.list()).single;
    expect((shop.customer.name, shop.customer.phone, shop.address, shop.customer.creditLimit, shop.balance),
        ('محل', '0100', 'القاهرة', 90000, -2000));
  });

  test('sheets one may not enter, strange sheets and rows left as examples are told', () async {
    final keeper = Actor(userId: owner.userId, role: Role.storekeeper, displayName: 'x');
    expect(ExcelImport.sheetsFor(Role.storekeeper), isNot(contains(ExcelSheet.sales)));
    final refused = await excel.check(keeper, file({
      ExcelSheet.suppliers: [
        {'name': 'مورد'}
      ],
      ExcelSheet.receipts: [
        {'customer': 'x', 'amount': 1}
      ],
    }));
    expect(why(refused), ['receipts null: You are not allowed to enter this sheet']);

    final marked = await excel.check(owner, file({
      ExcelSheet.suppliers: [
        {'example': 'مثال', 'name': 'مورد جديد'},
        {'name': 'آخر'},
      ],
    }));
    expect(marked.counts[ExcelSheet.suppliers]!.added, 1);
    expect(marked.notes.single.en, contains('row 2'));

    final short = await excel.check(owner, file({
      ExcelSheet.receipts: [
        {'customer': 'x'}
      ],
    }, without: {'amount'}));
    expect(why(short).single, contains('Missing columns: Amount'));
    await expectLater(excel.check(owner, Uint8List(10)), throwsFormatException);
    db.licensed = false;
    await expectLater(excel.check(owner, Uint8List(10)), throwsA(isA<LicenseBlocked>()));
  });

  test('goods are not promised twice across the rows of one file', () async {
    final report = await excel.check(owner, file({
      ExcelSheet.warehouses: [
        {'code': 'M', 'name': 'الرئيسي'}
      ],
      ExcelSheet.products: [
        {'sku': 'A', 'name': 'أ', 'unit': 'قطعة', 'sale': 10},
      ],
      ExcelSheet.stock: [
        {'sku': 'A', 'quantity': 10, 'cost': 5},
      ],
      ExcelSheet.customers: [
        {'name': 'محل'}
      ],
      ExcelSheet.sales: [
        {'ref': 1, 'customer': 'محل', 'sku': 'A', 'quantity': 6, 'paid': 'كامل'},
        {'ref': 1, 'customer': 'محل', 'sku': 'A', 'quantity': 5},
        {'ref': 2, 'customer': 'محل', 'sku': 'A', 'quantity': 4},
      ],
    }));
    expect(why(report), [
      'sales 3: Not enough stock. The warehouse can give 4 of this unit',
      'sales 4: The rest is over the customer\'s credit limit',
    ]);
  });

  test('a price list of two thousand products goes in while one waits', () async {
    final big = file({
      ExcelSheet.products: [
        for (var i = 0; i < 2000; i++)
          {'sku': 'P$i', 'name': 'صنف $i', 'category': 'قسم ${i % 20}', 'unit': 'قطعة', 'sale': 10 + i % 90, 'barcode': '62$i'},
      ],
    });
    final watch = Stopwatch()..start();
    expect((await excel.check(owner, big)).problems, isEmpty);
    final checked = watch.elapsedMilliseconds;
    await excel.enter(owner, big);
    // ignore: avoid_print
    print('2000 products: checked in $checked ms, entered in ${watch.elapsedMilliseconds - checked} ms');
    expect(await catalog.products(), hasLength(2000));
  });
}

Future<int?> audit(DesktopDatabase db) => AuditTrail(db).firstBrokenEntry();
