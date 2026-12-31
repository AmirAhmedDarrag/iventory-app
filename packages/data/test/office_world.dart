import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

const cheapHasher = PasswordHasher(memoryKiB: 64, iterations: 1);

/// A desktop with invented work and a paired phone, without the network.
class World {
  World(this.desktop, this.device, this.user, this.phone, this.entering, this.queue, this.desk);
  final DesktopDatabase desktop, phone;
  final RegisteredDevice device;
  User user;
  final Entering entering;
  final PhoneQueue queue;
  final EntryDesk desk;
  final faults = <Object>[];
  Actor get actor => actorOf(user);

  /// [field] adds what a representative sent, a count and damaged goods.
  static Future<World> open({Role? role, bool field = false}) async {
    final desktop = memoryDesktop(), audit = AuditTrail(desktop);
    await fillSampleWork(desktop, arabic: true, business: 'محل', hasher: cheapHasher);
    if (field) await fieldWork(desktop);
    if (role != null) return phoneFor(desktop, role);
    final owner = await (desktop.select(desktop.users)..where((u) => u.roleId.equals(Role.owner.code))).getSingle();
    return _paired(desktop, audit, owner);
  }

  /// Another user of [desktop], with a phone of their own.
  static Future<World> phoneFor(DesktopDatabase desktop, Role role, {bool waits = false, Set<Permission>? chosen}) async {
    final audit = AuditTrail(desktop);
    final owner = await (desktop.select(desktop.users)..where((u) => u.roleId.equals(Role.owner.code))).getSingle();
    final id = await Accounts(desktop, audit, hasher: cheapHasher).createUser(actorOf(owner),
        username: 'someone-${role.code}', displayName: 'حد', password: 'password-1', role: role, chosen: chosen, entriesWait: waits);
    return _paired(desktop, audit, await (desktop.select(desktop.users)..where((u) => u.id.equals(id))).getSingle());
  }

  static Future<World> _paired(DesktopDatabase desktop, AuditTrail audit, User user) async {
    final owner = await (desktop.select(desktop.users)..where((u) => u.roleId.equals(Role.owner.code))).getSingle();
    final devices = DeviceRegistry(desktop, audit);
    final pending = await devices.registerPending(
        userId: user.id, publicKey: Uint8List(32), platform: 'android', name: 'Phone');
    await devices.confirm(actorOf(owner), pending.id);
    final phone = memoryDesktop();
    final entering = Entering.over(phone, AuditTrail(phone));
    final queue = entering.queue = PhoneQueue(phone, entering, series: () => pending.deviceCode);
    late final World world;
    final desk = EntryDesk(desktop, audit, Entering.over(desktop, audit), onError: (e, _) => world.faults.add(e));
    world = World(desktop, pending, user, phone, entering, queue, desk);
    await world.take();
    return world;
  }

  /// The desktop's own pages.
  late final office = Entering.over(desktop, AuditTrail(desktop));

  SubmittedOperation wire(OfficeEntry e, {String? payload}) => (
        opId: e.opId,
        deviceSeq: e.deviceSeq,
        tripId: null,
        type: e.type,
        schemaVersion: e.schemaVersion,
        createdAt: e.deviceCreatedAt,
        payload: payload ?? e.payload,
        payloadSha256: sha256.convert(utf8.encode(payload ?? e.payload)).toString(),
        signature: Uint8List(64),
      );

  Future<void> take() async {
    final copy = await OfficeCopy(desktop).forUser(user);
    await queue.put(jsonDecode(utf8.decode(gzip.decode(copy.packed))) as Map<String, Object?>);
  }

  /// What the phone does when it reaches the desktop.
  Future<List<EntryAnswer>> send({bool copy = true}) async {
    final asked = await queue.undecided();
    await queue.learn(asked, await desk.standing(device.id, [for (final e in asked) e.opId]));
    final answers = <EntryAnswer>[];
    for (final e in await queue.waiting()) {
      final answer = await desk.accept(device, user, wire(e));
      answers.add(answer);
      if (answer.result == EntryDesk.later) break;
      await queue.answered(e.opId, answer);
    }
    if (copy) await take();
    return answers;
  }

  Future<void> close() async {
    await phone.close();
    await desktop.close();
  }
}

/// Every kind of entry there is, read from the program itself so that a new one
/// cannot be left out of the tests: those of the warehouse, the trips and the
/// decisions, or the others.
Set<String> kindsOf({required bool atWarehouse}) {
  const parts = {'warehouse', 'stock', 'count', 'route', 'trip', 'load', 'prepared', 'field', 'entry'};
  final source = File('lib/src/entering.dart').readAsStringSync();
  return {
    for (final m in RegExp("      case '([a-z_.]+)':").allMatches(source))
      if (parts.contains(m[1]!.split('.').first) == atWarehouse) m[1]!
  };
}

/// What was made, by its own ids and numbers, and what it came to.
Future<Map<String, Object?>> stateOf(DesktopDatabase db) async {
  Future<List<String>> rows(String sql) async => [
        for (final r in await db.customSelect(sql).get()) '${r.data}'
      ]..sort();
  return {
    'customers': await rows('SELECT id, code, name, phone, credit_limit, status FROM customers'),
    'suppliers': await rows('SELECT id, name, phone, opening_balance, archived_at IS NULL AS live FROM suppliers'),
    'products': await rows('SELECT id, sku, name_ar, category_id, brand_id, status FROM products'),
    'units': await rows('SELECT id, product_id, unit_id, factor, barcode, archived_at IS NULL AS live FROM product_units'),
    'prices': await rows('SELECT product_unit_id, kind, amount FROM product_prices WHERE valid_to IS NULL'),
    'names': await rows('SELECT id, name_ar FROM categories UNION ALL SELECT id, name_ar FROM brands '
        'UNION ALL SELECT id, name_ar FROM units UNION ALL SELECT id, name_ar FROM expense_categories'),
    'sales': await rows('SELECT id, number, customer_id, total, status, issued_at, note FROM sales_invoices'),
    'sold': await rows('SELECT invoice_id, product_id, batch_id, base_qty, line_total FROM sales_invoice_items'),
    'returns': await rows('SELECT id, number, customer_id, invoice_id, credit_total, status, returned_at FROM returns'),
    'purchases': await rows('SELECT number, kind, supplier_id, against, total, status, issued_at FROM purchase_papers'),
    'collections': await rows('SELECT id, number, customer_id, amount, method, status, collected_at FROM collections'),
    'expenses': await rows('SELECT id, number, category_id, amount, description, status, spent_at FROM expenses'),
    'vouchers': await rows(
        'SELECT id, number, kind, customer_id, supplier_id, category_id, amount, description, status, paid_at FROM vouchers'),
    'accounts': await rows('SELECT customer_id, sum(amount) AS n FROM customer_account_transactions GROUP BY customer_id'),
    'boxes': await rows('SELECT cashbox_id, sum(amount) AS n FROM cash_transactions GROUP BY cashbox_id'),
    'stock': await rows('SELECT warehouse_id, bucket, product_id, sum(physical_qty) AS n FROM warehouse_stock '
        'GROUP BY warehouse_id, bucket, product_id HAVING n <> 0'),
    'warehouses': await rows('SELECT id, code, name, address, archived_at IS NULL AS live FROM warehouses'),
    'adjustments': await rows('SELECT a.id, a.number, a.reason, a.status, i.kind, i.product_id, i.qty '
        'FROM stock_adjustments a JOIN stock_adjustment_items i ON i.adjustment_id = a.id'),
    'counts': await rows('SELECT c.id, c.number, c.status, i.id AS item, i.expected_qty, i.counted_qty '
        'FROM stock_counts c JOIN stock_count_items i ON i.stock_count_id = c.id'),
    'routes': await rows('SELECT r.id, r.name, r.archived_at IS NULL AS live, c.customer_id, c.visit_order '
        'FROM routes r LEFT JOIN route_customers c ON c.route_id = r.id'),
    'trips': await rows('SELECT t.id, t.number, t.representative_id, t.warehouse_id, t.route_id, t.scheduled_date, t.status, '
        'c.customer_id, c.visit_order FROM trips t LEFT JOIN trip_customers c ON c.trip_id = t.id'),
    'loads': await rows('SELECT o.id, o.number, o.trip_id, o.status, i.product_id, i.batch_id, i.requested_qty, i.loaded_qty, '
        'i.discrepancy_note FROM dispatch_orders o LEFT JOIN dispatch_order_items i ON i.dispatch_order_id = o.id'),
    'handovers': await rows('SELECT dispatch_order_id, handed_by, confirmation, confirmation_note FROM stock_handovers'),
    'carried': await rows('SELECT representative_id, bucket, batch_id, qty FROM representative_stock WHERE qty <> 0'),
    'prepared': await rows('SELECT v.id, v.number, v.trip_id, v.customer_id, v.status, v.total, i.product_unit_id, i.unit_qty '
        'FROM prepared_invoices v JOIN prepared_invoice_items i ON i.prepared_id = v.id'),
    'field': await rows('SELECT op_id, state FROM sync_operations'),
    'decided': await rows('SELECT r.op_id, r.status, a."action", a.reason FROM approval_requests r '
        'JOIN approval_actions a ON a.request_id = r.id'),
    'settled': await rows('SELECT s.number, s.trip_id, s.status, s.expected_cash, s.actual_cash, i.batch_id, i.expected_qty, '
        'i.counted_qty FROM daily_settlements s LEFT JOIN settlement_items i ON i.settlement_id = s.id'),
  };
}

/// A day of the representative, sent in and half decided, a count and damaged goods.
Future<void> fieldWork(DesktopDatabase db) async {
  final audit = AuditTrail(db);
  final accounts = Accounts(db, audit, hasher: cheapHasher);
  final owner = actorOf((await accounts.officeUsers()).firstWhere((u) => u.roleId == 'owner'));
  final representative = (await accounts.representatives()).single;
  final repId = representative.representative.id;
  final catalog = Catalog(db, audit);
  final inventory = Inventory(db, audit, catalog);
  final finance = Finance(db, audit);
  final inbox = Inbox(db, audit, inventory, attachments: Directory.systemTemp.createTempSync('khazanti-copy'));
  final approvals = Approvals(db, audit, inbox: inbox, inventory: inventory, finance: finance);
  final device = await DeviceRegistry(db, audit)
      .registerPending(representativeId: repId, publicKey: Uint8List(32), platform: 'android', name: 'Phone');
  await DeviceRegistry(db, audit)
      .registerPending(userId: owner.userId, publicKey: Uint8List(32), platform: 'android', name: 'Office phone');

  final local = memoryPhone();
  await local.into(local.localUser).insert(LocalUserCompanion.insert(
      userId: representative.user.id,
      representativeId: repId,
      username: 'rep',
      displayName: 'Rep',
      offlineVerifier: 'x',
      permissionsJson: '[]',
      maxDiscountBp: 0,
      mayOverridePrice: 0,
      maySellOnCredit: 0,
      serverCheckedAt: 0));
  await local.setSetting('device_id', device.id);
  await local.setSetting('device_code', device.deviceCode);
  await local.setSetting('representative_code', 'R1');
  final field = FieldBook(local,
      sign: (_) async => List.filled(64, 1),
      locate: () async => (latitude: 30.0444, longitude: 31.2357, accuracy: 8.0, at: DateTime.now().millisecondsSinceEpoch, mock: false));
  await field.applySnapshot(
      jsonDecode(jsonEncode(await FieldSnapshot(db).forRepresentative(repId))) as Map<String, Object?>);
  final goods = await field.products();
  final shops = await field.customers();
  for (var i = 0; i < 3; i++) {
    final sold = await field.sell(
        customerId: shops[i].customer.id,
        lines: [SaleLine(productId: goods[i].id, unitId: goods[i].units.first.id, quantity: 2)],
        paid: 0);
    await field.collect(customerId: shops[i].customer.id, amount: 1000, method: 'cash');
    await field.takeReturn(
        customerId: shops[i].customer.id,
        invoiceId: sold,
        lines: [(productId: goods[i].id, quantity: 1, reason: 'تالف', condition: 'damaged')]);
  }
  await field.requestCustomer(name: 'محل جديد', phone: '0100');
  await field.addExpense(categoryId: 'exp-fuel', amount: 700);
  await field.checkOut(await field.checkIn(shops.last.customer.id), outcome: 'closed', reason: 'مغلق');
  for (final op in await field.outboxAfter(0, maxCount: 100, maxBytes: 1 << 20)) {
    await inbox.accept((deviceId: device.id, representativeId: repId, userId: representative.user.id), (
      opId: op.opId,
      deviceSeq: op.deviceSeq,
      tripId: op.tripId,
      type: op.type,
      schemaVersion: op.schemaVersion,
      createdAt: op.createdAt,
      payload: op.payload,
      payloadSha256: op.payloadSha256,
      signature: Uint8List(64),
    ));
  }
  await local.close();
  final waiting = await approvals.queue();
  await approvals.approve(owner, waiting[0].incoming.operation.opId);
  await approvals.approve(owner, waiting[1].incoming.operation.opId);
  await approvals.reject(owner, waiting[2].incoming.operation.opId, 'غير مطابق');
  await approvals.hold(owner, waiting[4].incoming.operation.opId, flag: true, reason: 'راجعها');
  await approvals.approve(
      owner,
      waiting.firstWhere((i) => i.incoming.operation.type == 'expense').incoming.operation.opId);

  final factory = (await inventory.suppliers()).first.id;
  final shop = (await CustomerBook(db, audit).list()).first.customer.id;
  final rent = (await finance.categories()).first.id;
  for (final (kind, who) in [
    (VoucherKind.supplierIn, factory), (VoucherKind.supplierOut, factory), //
    (VoucherKind.customerOut, shop), (VoucherKind.generalIn, rent),
  ]) {
    await finance.voucher(owner, kind, forId: who, amount: 300);
  }

  final distribution = Distribution(db, audit, inventory);
  await distribution.markReturned(owner, (await distribution.trips()).single.trip.id);
  final storekeeper = actorOf((await accounts.officeUsers()).firstWhere((u) => u.roleId == 'storekeeper'));
  final warehouse = (await inventory.warehouses()).first.id;
  final row = (await inventory.stock(warehouse)).first;
  await inventory.writeOff(storekeeper,
      warehouseId: warehouse, productId: row.productId, batchId: row.batchId, bucket: Bucket.sellable, quantity: 1, reason: 'تالف');
  final count = await inventory.openCount(storekeeper, warehouse);
  await inventory.postCount(
      storekeeper, count, {for (final l in await inventory.countLines(count)) l.item.id: l.item.expectedQty});
}
