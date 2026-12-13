import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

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
  // The first read is what actually tests the key.
  db.select('SELECT count(*) FROM sqlite_master');
}

int schemaVersionOf(File file, String key) {
  final db = sqlite3.open(file.path);
  try {
    unlockDatabase(db, key);
    return db.userVersion;
  } finally {
    db.close();
  }
}

QueryExecutor _executor(File file, String key) => NativeDatabase.createInBackground(file, setup: (db) {
      unlockDatabase(db, key);
      db.execute('PRAGMA journal_mode = WAL');
      db.execute('PRAGMA synchronous = FULL');
      db.execute('PRAGMA busy_timeout = 5000');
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

Future<RepresentativeDatabase> openRepresentativeDatabase(File file, String key) async {
  final database = RepresentativeDatabase(_executor(file, key));
  await database.customSelect('SELECT 1').get();
  return database;
}
