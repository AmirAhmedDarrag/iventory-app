import 'dart:io';

import 'package:khazanti_data/khazanti_data.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A backup made on one computer and restored on another, in separate folders
/// with different machine keys.
void main() {
  late Directory old, fresh;
  const hasher = PasswordHasher(memoryKiB: 1024, iterations: 1);

  setUp(() {
    old = Directory.systemTemp.createTempSync('khazanti-old');
    fresh = Directory.systemTemp.createTempSync('khazanti-new');
  });
  tearDown(() {
    old.deleteSync(recursive: true);
    fresh.deleteSync(recursive: true);
  });

  test('records and photos move to the new computer; the passphrase is required', () async {
    final db = await openDesktopDatabase(File(p.join(old.path, 'khazanti.db')), 'old-machine');
    final audit = AuditTrail(db);
    final owner = await Accounts(db, audit, hasher: hasher)
        .createOwner(username: 'boss', displayName: 'Boss', password: 'correct horse');
    await CustomerBook(db, audit).save(owner, const CustomerInput(name: 'محل'));
    final photos = Directory(p.join(old.path, 'attachments'))..createSync();
    File(p.join(photos.path, 'photo-1')).writeAsBytesSync([1, 2, 3]);

    final backup = await BackupService(db, audit, databaseKey: 'old-machine', attachments: photos)
        .create(Directory(p.join(old.path, 'backups')), 'recovery words', BackupKind.manual);
    await db.close();

    final contents = await BackupService.inspect(backup, 'recovery words');
    expect((contents.customers, contents.photos, contents.createdAt != null), (1, 1, true));
    await expectLater(BackupService.inspect(backup, 'wrong'), throwsA(isA<BackupException>()));

    final target = File(p.join(fresh.path, 'khazanti.db'));
    final restoredPhotos = Directory(p.join(fresh.path, 'attachments'));
    await BackupService.restore(
        backup: backup,
        passphrase: 'recovery words',
        database: target,
        databaseKey: 'new-machine',
        attachments: restoredPhotos);

    expect(File(p.join(restoredPhotos.path, 'photo-1')).readAsBytesSync(), [1, 2, 3]);
    final moved = await openDesktopDatabase(target, 'new-machine');
    addTearDown(moved.close);
    expect((await CustomerBook(moved, AuditTrail(moved)).list()).single.customer.name, 'محل');
    final extra = await moved.customSelect("SELECT name FROM sqlite_master WHERE name LIKE 'backup\\_f%' ESCAPE '\\' "
        "OR name = 'backup_manifest'").get();
    expect(extra, isEmpty);
    expect(await AuditTrail(moved).firstBrokenEntry(), isNull);
  });
}
