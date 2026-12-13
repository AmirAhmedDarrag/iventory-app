import 'package:drift/drift.dart';

part 'representative_database.g.dart';

@DriftDatabase(include: {'representative.drift'})
class RepresentativeDatabase extends _$RepresentativeDatabase {
  RepresentativeDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async => throw StateError('No migration from schema $from to $to'),
        beforeOpen: (details) async => customStatement('PRAGMA foreign_keys = ON'),
      );

  Future<String?> setting(String key) async {
    final row = await (select(localSettings)..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> setSetting(String key, String value) =>
      into(localSettings).insertOnConflictUpdate(LocalSettingsCompanion.insert(key: key, value: value));
}
