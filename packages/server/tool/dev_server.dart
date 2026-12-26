// A throwaway desktop for trying the phone app on a simulator. In memory, on
// loopback only, with test accounts that exist nowhere else. Approves every
// phone that pairs. Run: dart run tool/dev_server.dart
// With `store ar` or `store en` it holds a fuller day, for the pictures of the
// Google Play listing (apps/representative/integration_test/store_shots_test.dart).
import 'dart:convert';
import 'dart:io';

import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_server/khazanti_server.dart';

const port = 8799;
const username = 'dev-rep', password = 'dev-password-2';

Future<void> main(List<String> args) async {
  final started = DateTime.now();
  final database = memoryDesktop();
  final audit = AuditTrail(database);
  final settings = AppSettings(database);
  final accounts = Accounts(database, audit);
  final devices = DeviceRegistry(database, audit);
  final (:owner, :representativeId) = args.firstOrNull == 'store'
      ? await fillSampleOffice(database,
          arabic: args.last != 'en',
          business: args.last == 'en' ? 'Al Noor Distribution' : 'شركة النور للتوزيع',
          username: username,
          password: password)
      : await _small(database, audit, accounts, started);
  await settings.write(AppSettings.logoKey,
      base64Encode(File.fromUri(Platform.script.resolve('sample_logo.png')).readAsBytesSync()));

  final server = LocalServer(
      certificate: await ServerCertificate.loadOrCreate(settings),
      accounts: accounts,
      devices: devices,
      settings: settings,
      snapshots: FieldSnapshot(database),
        copies: OfficeCopy(database),
      inbox: Inbox(database, audit, Inventory(database, audit, Catalog(database, audit)),
          attachments: Directory.systemTemp.createTempSync('khazanti-inbox')),
      audit: audit,
      // Frozen, so the pairing code outlives a slow first build.
      clock: () => started);
  await server.start(address: InternetAddress.loopbackIPv4, port: port);
  server.onPairingRequest = () async {
    for (final d in await devices.all()) {
      if (d.device.status == 'pending') await devices.confirm(owner, d.device.id);
    }
  };
  final offer = server.createPairingOffer(owner, representativeId, ['127.0.0.1']);
  stdout.writeln('CODE ${base64.encode(utf8.encode(offer.encode()))}');
}

/// One product and two customers: integration_test/pairing_test.dart counts on
/// these figures.
Future<({Actor owner, String representativeId})> _small(
    DesktopDatabase database, AuditTrail audit, Accounts accounts, DateTime started) async {
  final settings = AppSettings(database);
  await settings.write(AppSettings.businessNameKey, 'شركة النور للتوزيع');
  await settings.write(AppSettings.paperLineKey, '12 شارع الجمهورية، القاهرة');
  final owner =
      await accounts.createOwner(username: 'dev-owner', displayName: 'Dev', password: 'dev-password-1');
  final representative = await accounts.createRepresentative(owner,
      username: username, displayName: 'مندوب تجريبي', password: password, code: 'R1');
  final catalog = Catalog(database, audit);
  final inventory = Inventory(database, audit, catalog);
  final distribution = Distribution(database, audit, inventory);
  final customers = CustomerBook(database, audit);
  await customers.setRepresentativeTerms(owner, representative,
      warehouseId: null,
      maxDiscountBp: 500,
      mayOverridePrice: false,
      maySellOnCredit: true,
      salesTarget: 500000,
      collectionTarget: 300000);
  final piece = await catalog.saveUnit(owner, nameAr: 'قطعة', nameEn: 'Piece', symbol: 'pc');
  final warehouse = await inventory.saveWarehouse(owner, code: 'main', name: 'الرئيسي');
  final supplier = await inventory.saveSupplier(owner, name: 'المورد');
  final tea = await catalog.saveProduct(
      owner,
      ProductInput(sku: 'TEA-250', nameAr: 'شاي ٢٥٠ جم', units: [
        UnitInput(unitId: piece, factor: 1, barcode: '6220001', salePrice: 3250, minSalePrice: 3000),
      ]));
  await inventory.receive(owner,
      warehouseId: warehouse,
      supplierId: supplier,
      lines: [ReceiptLine(productId: tea, quantity: 100, unitCost: 2500 * 10000)]);
  final shop = await customers.save(
      owner,
      CustomerInput(
          name: 'بقالة النور', address: 'شارع الجمهورية', representativeId: representative, creditLimit: 100000));
  final market = await customers.save(
      owner,
      CustomerInput(
          name: 'سوبر ماركت الهدى', address: 'ميدان المحطة', representativeId: representative, creditLimit: 100000));
  final route = await distribution.saveRoute(owner, name: 'وسط البلد', customerIds: [shop, market]);
  final trip = await distribution.createTrip(owner,
      representativeId: representative,
      warehouseId: warehouse,
      date: started.toIso8601String().substring(0, 10),
      routeId: route);
  await distribution.requestLoad(owner, tripId: trip, productId: tea, quantity: 40);
  // Made out and printed at the office; its goods are among the forty.
  await OfficeInvoices(database, audit, distribution: distribution, finance: Finance(database, audit)).save(owner,
      tripId: trip,
      customerId: market,
      addToLoad: false,
      lines: [
        OfficeLineInput(productUnitId: (await catalog.unitsOf(tea)).single.unit.id, quantity: 5, price: 3200)
      ]);
  final order = (await distribution.openOrder(trip))!.id;
  await distribution.load(owner, orderId: order, productId: tea, quantity: 40);
  await distribution.handOver(owner, orderId: order, confirmation: Confirmation.paperSignature);
  return (owner: owner, representativeId: representative);
}
