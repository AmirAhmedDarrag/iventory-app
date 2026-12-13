import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:khazanti_data/khazanti_data.dart' show unlockDatabase;

part 'database.g.dart';

@DriftDatabase(include: {'admin.drift'})
class AdminDatabase extends _$AdminDatabase {
  AdminDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (details) async => customStatement('PRAGMA foreign_keys = ON'),
      );
}

/// The licence records, encrypted with a key held by the phone's secure store.
AdminDatabase openAdminDatabase(File file, String key) =>
    AdminDatabase(NativeDatabase.createInBackground(file, setup: (db) {
      unlockDatabase(db, key);
      db.execute('PRAGMA synchronous = FULL');
    }));
