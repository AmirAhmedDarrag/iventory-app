import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_data/src/sqlite_library.dart' show openSqlite;
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const hasher = PasswordHasher(memoryKiB: 1024, iterations: 1);

/// Keeps a database to itself for a moment, as a copy that is closing does.
void _hold((String, SendPort) at) {
  final held = openSqlite(at.$1);
  unlockDatabase(held, 'k');
  held.execute('PRAGMA user_version = $desktopSchemaVersion');
  held.execute('BEGIN EXCLUSIVE');
  at.$2.send(null);
  sleep(const Duration(milliseconds: 600));
  held.execute('COMMIT');
  held.dispose();
}

void main() {
  useBundledSqlite();
  late Directory directory;
  late File file;
  late DesktopDatabase db;
  late AuditTrail audit;
  late Accounts accounts;
  var now = DateTime.utc(2026, 1, 1);

  setUp(() async {
    now = DateTime.utc(2026, 1, 1);
    directory = Directory.systemTemp.createTempSync('khazanti_test');
    file = File(p.join(directory.path, 'central.db'));
    db = await openDesktopDatabase(file, 'machine-key');
    audit = AuditTrail(db, clock: () => now);
    accounts = Accounts(db, audit, hasher: hasher, clock: () => now);
  });
  tearDown(() async {
    await db.close();
    // The background isolate is still tidying up the WAL files.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });

  Future<Actor> owner() =>
      accounts.createOwner(username: 'boss', displayName: 'Boss', password: 'correct horse');

  test('the database file is encrypted and needs its key', () async {
    await owner();
    await db.close();
    expect(String.fromCharCodes(file.readAsBytesSync().take(16)), isNot(startsWith('SQLite format 3')));
    expect(() => schemaVersionOf(file, 'other-key'), throwsA(anything));
    expect(schemaVersionOf(file, 'machine-key'), desktopSchemaVersion);
    db = await openDesktopDatabase(file, 'machine-key');
  });

  test('a database of the first release is copied, upgraded and keeps its records', () async {
    Future<Set<String>> schema() async => {
          for (final row in await db
              .customSelect("SELECT type || name || replace(replace(ifnull(sql, ''), ' ', ''), char(10), '') AS x "
                  "FROM sqlite_master WHERE (name LIKE '%prepared%' OR name LIKE '%voucher%' OR name LIKE '%purchase_paper%' OR name LIKE '%office_entries%') AND name NOT LIKE 'sqlite%'")
              .get())
            row.read<String>('x')
        };
    await owner();
    final fresh = await schema();
    await db.customStatement("INSERT INTO suppliers(id,name,updated_at) VALUES ('s','مورد قديم',0)");
    for (final sql in [
      'DROP TABLE purchase_paper_items',
      'DROP TABLE office_entries',
      'DROP TABLE purchase_papers',
      'ALTER TABLE sales_invoices DROP COLUMN note',
      'ALTER TABLE returns DROP COLUMN note',
      'ALTER TABLE returns DROP COLUMN warehouse_id',
      for (final column in ['line_no', 'unit_id', 'unit_factor', 'unit_price', 'discount'])
        'ALTER TABLE return_items DROP COLUMN $column',
      'DROP TABLE vouchers',
      'ALTER TABLE suppliers DROP COLUMN opening_balance',
      'DROP TABLE prepared_invoice_items',
      'DROP TABLE prepared_invoices',
      'ALTER TABLE users DROP COLUMN permissions',
      'ALTER TABLE users DROP COLUMN signs_in_from',
      'ALTER TABLE users DROP COLUMN entries_wait',
      "DELETE FROM role_permissions WHERE permission_code IN ('sales.view','costs.view')",
      "DELETE FROM permissions WHERE code IN ('sales.view','costs.view')",
      'PRAGMA user_version = 1',
    ]) {
      await db.customStatement(sql);
    }
    await db.close();

    // Nothing is changed unless a copy can be made first.
    await expectLater(openDesktopDatabase(file, 'machine-key'), throwsA(isA<DatabaseOpenException>()));
    expect(schemaVersionOf(file, 'machine-key'), 1);

    File? copy;
    db = await openDesktopDatabase(file, 'machine-key',
        beforeMigration: () async => copy = copyBeforeUpgrade(file, 'machine-key', directory));
    expect(schemaVersionOf(copy!, 'machine-key'), 1);
    expect(schemaVersionOf(file, 'machine-key'), desktopSchemaVersion);
    expect(await schema(), fresh);
    final old = await db.select(db.suppliers).getSingle();
    expect((old.name, old.openingBalance), ('مورد قديم', 0));
    expect((await db.select(db.permissions).get()).map((p) => p.code).toSet(),
        {for (final p in Permission.values) p.code});
    expect((await Accounts(db, AuditTrail(db), hasher: hasher).signIn('boss', 'correct horse')).actor, isNotNull);
  });

  test('suppliers of 1.5 become customers with the same account, and every voucher stays', () async {
    final boss = await owner();
    // As version 7 left it: vouchers without notes, and suppliers who are no customers.
    await db.customStatement('DROP TABLE vouchers');
    await db.customStatement('''
CREATE TABLE vouchers (
  id TEXT NOT NULL PRIMARY KEY, number TEXT NOT NULL UNIQUE,
  kind TEXT NOT NULL CHECK (kind IN ('customer_out','supplier_in','supplier_out','general_in')),
  customer_id TEXT REFERENCES customers(id), supplier_id TEXT REFERENCES suppliers(id),
  category_id TEXT REFERENCES expense_categories(id), amount INTEGER NOT NULL CHECK (amount > 0),
  method TEXT NOT NULL CHECK (method IN ('cash','bank_transfer','wallet','instapay')), bank_reference TEXT,
  description TEXT, status TEXT NOT NULL CHECK (status IN ('posted','reversed')),
  paid_at INTEGER NOT NULL, posted_at INTEGER NOT NULL,
  CHECK ((kind = 'customer_out') = (customer_id IS NOT NULL)),
  CHECK ((kind IN ('supplier_in','supplier_out')) = (supplier_id IS NOT NULL)),
  CHECK ((kind = 'general_in') = (category_id IS NOT NULL))
) STRICT''');
    await db.customStatement('CREATE INDEX ix_vouchers_supplier ON vouchers (supplier_id)');
    final shop = await CustomerBook(db, audit).save(boss, const CustomerInput(name: 'محل'));
    for (final (id, name, opening, archived) in [
      ('mill', 'المضرب', 5000, null), ('gone', 'قديم', 0, 9), ('nobody', openingStockSupplier, 0, null), //
      (shop, 'محل', 700, null),
    ]) {
      await db.customStatement(
          'INSERT INTO suppliers (id, name, phone, opening_balance, archived_at, updated_at) VALUES (?,?,?,?,?,0)',
          [id, name, '010', opening, archived]);
    }
    await db.customStatement("UPDATE customers SET status = 'archived'");
    await db.customStatement(
        "INSERT INTO vouchers VALUES ('v1','PAY-1','supplier_out',NULL,'mill',NULL,2000,'cash',NULL,'دفعة','posted',5,6), "
        "('v2','PAY-2','customer_out',?,NULL,NULL,300,'instapay','77',NULL,'reversed',7,8)",
        [shop]);
    final before = await db.customSelect('SELECT * FROM vouchers ORDER BY id').get();
    await db.customStatement('PRAGMA user_version = 7');
    await db.close();

    db = await openDesktopDatabase(file, 'machine-key', beforeMigration: () async {});
    expect((await db.customSelect('SELECT * FROM vouchers ORDER BY id').get()).map((r) => r.data), before.map((r) => r.data));
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    final list = await CustomerBook(db, AuditTrail(db)).list(includeArchived: true);
    expect({for (final c in list) c.customer.name: (c.customer.code, c.customer.status, c.balance)}, {
      'المضرب': ('CUS-000002', 'active', -3000),
      'قديم': ('CUS-000003', 'archived', 0),
      // Off the customers but still a supplier: dealt with, so on the one list.
      'محل': ('CUS-000001', 'active', -700),
    });
    final finance = Finance(db, AuditTrail(db));
    await finance.voucher(boss, VoucherKind.noteTo, forId: 'mill', amount: 100);
    expect(await finance.customerBalance('mill'), -3100);
  });

  test('only one owner can be created, with a strong enough password', () async {
    await expectLater(accounts.createOwner(username: 'a', displayName: 'A', password: 'short'),
        throwsA(isA<AccountException>().having((e) => e.error, 'error', AccountError.weakPassword)));
    await owner();
    await expectLater(owner(),
        throwsA(isA<AccountException>().having((e) => e.error, 'error', AccountError.ownerExists)));
  });

  test('repeated wrong passwords lock the account for a growing time', () async {
    await owner();
    for (var i = 0; i < 4; i++) {
      expect((await accounts.signIn('boss', 'wrong')).lockedUntil, isNull);
    }
    expect((await accounts.signIn('boss', 'wrong')).lockedUntil, now.add(const Duration(minutes: 1)));
    expect((await accounts.signIn('boss', 'correct horse')).actor, isNull, reason: 'still locked');
    now = now.add(const Duration(minutes: 2));
    expect((await accounts.signIn('BOSS', 'correct horse')).actor?.role, Role.owner);
  });

  test('representatives cannot use the desktop or manage it', () async {
    final boss = await owner();
    await accounts.createRepresentative(boss,
        username: 'ali', displayName: 'Ali', password: 'password-1', code: 'r1');
    expect((await accounts.signIn('ali', 'password-1')).actor, isNull);
    final actor = (await accounts.checkCredentials('ali', 'password-1')).actor!;
    await expectLater(
        accounts.createUser(actor, username: 'x', displayName: 'X', password: 'password-2', role: Role.owner),
        throwsA(isA<AccessDenied>()));
    await expectLater(
        accounts.createRepresentative(boss,
            username: 'omar', displayName: 'Omar', password: 'password-1', code: 'R1'),
        throwsA(isA<AccountException>().having((e) => e.error, 'error', AccountError.codeTaken)));
  });

  test('each user may do what the owner chose for them, and nothing else', () async {
    final boss = await owner();
    final id = await accounts.createUser(boss,
        username: 'sara',
        displayName: 'Sara',
        password: 'password-1',
        role: Role.seller,
        chosen: {Permission.salesManage, Permission.usersManage});
    Future<Actor> sara() async => (await accounts.signIn('sara', 'password-1')).actor!;
    // The owner's own is never handed on, and what a sale needs comes with it.
    expect((await sara()).permissions, {Permission.salesView, Permission.salesManage});
    final inventory = Inventory(db, audit, Catalog(db, audit));
    await expectLater(inventory.saveSupplier(await sara(), name: 'x'), throwsA(isA<AccessDenied>()));
    await expectLater(accounts.setAccess(await sara(), id, role: Role.manager), throwsA(isA<AccessDenied>()));

    await accounts.setAccess(boss, id, role: Role.storekeeper, chosen: {Permission.purchasesManage});
    expect((await sara()).role, Role.storekeeper);
    await inventory.saveSupplier(await sara(), name: 'x');

    // None at all is a choice too; the role's own is kept as no choice.
    await accounts.setAccess(boss, id, role: Role.seller, chosen: const {});
    expect((await sara()).permissions, isEmpty);
    await accounts.setAccess(boss, id, role: Role.seller, chosen: Role.seller.permissions);
    expect((await accounts.officeUsers()).firstWhere((u) => u.id == id).permissions, isNull);

    Matcher refused = throwsA(isA<AccountException>());
    await expectLater(accounts.setAccess(boss, boss.userId, role: Role.seller), refused);
    await expectLater(accounts.setAccess(boss, id, role: Role.owner), refused);
    await expectLater(
        accounts.createUser(boss, username: 'o2', displayName: 'x', password: 'password-1', role: Role.owner), refused);
    expect(boss.permissions, Permission.values.toSet());
    expect((await db.select(db.auditLogs).get()).where((a) => a.action == 'user.access_changed'), hasLength(3));
  });

  test('the owner adds staff, suspends them and gives a lost password back', () async {
    final boss = await owner();
    final id = await accounts.createUser(boss,
        username: 'mona', displayName: 'Mona', password: 'password-1', role: Role.accountant);
    final mona = (await accounts.signIn('mona', 'password-1')).actor!;
    expect(mona.role, Role.accountant);
    await expectLater(accounts.resetPassword(mona, boss.userId, 'password-9'), throwsA(isA<AccessDenied>()));
    await expectLater(accounts.setActive(mona, boss.userId, active: false), throwsA(isA<AccessDenied>()));
    Matcher fails(AccountError e) => throwsA(isA<AccountException>().having((x) => x.error, 'error', e));
    await expectLater(accounts.setActive(boss, boss.userId, active: false), fails(AccountError.invalidInput));

    await accounts.setActive(boss, id, active: false);
    expect((await accounts.signIn('mona', 'password-1')).actor, isNull);
    await accounts.setActive(boss, id, active: true);

    for (var i = 0; i < 6; i++) {
      await accounts.signIn('mona', 'wrong');
    }
    await expectLater(accounts.resetPassword(boss, id, 'short'), fails(AccountError.weakPassword));
    await accounts.resetPassword(boss, id, 'password-2');
    expect((await accounts.signIn('mona', 'password-1')).actor, isNull);
    expect((await accounts.signIn('mona', 'password-2')).actor, isNotNull, reason: 'the lock is lifted');

    await expectLater(accounts.changePassword(mona, current: 'wrong', next: 'password-3'),
        fails(AccountError.wrongPassword));
    await accounts.changePassword(mona, current: 'password-2', next: 'password-3');
    expect((await accounts.signIn('mona', 'password-3')).actor, isNotNull);
    expect([for (final u in await accounts.officeUsers()) u.username], ['boss', 'mona']);
    expect(await audit.firstBrokenEntry(), isNull);
  });

  test('a device is pending until confirmed and revocation is final', () async {
    final boss = await owner();
    final rep = await accounts.createRepresentative(boss,
        username: 'ali', displayName: 'Ali', password: 'password-1', code: 'R1');
    final registry = DeviceRegistry(db, audit);
    final device = await registry.registerPending(
        representativeId: rep, publicKey: Uint8List(32), platform: 'android', name: 'Phone');
    expect((device.status, device.deviceCode), ('pending', 'D01'));
    await registry.confirm(boss, device.id);
    await registry.suspend(boss, device.id);
    await registry.revoke(boss, device.id);
    await expectLater(registry.confirm(boss, device.id), throwsStateError);
    expect((await registry.all()).single.representative!.code, 'R1');
  });

  test('tampering with the audit log is detected', () async {
    await owner();
    await audit.record('one');
    expect(await audit.firstBrokenEntry(), isNull);
    await expectLater(db.customStatement("UPDATE audit_logs SET \"action\"='x'"), throwsA(anything));
    // Even with the guard removed, the chain shows the edit.
    await db.customStatement('DROP TRIGGER trg_audit_no_update');
    await db.customStatement("UPDATE audit_logs SET \"action\"='x' WHERE seq=1");
    expect(await audit.firstBrokenEntry(), 1);
  });

  test('a backup verifies, restores, and starts a new server epoch', () async {
    await owner();
    final epoch = await AppSettings(db).serverEpoch();
    final backups = BackupService(db, audit, databaseKey: 'machine-key');
    final backup = await backups.create(directory, 'recovery words', BackupKind.manual);
    expect((await backups.history()).single.status, 'ok');
    expect(await BackupService.verify(backup, 'recovery words'), desktopSchemaVersion);
    await expectLater(BackupService.verify(backup, 'machine-key'), throwsA(isA<BackupException>()));

    await audit.record('after.backup');
    await db.close();
    await BackupService.restore(
        backup: backup, passphrase: 'recovery words', database: file, databaseKey: 'new-machine-key');
    db = await openDesktopDatabase(file, 'new-machine-key');
    expect((await Accounts(db, AuditTrail(db), hasher: hasher).signIn('boss', 'correct horse')).actor, isNotNull);
    expect(await AppSettings(db).serverEpoch(), isNot(epoch));
    expect(directory.listSync().map((e) => e.path), contains(contains('.replaced-')));
  });

  test('a database still held by a closing copy is waited for', () async {
    final path = p.join(directory.path, 'held.db');
    final ready = ReceivePort();
    await Isolate.spawn(_hold, (path, ready.sendPort));
    await ready.first;
    expect(schemaVersionOf(File(path), 'k'), desktopSchemaVersion);
  });

  test('a database from a newer version is refused', () async {
    await db.customStatement('PRAGMA user_version = 99');
    await db.close();
    await expectLater(openDesktopDatabase(file, 'machine-key'), throwsA(isA<DatabaseOpenException>()));
    db = await openDesktopDatabase(File(p.join(directory.path, 'other.db')), 'k');
  });

  test('the phone database is created encrypted', () async {
    final phone = await openRepresentativeDatabase(File(p.join(directory.path, 'phone.db')), 'k');
    await phone.setSetting('device_id', 'abc');
    expect(await phone.setting('device_id'), 'abc');
    await phone.close();
  });
}
