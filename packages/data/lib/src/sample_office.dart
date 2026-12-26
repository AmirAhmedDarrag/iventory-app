import 'package:drift/native.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'audit.dart';
import 'catalog.dart';
import 'customers.dart';
import 'desktop_database.dart';
import 'distribution.dart';
import 'finance.dart';
import 'inventory.dart';
import 'office_invoices.dart';
import 'office_papers.dart';
import 'passwords.dart';
import 'representative_database.dart';
import 'settings.dart';

/// Databases that exist only while the program runs.
DesktopDatabase memoryDesktop() => DesktopDatabase(NativeDatabase.memory());
RepresentativeDatabase memoryPhone() => RepresentativeDatabase(NativeDatabase.memory());

/// Opens every office account [fillSampleOffice] and [fillSampleWork] make. It
/// guards nothing but invented data.
const sampleOfficePassword = 'sample-office-1';

/// Fills an empty office with an invented day: six products, five customers and
/// a trip already handed over to one representative. For the demo of the phone
/// application and for the pictures of its store listing, never for real data.
Future<({Actor owner, String representativeId})> fillSampleOffice(DesktopDatabase db,
    {required bool arabic,
    required String business,
    required String username,
    required String password,
    PasswordHasher hasher = const PasswordHasher(),
    DateTime Function()? clock}) async {
  String t(String ar, String en) => arabic ? ar : en;
  final audit = AuditTrail(db);
  final settings = AppSettings(db);
  await settings.write(AppSettings.businessNameKey, business);
  await settings.write(AppSettings.paperLineKey, t('12 شارع الجمهورية، القاهرة', '12 Gomhoria St, Cairo'));

  final accounts = Accounts(db, audit, hasher: hasher);
  final owner = await accounts.createOwner(
      username: 'sample-office', displayName: t('المكتب', 'Office'), password: sampleOfficePassword);
  final representative = await accounts.createRepresentative(owner,
      username: username, displayName: t('أحمد سمير', 'Ahmed Samir'), password: password, code: 'R1');
  final catalog = Catalog(db, audit, clock: clock);
  final inventory = Inventory(db, audit, catalog, clock: clock);
  final distribution = Distribution(db, audit, inventory, clock: clock);
  final customers = CustomerBook(db, audit, clock: clock);
  await customers.setRepresentativeTerms(owner, representative,
      warehouseId: null,
      maxDiscountBp: 500,
      mayOverridePrice: false,
      maySellOnCredit: true,
      salesTarget: 500000,
      collectionTarget: 300000);

  final piece = await catalog.saveUnit(owner, nameAr: t('قطعة', 'Piece'), nameEn: 'Piece', symbol: 'pc');
  final warehouse =
      await inventory.saveWarehouse(owner, code: 'main', name: t('المخزن الرئيسي', 'Main warehouse'));
  final supplier = await inventory.saveSupplier(owner, name: t('المورد', 'Supplier'));
  final load = <(String, int)>[];
  for (final (sku, name, barcode, price, quantity) in [
    ('TEA-250', t('شاي 250 جم', 'Tea 250 g'), '6220001', 3250, 40),
    ('SUG-1', t('سكر 1 كجم', 'Sugar 1 kg'), '6220002', 3400, 60),
    ('RIC-5', t('أرز 5 كجم', 'Rice 5 kg'), '6220003', 18500, 24),
    ('OIL-800', t('زيت عباد الشمس 800 مل', 'Sunflower oil 800 ml'), '6220004', 7200, 36),
    ('PAS-400', t('مكرونة 400 جم', 'Pasta 400 g'), '6220005', 1650, 80),
    ('MLK-1', t('لبن 1 لتر', 'Milk 1 L'), '6220006', 4200, 30),
  ]) {
    final id = await catalog.saveProduct(
        owner,
        ProductInput(
            sku: sku,
            nameAr: name,
            units: [UnitInput(unitId: piece, factor: 1, barcode: barcode, salePrice: price)]));
    await inventory.receive(owner,
        warehouseId: warehouse,
        supplierId: supplier,
        lines: [ReceiptLine(productId: id, quantity: 200, unitCost: price * 8000)]);
    load.add((id, quantity));
  }

  final round = <String>[];
  for (final (name, address, owes) in [
    (t('بقالة النور', 'Al Noor Grocery'), t('شارع الجمهورية', 'Gomhoria Street'), 0),
    (t('سوبر ماركت الهدى', 'Al Huda Supermarket'), t('ميدان المحطة', 'Station Square'), 0),
    (t('ماركت السلام', 'El Salam Market'), t('شارع النيل', 'Nile Street'), 42500),
    (t('بقالة الأمانة', 'Amana Grocery'), t('شارع الجيش', 'El Geish Street'), 18000),
    (t('هايبر المدينة', 'City Hyper'), t('شارع المحطة', 'Station Street'), 0),
  ]) {
    final id = await customers.save(owner,
        CustomerInput(name: name, address: address, representativeId: representative, creditLimit: 100000));
    if (owes > 0) await customers.setOpeningBalance(owner, id, owes);
    round.add(id);
  }

  final now = DateTime.now();
  final trip = await distribution.createTrip(owner,
      representativeId: representative,
      warehouseId: warehouse,
      date: now.toIso8601String().substring(0, 10),
      routeId:
          await distribution.saveRoute(owner, name: t('وسط البلد', 'Downtown'), customerIds: round));
  for (final (id, quantity) in load) {
    await distribution.requestLoad(owner, tripId: trip, productId: id, quantity: quantity);
  }
  // Made out at the office for the second customer; its goods are in the load.
  await OfficeInvoices(db, audit, distribution: distribution, finance: Finance(db, audit, clock: clock), clock: clock)
      .save(owner,
      tripId: trip,
      customerId: round[1],
      addToLoad: false,
      lines: [
        OfficeLineInput(
            productUnitId: (await catalog.unitsOf(load.first.$1)).single.unit.id, quantity: 5, price: 3200)
      ]);
  final order = (await distribution.openOrder(trip))!.id;
  for (final (id, quantity) in load) {
    await distribution.load(owner, orderId: order, productId: id, quantity: quantity);
  }
  await distribution.handOver(owner, orderId: order, confirmation: Confirmation.paperSignature);
  return (owner: owner, representativeId: representative);
}

/// The office of [fillSampleOffice] with a fortnight of work behind it: staff
/// with different permissions, purchases, sales, money in and out. For trying
/// the whole program without real data.
Future<void> fillSampleWork(DesktopDatabase db,
    {required bool arabic, required String business, PasswordHasher hasher = const PasswordHasher()}) async {
  String t(String ar, String en) => arabic ? ar : en;
  final today = DateTime.now();
  // Moved forward day by day, so everything is written on the day it happened.
  var at = DateTime(today.year, today.month, today.day - 14, 9);
  DateTime clock() => at;
  final (:owner, representativeId: _) = await fillSampleOffice(db,
      arabic: arabic, business: business, username: 'rep', password: sampleOfficePassword, hasher: hasher, clock: clock);

  final audit = AuditTrail(db);
  final accounts = Accounts(db, audit, hasher: hasher);
  for (final (username, name, role) in [
    ('seller', t('سعاد', 'Soad'), Role.seller),
    ('store', t('حسن', 'Hassan'), Role.storekeeper),
    ('accounts', t('منى', 'Mona'), Role.accountant),
  ]) {
    await accounts.createUser(owner,
        username: username, displayName: name, password: sampleOfficePassword, role: role);
  }

  final catalog = Catalog(db, audit, clock: clock);
  final inventory = Inventory(db, audit, catalog, clock: clock);
  final finance = Finance(db, audit, clock: clock);
  final office = OfficeInvoices(db, audit,
      distribution: Distribution(db, audit, inventory, clock: clock), finance: finance, clock: clock);
  final warehouse = (await inventory.warehouses()).first.id;
  final factory = await inventory.saveSupplier(owner, name: t('مصنع الدلتا', 'Delta Factory'));
  final shops = await CustomerBook(db, audit).list();
  final goods = [
    for (final p in await catalog.products()) (id: p.id, unit: (await catalog.unitsOf(p.id)).first)
  ];
  final rent = await finance.saveCategory(owner, t('إيجار', 'Rent'));
  final transport = await finance.saveCategory(owner, t('نقل', 'Transport'));

  for (var day = 0; day <= 14; day++) {
    for (var sale = 0; sale <= day % 3; sale++) {
      at = DateTime(today.year, today.month, today.day - 14 + day, 10 + sale * 2, 15);
      // Nothing is written in the future, however early the sample is opened.
      if (at.isAfter(today)) at = today;
      await office.sell(owner,
          warehouseId: warehouse,
          customerId: shops[(day + sale) % shops.length].customer.id,
          lines: [
            for (var i = 0; i <= (day + sale) % 3; i++)
              OfficeLineInput(
                  productUnitId: goods[(day + sale + i) % goods.length].unit.unit.id, quantity: 1 + (day * 2 + i) % 5)
          ],
          paid: sale.isEven ? null : 0);
    }
    if (day % 5 == 2) {
      final product = goods[day % goods.length];
      await office.buy(owner,
          warehouseId: warehouse,
          supplierId: factory,
          lines: [ReceiptLine(productId: product.id, quantity: 50, unitCost: product.unit.salePrice! * 7800)],
          paid: 0);
    }
    // Some of a sale comes back, and some goods go back to the factory.
    if (day == 13) {
      final sold = await office.open(PaperKind.sale, (await office.papers(PaperKind.sale)).first.id);
      final line = sold.lines.first;
      await office.takeReturn(owner,
          warehouseId: warehouse,
          customerId: sold.partyId,
          invoiceId: sold.id,
          note: t('عبوة مفتوحة', 'Opened pack'),
          lines: [
            PaperLineInput(
                productUnitId: goods.firstWhere((g) => g.id == line.productId).unit.unit.id,
                quantity: 1,
                price: line.price,
                condition: Bucket.damaged)
          ]);
      final product = goods[12 % goods.length];
      await office.sendBack(owner, warehouseId: warehouse, supplierId: factory, lines: [
        PaperLineInput(
            productUnitId: product.unit.unit.id, quantity: 5, price: divideRounded(product.unit.salePrice! * 78, 100))
      ]);
    }
    if (day == 9) await finance.pay(owner, categoryId: rent, amount: 25000);
    if (day == 12) {
      await finance.pay(owner, categoryId: transport, amount: 4500, description: t('توصيل بضاعة', 'Delivery'));
      final owing = (await CustomerBook(db, audit).list()).firstWhere((c) => c.balance > 10000);
      await finance.receive(owner, customerId: owing.customer.id, amount: 10000);
    }
  }
}
