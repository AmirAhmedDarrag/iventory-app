import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

part 'desktop_database.g.dart';

const desktopSchemaVersion = 1;

@DriftDatabase(include: {'desktop.drift'})
class DesktopDatabase extends _$DesktopDatabase {
  DesktopDatabase(super.executor);

  /// Set from the licence by [Licensing.enforce]; the desktop app applies it at
  /// startup and every hour. False stops new documents, postings, trips and pairing,
  /// behind the activation page that then covers the screen.
  bool licensed = true;
  int? maxRepDevices;

  @override
  int get schemaVersion => desktopSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _seed();
        },
        onUpgrade: (m, from, to) async {
          // No released versions yet. Steps are added here, one per version.
          throw StateError('No migration from schema $from to $to');
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  Future<void> _seed() async {
    for (final p in Permission.values) {
      await into(permissions).insert(PermissionsCompanion.insert(code: p.code, description: p.code));
    }
    for (final role in Role.values) {
      await into(roles).insert(RolesCompanion.insert(
        id: role.code, code: role.code, nameAr: role.nameAr, nameEn: role.nameEn, isSystem: const Value(1),
      ));
      for (final p in role.permissions) {
        await into(rolePermissions)
            .insert(RolePermissionsCompanion.insert(roleId: role.code, permissionCode: p.code));
      }
    }
  }
}
