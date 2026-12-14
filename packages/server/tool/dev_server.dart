// A throwaway desktop for trying the phone app on a simulator. In memory, on
// loopback only, with test accounts that exist nowhere else. Approves every
// phone that pairs. Run: dart run tool/dev_server.dart
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_server/khazanti_server.dart';

const port = 8799;

Future<void> main() async {
  final started = DateTime.now();
  final database = DesktopDatabase(NativeDatabase.memory());
  final audit = AuditTrail(database);
  final settings = AppSettings(database);
  await settings.write(AppSettings.businessNameKey, 'شركة النور للتوزيع');
  final accounts = Accounts(database, audit);
  final devices = DeviceRegistry(database, audit);
  final owner =
      await accounts.createOwner(username: 'dev-owner', displayName: 'Dev', password: 'dev-password-1');
  final representative = await accounts.createRepresentative(owner,
      username: 'dev-rep', displayName: 'مندوب تجريبي', password: 'dev-password-2', code: 'R1');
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
  final route = await distribution.saveRoute(owner, name: 'وسط البلد', customerIds: [shop]);
  final trip = await distribution.createTrip(owner,
      representativeId: representative,
      warehouseId: warehouse,
      date: started.toIso8601String().substring(0, 10),
      routeId: route);
  await distribution.requestLoad(owner, tripId: trip, productId: tea, quantity: 40);
  final order = (await distribution.openOrder(trip))!.id;
  await distribution.load(owner, orderId: order, productId: tea, quantity: 40);
  await distribution.handOver(owner, orderId: order, confirmation: Confirmation.paperSignature);
  final server = LocalServer(
      certificate: await ServerCertificate.loadOrCreate(settings),
      accounts: accounts,
      devices: devices,
      settings: settings,
      snapshots: FieldSnapshot(database),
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
  final offer = server.createPairingOffer(owner, representative, ['127.0.0.1']);
  stdout.writeln('CODE ${base64.encode(utf8.encode(offer.encode()))}');
}
