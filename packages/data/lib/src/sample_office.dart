import 'package:drift/native.dart';

import 'accounts.dart';
import 'audit.dart';
import 'catalog.dart';
import 'customers.dart';
import 'desktop_database.dart';
import 'distribution.dart';
import 'finance.dart';
import 'inventory.dart';
import 'office_invoices.dart';
import 'passwords.dart';
import 'representative_database.dart';
import 'settings.dart';

/// Databases that exist only while the program runs.
DesktopDatabase memoryDesktop() => DesktopDatabase(NativeDatabase.memory());
RepresentativeDatabase memoryPhone() => RepresentativeDatabase(NativeDatabase.memory());

/// Fills an empty office with an invented day: six products, five customers and
/// a trip already handed over to one representative. For the demo of the phone
/// application and for the pictures of its store listing, never for real data.
Future<({Actor owner, String representativeId})> fillSampleOffice(DesktopDatabase db,
    {required bool arabic,
    required String business,
    required String username,
    required String password,
    PasswordHasher hasher = const PasswordHasher()}) async {
  String t(String ar, String en) => arabic ? ar : en;
  final audit = AuditTrail(db);
  final settings = AppSettings(db);
  await settings.write(AppSettings.businessNameKey, business);
  await settings.write(AppSettings.paperLineKey, t('12 شارع الجمهورية، القاهرة', '12 Gomhoria St, Cairo'));

  final accounts = Accounts(db, audit, hasher: hasher);
  final owner = await accounts.createOwner(
      username: 'sample-office', displayName: t('المكتب', 'Office'), password: 'sample-office-1');
  final representative = await accounts.createRepresentative(owner,
      username: username, displayName: t('أحمد سمير', 'Ahmed Samir'), password: password, code: 'R1');
  final catalog = Catalog(db, audit);
  final inventory = Inventory(db, audit, catalog);
  final distribution = Distribution(db, audit, inventory);
  final customers = CustomerBook(db, audit);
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
  await OfficeInvoices(db, audit, distribution: distribution, finance: Finance(db, audit)).save(owner,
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
