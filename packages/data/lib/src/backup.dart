import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';
import 'sqlite_library.dart';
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

/// What a backup holds, shown before it replaces anything.
typedef BackupContents = ({int schemaVersion, int? createdAt, int products, int customers, int invoices, int photos});

/// Encrypted, verified copies of the database. Backups use the recovery
/// passphrase, not the machine key, so they can be opened on another computer.
/// The photos received from phones travel inside the same encrypted file.
class BackupService {
  BackupService(this._db, this._audit,
      {required this.databaseKey, this.attachments, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  /// The folder of received photos, if this installation has one.
  final Directory? attachments;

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
      await _pack(temporary.path, passphrase, attachments?.path, now.millisecondsSinceEpoch);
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
      final db = openSqlite(path, mode: OpenMode.readOnly);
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
        db.dispose();
      }
    });
  }

  /// Checks the backup and counts what is in it, without changing anything.
  static Future<BackupContents> inspect(File file, String passphrase) async {
    final version = await verify(file, passphrase);
    final path = file.path;
    return Isolate.run(() {
      final db = openSqlite(path, mode: OpenMode.readOnly);
      try {
        unlockDatabase(db, passphrase);
        bool has(String table) =>
            db.select('SELECT 1 FROM sqlite_master WHERE name = ?', [table]).isNotEmpty;
        int count(String table) => db.select('SELECT count(*) AS n FROM $table').first['n'] as int;
        return (
          schemaVersion: version,
          createdAt: has('backup_manifest')
              ? db.select('SELECT created_at FROM backup_manifest').first['created_at'] as int
              : null,
          products: count('products'),
          customers: count('customers'),
          invoices: count('sales_invoices'),
          photos: has('backup_files') ? count('backup_files') : 0,
        );
      } finally {
        db.dispose();
      }
    });
  }

  /// Adds the manifest and the photos to the staged copy.
  static Future<void> _pack(String path, String passphrase, String? folder, int createdAt) => Isolate.run(() {
        final db = openSqlite(path);
        try {
          unlockDatabase(db, passphrase);
          db.execute('CREATE TABLE backup_manifest (created_at INTEGER NOT NULL)');
          db.execute('INSERT INTO backup_manifest VALUES (?)', [createdAt]);
          db.execute('CREATE TABLE backup_files (name TEXT PRIMARY KEY, bytes BLOB NOT NULL)');
          if (folder != null && Directory(folder).existsSync()) {
            for (final file in Directory(folder).listSync().whereType<File>()) {
              db.execute('INSERT INTO backup_files VALUES (?, ?)', [p.basename(file.path), file.readAsBytesSync()]);
            }
          }
        } finally {
          db.dispose();
        }
      });

  /// Writes the photos out, points the records at them and drops the extra tables.
  static Future<void> _unpack(String path, String key, String? folder) => Isolate.run(() {
        final db = openSqlite(path);
        try {
          unlockDatabase(db, key);
          if (db.select("SELECT 1 FROM sqlite_master WHERE name = 'backup_files'").isNotEmpty) {
            final names = [for (final row in db.select('SELECT name FROM backup_files')) row['name'] as String];
            if (folder != null) Directory(folder).createSync(recursive: true);
            for (final name in names) {
              // A name must never lead outside the folder.
              if (folder == null || p.basename(name) != name || name == '..' || name == '.') continue;
              final bytes = db.select('SELECT bytes FROM backup_files WHERE name = ?', [name]).first['bytes'];
              File(p.join(folder, name)).writeAsBytesSync(bytes as List<int>, flush: true);
              db.execute('UPDATE sync_attachments SET path = ? WHERE id = ?', [p.join(folder, name), name]);
            }
            db.execute('DROP TABLE backup_files');
            db.execute('DROP TABLE backup_manifest');
          }
        } finally {
          db.dispose();
        }
      });

  /// Puts a backup in place of [database], which must be closed. The replaced
  /// file is kept beside it, and a new server epoch is issued.
  static Future<void> restore(
      {required File backup,
      required String passphrase,
      required File database,
      required String databaseKey,
      Directory? attachments}) async {
    final version = await verify(backup, passphrase);
    if (version > desktopSchemaVersion) throw const BackupException('made by a newer application');
    final staged = File('${database.path}.restore');
    await backup.copy(staged.path);
    await _rekey(staged.path, from: passphrase, to: databaseKey);
    await _unpack(staged.path, databaseKey, attachments?.path);
    final epoch = const Uuid().v4();
    final path = staged.path;
    await Isolate.run(() {
      final db = openSqlite(path);
      try {
        unlockDatabase(db, databaseKey);
        db.execute(
            'INSERT INTO application_settings("key", value, updated_at) VALUES (\'server_epoch\', ?, ?) '
            'ON CONFLICT("key") DO UPDATE SET value = excluded.value, updated_at = excluded.updated_at',
            [epoch, DateTime.now().toUtc().millisecondsSinceEpoch]);
      } finally {
        db.dispose();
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
        final db = openSqlite(path);
        try {
          unlockDatabase(db, from);
          db.execute('PRAGMA rekey = ${sqlText(to)}');
        } finally {
          db.dispose();
        }
      });
}
