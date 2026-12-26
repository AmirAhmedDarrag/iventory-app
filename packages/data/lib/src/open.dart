import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';
import 'sqlite_library.dart';

import 'desktop_database.dart';
import 'representative_database.dart';

class DatabaseOpenException implements Exception {
  const DatabaseOpenException(this.reason);
  final String reason;
  @override
  String toString() => 'DatabaseOpenException: $reason';
}

String sqlText(String value) => "'${value.replaceAll("'", "''")}'";

/// Unlocks an encrypted database and refuses to continue without encryption.
void unlockDatabase(Database db, String key) {
  if (db.select('PRAGMA cipher').isEmpty) {
    throw const DatabaseOpenException('This build of SQLite has no encryption support.');
  }
  db.execute('PRAGMA key = ${sqlText(key)}');
  // A copy that is just closing may still hold the file, on Windows above all.
  db.execute('PRAGMA busy_timeout = 5000');
  // The first read is what actually tests the key.
  db.select('SELECT count(*) FROM sqlite_master');
}

int schemaVersionOf(File file, String key) {
  final db = openSqlite(file.path);
  try {
    unlockDatabase(db, key);
    return db.userVersion;
  } finally {
    db.dispose();
  }
}

QueryExecutor _executor(File file, String key) => NativeDatabase.createInBackground(file, isolateSetup: useBundledSqlite, setup: (db) {
      unlockDatabase(db, key);
      db.execute('PRAGMA journal_mode = WAL');
      db.execute('PRAGMA synchronous = FULL');
    });

/// Opens the central database. [beforeMigration] must produce a verified backup;
/// it runs only when an existing database is about to be upgraded.
Future<DesktopDatabase> openDesktopDatabase(File file, String key,
    {Future<void> Function()? beforeMigration}) async {
  if (file.existsSync()) {
    final version = schemaVersionOf(file, key);
    if (version > desktopSchemaVersion) {
      throw const DatabaseOpenException('The database was written by a newer version of the application.');
    }
    if (version > 0 && version < desktopSchemaVersion) {
      if (beforeMigration == null) {
        throw const DatabaseOpenException('A backup is required before upgrading the database.');
      }
      await beforeMigration();
    }
  }
  final database = DesktopDatabase(_executor(file, key));
  await database.customSelect('SELECT 1').get();
  return database;
}

/// A copy of the closed database as it is before an upgrade, still locked with
/// its own key, checked by opening it. Answers the copy.
File copyBeforeUpgrade(File file, String key, Directory directory) {
  directory.createSync(recursive: true);
  final int version;
  final source = openSqlite(file.path);
  try {
    unlockDatabase(source, key);
    version = source.userVersion;
    // Everything still in the log goes into the one file that is copied.
    source.execute('PRAGMA wal_checkpoint(TRUNCATE)');
  } finally {
    source.dispose();
  }
  final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
  final copy = file.copySync('${directory.path}${Platform.pathSeparator}before-upgrade-v$version-$stamp.db');
  final check = openSqlite(copy.path, mode: OpenMode.readOnly);
  try {
    unlockDatabase(check, key);
    if (check.userVersion != version || check.select('PRAGMA quick_check').single.values.first != 'ok') {
      throw const DatabaseOpenException('The copy made before upgrading cannot be read.');
    }
  } finally {
    check.dispose();
  }
  return copy;
}

Future<RepresentativeDatabase> openRepresentativeDatabase(File file, String key) async {
  final database = RepresentativeDatabase(_executor(file, key));
  await database.customSelect('SELECT 1').get();
  return database;
}
