import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

part 'desktop_database.g.dart';

const desktopSchemaVersion = 7;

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
          // One step per version, each for a database that had the one before.
          if (from < 2) {
            await m.createTable(preparedInvoices);
            await m.createIndex(ixPreparedTrip);
            await m.createTable(preparedInvoiceItems);
          }
          if (from < 3) {
            // Collections may also be paid by e-wallet or InstaPay: the table is rebuilt
            // with the wider list. Nothing else is touched, and nothing is lost.
            await customStatement('PRAGMA foreign_keys = OFF');
            await customStatement('''
CREATE TABLE collections_new (
  id TEXT NOT NULL PRIMARY KEY, number TEXT NOT NULL UNIQUE, op_id TEXT UNIQUE REFERENCES sync_operations(op_id),
  customer_id TEXT NOT NULL REFERENCES customers(id), representative_id TEXT REFERENCES representatives(id),
  amount INTEGER NOT NULL CHECK (amount > 0),
  method TEXT NOT NULL CHECK (method IN ('cash','bank_transfer','wallet','instapay')), bank_reference TEXT,
  status TEXT NOT NULL CHECK (status IN ('pending_review','posted','rejected','reversed')),
  collected_at INTEGER NOT NULL, posted_at INTEGER
) STRICT''');
            await customStatement('INSERT INTO collections_new SELECT id, number, op_id, customer_id, representative_id, '
                'amount, method, bank_reference, status, collected_at, posted_at FROM collections');
            await customStatement('DROP TABLE collections');
            await customStatement('ALTER TABLE collections_new RENAME TO collections');
          }
          if (from < 4) {
            await m.addColumn(suppliers, suppliers.openingBalance);
            await m.createTable(vouchers);
            await m.createIndex(ixVouchersSupplier);
          }
          if (from < 5) {
            await m.addColumn(users, users.permissions);
            await _seed();
          }
          if (from < 6) await m.addColumn(users, users.signsInFrom);
          if (from < 7) {
            await m.addColumn(salesInvoices, salesInvoices.note);
            await m.addColumn(returns, returns.warehouseId);
            await m.addColumn(returns, returns.note);
            for (final column in [
              returnItems.lineNo,
              returnItems.unitId,
              returnItems.unitFactor,
              returnItems.unitPrice,
              returnItems.discount,
            ]) {
              await m.addColumn(returnItems, column);
            }
            await m.createTable(purchasePapers);
            await m.createIndex(ixPurchasePapersSupplier);
            await m.createTable(purchasePaperItems);
            await m.addColumn(users, users.entriesWait);
            await m.createTable(officeEntries);
            await m.createIndex(ixOfficeEntriesState);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  /// The roles and permissions this version knows, in place of those of an older one.
  Future<void> _seed() async {
    await delete(rolePermissions).go();
    for (final p in Permission.values) {
      await into(permissions)
          .insertOnConflictUpdate(PermissionsCompanion.insert(code: p.code, description: p.code));
    }
    for (final role in Role.values) {
      await into(roles).insertOnConflictUpdate(RolesCompanion.insert(
        id: role.code, code: role.code, nameAr: role.nameAr, nameEn: role.nameEn, isSystem: const Value(1),
      ));
      for (final p in role.permissions) {
        await into(rolePermissions)
            .insert(RolePermissionsCompanion.insert(roleId: role.code, permissionCode: p.code));
      }
    }
  }
}
