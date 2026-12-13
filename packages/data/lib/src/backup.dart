import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';
import 'package:uuid/uuid.dart';

import 'audit.dart';
import 'desktop_database.dart';
import 'open.dart';

enum BackupKind {
  daily('daily'),
  manual('manual'),
  preMigration('pre_migration'),
  preUpdate('pre_update'),
  preRestore('pre_restore');

  const BackupKind(this.code);
  final String code;
}

class BackupException implements Exception {
  const BackupException(this.reason);
  final String reason;
  @override
  String toString() => 'BackupException: $reason';
}

/// Encrypted, verified copies of the database. Backups use the recovery
/// passphrase, not the machine key, so they can be opened on another computer.
class BackupService {
  BackupService(this._db, this._audit, {required this.databaseKey, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DesktopDatabase _db;
  final AuditTrail _audit;
  final String databaseKey;
  final DateTime Function() _clock;

  static const extension = '.kzbackup';

  Future<File> create(Directory directory, String passphrase, BackupKind kind) async {
    await directory.create(recursive: true);
    final now = _clock().toUtc();
    final stamp = now.toIso8601String().replaceAll(RegExp(r'[:.]'), '-');
    final target = File(p.join(directory.path, 'khazanti-$stamp-${kind.code}$extension'));
    final temporary = File('${target.path}.part');
    try {
      if (temporary.existsSync()) temporary.deleteSync();
      // A consistent snapshot through SQLite itself; the live file is never copied.
      await _db.customStatement('VACUUM INTO ${sqlText(temporary.path)}');
      await _rekey(temporary.path, from: databaseKey, to: passphrase);
      await verify(temporary, passphrase);
      final digest = (await sha256.bind(temporary.openRead()).first).toString();
      await temporary.rename(target.path);
      await _db.into(_db.backupHistory).insert(BackupHistoryCompanion.insert(
            id: const Uuid().v7(),
            createdAt: now.millisecondsSinceEpoch,
            kind: kind.code,
            path: target.path,
            sizeBytes: target.lengthSync(),
            sha256: digest,
            schemaVersion: desktopSchemaVersion,
            verifiedAt: Value(now.millisecondsSinceEpoch),
            status: 'ok',
          ));
      await _audit.record('backup.created', detail: {'kind': kind.code});
      return target;
    } finally {
      if (temporary.existsSync()) temporary.deleteSync();
    }
  }

  Future<List<BackupHistoryData>> history() =>
      (_db.select(_db.backupHistory)..orderBy([(b) => OrderingTerm.desc(b.createdAt)])).get();

  /// Opens the backup with the passphrase and checks it. Returns its schema version.
  static Future<int> verify(File file, String passphrase) {
    final path = file.path;
    return Isolate.run(() {
      final db = sqlite3.open(path, mode: OpenMode.readOnly);
      try {
        unlockDatabase(db, passphrase);
        if (db.select('PRAGMA integrity_check').first.values.first != 'ok') {
          throw const BackupException('integrity check failed');
        }
        if (db.select('PRAGMA foreign_key_check').isNotEmpty) {
          throw const BackupException('broken references');
        }
        return db.userVersion;
      } on SqliteException {
        throw const BackupException('wrong passphrase or damaged file');
      } finally {
        db.close();
      }
    });
  }

  /// Puts a backup in place of [database], which must be closed. The replaced
  /// file is kept beside it, and a new server epoch is issued.
  static Future<void> restore(
      {required File backup,
      required String passphrase,
      required File database,
      required String databaseKey}) async {
    final version = await verify(backup, passphrase);
    if (version > desktopSchemaVersion) throw const BackupException('made by a newer application');
    final staged = File('${database.path}.restore');
    await backup.copy(staged.path);
    await _rekey(staged.path, from: passphrase, to: databaseKey);
    final epoch = const Uuid().v4();
    final path = staged.path;
    await Isolate.run(() {
      final db = sqlite3.open(path);
      try {
        unlockDatabase(db, databaseKey);
        db.execute(
            'INSERT INTO application_settings("key", value, updated_at) VALUES (\'server_epoch\', ?, ?) '
            'ON CONFLICT("key") DO UPDATE SET value = excluded.value, updated_at = excluded.updated_at',
            [epoch, DateTime.now().toUtc().millisecondsSinceEpoch]);
      } finally {
        db.close();
      }
    });
    if (database.existsSync()) {
      final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
      await database.rename('${database.path}.replaced-$stamp');
    }
    for (final suffix in ['-wal', '-shm']) {
      final stale = File('${database.path}$suffix');
      if (stale.existsSync()) stale.deleteSync();
    }
    await staged.rename(database.path);
  }

  static Future<void> _rekey(String path, {required String from, required String to}) => Isolate.run(() {
        final db = sqlite3.open(path);
        try {
          unlockDatabase(db, from);
          db.execute('PRAGMA rekey = ${sqlText(to)}');
        } finally {
          db.close();
        }
      });
}
