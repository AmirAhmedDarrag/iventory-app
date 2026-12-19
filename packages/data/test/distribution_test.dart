import 'package:drift/native.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:test/test.dart';

void main() {
  useBundledSqlite();
  late DesktopDatabase db;
  late Catalog catalog;
  late Inventory inventory;
  late Distribution distribution;
  late Dashboard dashboard;
  late CustomerBook customers;
  late Actor owner;
  late String warehouse, representative, tea, rice, trip;

  setUp(() async {
    db = DesktopDatabase(NativeDatabase.memory());
    final audit = AuditTrail(db);
    catalog = Catalog(db, audit);
    inventory = Inventory(db, audit, catalog);
    distribution = Distribution(db, audit, inventory);
    dashboard = Dashboard(db);
    customers = CustomerBook(db, audit);
    final accounts = Accounts(db, audit, hasher: const PasswordHasher(memoryKiB: 1024, iterations: 1));
    owner = await accounts.createOwner(username: 'boss', displayName: 'Boss', password: 'correct horse');
    representative = await accounts.createRepresentative(owner,
        username: 'ali', displayName: 'Ali', password: 'password-1', code: 'R1');
    final piece = await catalog.saveUnit(owner, nameAr: 'قطعة', nameEn: 'Piece', symbol: 'pc');
    final carton = await catalog.saveUnit(owner, nameAr: 'كرتونة', nameEn: 'Carton', symbol: 'ctn');
    warehouse = await inventory.saveWarehouse(owner, code: 'main', name: 'الرئيسي');
    final supplier = await inventory.saveSupplier(owner, name: 'المورد');
    Future<String> product(String sku, String pieceCode, String cartonCode) => catalog.saveProduct(
        owner,
        ProductInput(sku: sku, nameAr: sku, units: [
          UnitInput(unitId: piece, factor: 1, barcode: pieceCode),
          UnitInput(unitId: carton, factor: 12, barcode: cartonCode),
        ]));
    tea = await product('TEA', '111', '112');
    rice = await product('RICE', '221', '222');
    await inventory.receive(owner, warehouseId: warehouse, supplierId: supplier, lines: [
      ReceiptLine(productId: tea, quantity: 100, unitCost: 500 * 10000),
      ReceiptLine(productId: rice, quantity: 50, unitCost: 300 * 10000),
    ]);
    trip = await distribution.createTrip(owner,
        representativeId: representative, warehouseId: warehouse, date: '2026-06-15');
  });
  tearDown(() async {
    expect(await inventory.mismatchedBalances(), 0);
    await db.close();
  });

  Matcher fails(RecordError error) => throwsA(isA<RecordException>().having((e) => e.error, 'error', error));
  Future<void> request(String product, int quantity, [String? on]) =>
      distribution.requestLoad(owner, tripId: on ?? trip, productId: product, quantity: quantity);
  Future<Map<String, (int, int)>> warehouseStock() async => {
        for (final r in await inventory.stock(warehouse)) r.sku: (r.quantity, r.reserved)
      };
  Future<Map<String, int>> custody() async =>
      {for (final r in await inventory.representativeStock(representative)) r.sku: r.quantity};
  Future<TripStatus> status([String? id]) async =>
      TripStatus.parse((await distribution.trips(id: id ?? trip)).single.trip.status);
  Future<String> order() async => (await distribution.openOrder(trip))!.id;

  test('a route keeps its visit order and a trip keeps its own copy', () async {
    final a = await customers.save(owner, const CustomerInput(name: 'أ'));
    final b = await customers.save(owner, const CustomerInput(name: 'ب'));
    final route = await distribution.saveRoute(owner, name: 'شمال', customerIds: [b, a]);
    final planned = await distribution.createTrip(owner,
        representativeId: representative, warehouseId: warehouse, date: '2026-06-16', routeId: route);
    await distribution.saveRoute(owner, id: route, name: 'شمال', customerIds: [a]);
    expect((await distribution.tripCustomers(planned)).map((c) => c.id), [b, a]);
    expect((await distribution.routeCustomers(route)).map((c) => c.id), [a]);
  });

  test('requesting a load holds the stock without moving it', () async {
    await request(tea, 24);
    expect(await warehouseStock(), {'TEA': (100, 24), 'RICE': (50, 0)});
    expect(await custody(), isEmpty);
    expect(await status(), TripStatus.loading);
    await request(tea, 36);
    expect((await warehouseStock())['TEA'], (100, 36));
    await expectLater(request(rice, 51), fails(RecordError.insufficientStock));
    await request(tea, 0);
    expect((await warehouseStock())['TEA'], (100, 0));
  });

  test('scanning counts by unit and refuses more than requested', () async {
    await request(tea, 25);
    final id = await order();
    await distribution.scan(owner, orderId: id, barcode: '112');
    await distribution.scan(owner, orderId: id, barcode: '112');
    await expectLater(distribution.scan(owner, orderId: id, barcode: '112'), fails(RecordError.invalid));
    await distribution.scan(owner, orderId: id, barcode: '111');
    await expectLater(distribution.scan(owner, orderId: id, barcode: '221'), fails(RecordError.notFound));
    await expectLater(distribution.scan(owner, orderId: id, barcode: '999'), fails(RecordError.notFound));
    expect((await distribution.lines(id)).single.loaded, 25);
  });

  test('a partial handover needs a reason and moves only what was loaded', () async {
    await request(tea, 24);
    await request(rice, 10);
    final id = await order();
    Future<void> handOver({String? shortage, Confirmation how = Confirmation.paperSignature, String? note}) =>
        distribution.handOver(owner, orderId: id, confirmation: how, shortageNote: shortage, note: note);
    await expectLater(handOver(), fails(RecordError.required));
    await distribution.load(owner, orderId: id, productId: tea, quantity: 20);
    await expectLater(handOver(), fails(RecordError.required));
    await expectLater(
        handOver(shortage: 'ناقص', how: Confirmation.adminOverride), fails(RecordError.required));
    await handOver(shortage: 'ناقص');

    expect(await custody(), {'TEA': 20});
    expect(await warehouseStock(), {'TEA': (80, 0), 'RICE': (50, 0)});
    expect(await status(), TripStatus.inProgress);
    final movement = (await inventory.history(productId: tea)).first;
    expect((movement.type, movement.sourceId, movement.qty), ('handover', 'DSP-000001', 20));
    final record = (await distribution.handovers(trip)).single;
    expect((record.number, record.handover.confirmation), ('DSP-000001', 'paper_signature'));
    await expectLater(handOver(shortage: 'x'), fails(RecordError.inUse));
    // Goods with a representative are still ours.
    expect((await dashboard.load()).inventoryValue, 100 * 500 + 50 * 300);
    expect((await dashboard.load()).activeTrips, 1);
  });

  test('a representative has one open trip, and it ends by returning and closing', () async {
    final second = await distribution.createTrip(owner,
        representativeId: representative, warehouseId: warehouse, date: '2026-06-16');
    await request(tea, 12);
    await expectLater(request(rice, 1, second), fails(RecordError.inUse));
    await distribution.scan(owner, orderId: await order(), barcode: '112');
    await distribution.handOver(owner, orderId: await order(), confirmation: Confirmation.paperSignature);
    await expectLater(distribution.cancelTrip(owner, trip), fails(RecordError.inUse));
    await expectLater(distribution.closeTrip(owner, trip), fails(RecordError.inUse));

    // An extra load on the road, then given up when they come back.
    await request(rice, 5);
    await distribution.markReturned(owner, trip);
    expect((await warehouseStock())['RICE'], (50, 0));

    final held = (await inventory.representativeStock(representative)).single;
    await expectLater(
        distribution.takeBack(owner, tripId: trip, productId: tea, batchId: held.batchId, quantity: 13),
        fails(RecordError.insufficientStock));
    await distribution.takeBack(owner, tripId: trip, productId: tea, batchId: held.batchId, quantity: 12);
    await distribution.closeTrip(owner, trip);
    expect(await custody(), isEmpty);
    expect((await warehouseStock())['TEA'], (100, 0));
    expect((await dashboard.load()).inventoryValue, 100 * 500 + 50 * 300);
    await request(rice, 1, second);
    expect(await status(second), TripStatus.loading);
  });

  test('cancelling releases the held stock', () async {
    await request(tea, 24);
    await distribution.cancelTrip(owner, trip);
    expect((await warehouseStock())['TEA'], (100, 0));
    expect(await status(), TripStatus.cancelled);
    await expectLater(request(tea, 1), fails(RecordError.inUse));
  });
}
