import 'package:drift/native.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:test/test.dart';

/// The integrity rules the database enforces on its own.
void main() {
  useBundledSqlite();
  late DesktopDatabase db;

  setUp(() async {
    db = DesktopDatabase(NativeDatabase.memory());
    for (final sql in [
      "INSERT INTO users(id,username,display_name,password_hash,role_id,created_at,updated_at) VALUES ('u','a','A','x','owner',0,0)",
      "INSERT INTO units VALUES ('pc','قطعة','Piece','pc',0)",
      "INSERT INTO products(id,sku,name_ar,base_unit_id,status,created_at,updated_at) VALUES ('p','S1','منتج','pc','active',0,0)",
      "INSERT INTO batches VALUES ('b','p','-',NULL,0)",
      "INSERT INTO suppliers(id,name,updated_at) VALUES ('s','S',0)",
      "INSERT INTO warehouses(id,code,name,updated_at) VALUES ('w','W1','Main',0)",
      "INSERT INTO stock_accounts(id,kind,bucket,supplier_id) VALUES ('sup','supplier','external','s')",
      "INSERT INTO stock_accounts(id,kind,bucket,warehouse_id) VALUES ('wh','warehouse','sellable','w')",
      "INSERT INTO inventory_movements VALUES ('m1','receive','p','b',10,'sup','wh',NULL,'t','1',NULL,0,0,'u')",
    ]) {
      await db.customStatement(sql);
    }
  });
  tearDown(() => db.close());

  Future<int> scalar(String sql) async => (await db.customSelect(sql).getSingle()).data.values.first! as int;
  Future<void> refused(String sql, String reason) => expectLater(
      db.customStatement(sql), throwsA(predicate((e) => e.toString().contains(reason), 'mentions $reason')));

  test('a movement updates both balances', () async {
    expect(await scalar("SELECT qty FROM stock_balances WHERE account_id='wh'"), 10);
    expect(await scalar("SELECT qty FROM stock_balances WHERE account_id='sup'"), -10);
  });

  test('stock cannot be overdrawn and the failed movement leaves no trace', () async {
    await refused(
        "INSERT INTO inventory_movements VALUES ('m2','transfer','p','b',11,'wh','sup',NULL,'t','2',NULL,0,0,'u')",
        'insufficient_stock');
    expect(await scalar('SELECT count(*) FROM inventory_movements'), 1);
    expect(await scalar("SELECT qty FROM stock_balances WHERE account_id='wh'"), 10);
  });

  test('the ledger is append-only', () async {
    await refused('UPDATE inventory_movements SET qty=1', 'append_only');
    await refused('DELETE FROM inventory_movements', 'append_only');
  });

  test('submitted operations are immutable and numbered once per device', () async {
    for (final sql in [
      "INSERT INTO representatives(id,code,user_id,updated_at) VALUES ('rep','R1','u',0)",
      "INSERT INTO registered_devices(id,device_code,public_key,platform,name,status,paired_at) VALUES ('d','D1',x'00','android','phone','active',0)",
      "INSERT INTO sync_operations VALUES ('o','d','rep',NULL,1,'expense',1,0,0,'{}','h',x'00','received',0)",
    ]) {
      await db.customStatement(sql);
    }
    await refused("UPDATE sync_operations SET payload='x'", 'immutable');
    await db.customStatement("UPDATE sync_operations SET state='rejected'");
    await refused(
        "INSERT INTO sync_operations VALUES ('o2','d','rep',NULL,1,'expense',1,0,0,'{}','h',x'00','received',0)",
        'UNIQUE');
  });

  test('a rejection needs a reason and discrepancies block approval', () async {
    for (final sql in [
      "INSERT INTO representatives(id,code,user_id,updated_at) VALUES ('rep','R1','u',0)",
      "INSERT INTO approval_requests(id,subject_type,subject_id,status,created_at) VALUES ('a','t','1','open',0)",
      "INSERT INTO trips VALUES ('t','T1','rep','w',NULL,'2026-01-01','settling',NULL,NULL,0)",
      "INSERT INTO daily_settlements(id,number,representative_id,trip_id,status,expected_cash) VALUES ('ds','1','rep','t','under_review',100)",
      "INSERT INTO settlement_discrepancies(id,settlement_id,kind,difference) VALUES ('x','ds','cash',-5)",
    ]) {
      await db.customStatement(sql);
    }
    await refused("INSERT INTO approval_actions VALUES ('aa','a','reject','  ','u',0)", 'CHECK');
    await refused("UPDATE daily_settlements SET status='approved'", 'unresolved_discrepancy');
    await db.customStatement(
        "UPDATE settlement_discrepancies SET explanation='short', resolution='charge_representative'");
    await db.customStatement("UPDATE daily_settlements SET status='approved'");
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });
}
