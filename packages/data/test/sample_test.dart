import 'package:drift/drift.dart' show Variable;
import 'package:khazanti_data/khazanti_data.dart';
import 'package:test/test.dart';

void main() {
  useBundledSqlite();
  test('the sample office has a fortnight of work and staff who can sign in', () async {
    final db = memoryDesktop();
    addTearDown(db.close);
    await fillSampleWork(db,
        arabic: true, business: 'تجربة', hasher: const PasswordHasher(memoryKiB: 64, iterations: 1));
    final accounts = Accounts(db, AuditTrail(db));
    final users = await accounts.officeUsers();
    expect(users.map((u) => u.roleId).toSet(), {'owner', 'seller', 'storekeeper', 'accountant'});
    for (final user in users) {
      expect((await accounts.signIn(user.username, sampleOfficePassword)).actor, isNotNull, reason: user.username);
    }
    final owner = (await accounts.signIn('sample-office', sampleOfficePassword)).actor!;
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final sales = await Reports(db).run(owner, ReportKind.sales,
        from: DateTime.now().subtract(const Duration(days: 30)), to: tomorrow);
    final days = {
      for (final row in sales.rows) DateTime.fromMillisecondsSinceEpoch(row[1]! as int).toIso8601String().substring(0, 10)
    };
    expect(days.length, greaterThan(12));
    final late = await db.customSelect('SELECT count(*) AS n FROM sales_invoices WHERE issued_at > ?1 OR posted_at > ?1',
        variables: [Variable.withInt(DateTime.now().millisecondsSinceEpoch)]).getSingle();
    expect(late.read<int>('n'), 0);
  });
}
