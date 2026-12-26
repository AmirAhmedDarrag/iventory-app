import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:uuid/uuid.dart';

import 'accounts.dart';
import 'audit.dart';
import 'desktop_database.dart';

enum RecordError { required, duplicate, invalid, inUse, notFound, insufficientStock }

/// What became of something that was removed: gone, or only off the lists
/// because records still name it.
enum Removal { deleted, archived }

class RecordException implements Exception {
  const RecordException(this.error, [this.field]);
  final RecordError error;
  final String? field;
  @override
  String toString() => 'RecordException(${error.name}${field == null ? '' : ', $field'})';
}

/// The licence does not allow new work, or no more phones.
class LicenseBlocked implements Exception {
  const LicenseBlocked({this.deviceLimit = false});
  final bool deviceLimit;
  @override
  String toString() => 'LicenseBlocked(${deviceLimit ? 'deviceLimit' : 'inactive'})';
}

/// What every repository of business records needs.
abstract class Repository {
  Repository(this.db, this.audit, {DateTime Function()? clock}) : clock = clock ?? DateTime.now;

  final DesktopDatabase db;
  final AuditTrail audit;
  final DateTime Function() clock;

  int get now => clock().toUtc().millisecondsSinceEpoch;
  String newId() => const Uuid().v7();

  /// Checks the permission, then runs [body] and its audit entry atomically.
  Future<T> change<T>(Actor actor, Permission permission, Future<T> Function() body) async {
    requirePermission(actor.role, permission);
    if (!db.licensed) throw const LicenseBlocked();
    return db.transaction(body);
  }

  Future<void> log(Actor actor, String action, String entity, String id, [Map<String, Object?>? detail]) =>
      audit.record(action, userId: actor.userId, entity: entity, entityId: id, detail: detail);

  /// Runs [body], which deletes something no record should need. Answers false,
  /// with nothing changed, when a record still names it.
  Future<bool> deleteUnused(Future<void> Function() body) async {
    try {
      await db.transaction(body, requireNew: true);
      return true;
    } on Exception catch (e) {
      if (!e.toString().contains('FOREIGN KEY constraint failed')) rethrow;
      return false;
    }
  }

  /// Whether a paired phone still holds the lists it was given. It may yet send
  /// a record naming something that has been removed here since.
  Future<bool> phonesOut() async => (await (db.select(db.registeredDevices)
            ..where((d) => d.status.isIn(const ['active', 'suspended']))
            ..limit(1))
          .get())
      .isNotEmpty;

  /// Next number of a desktop document. Call inside the transaction that uses it,
  /// so a failed document does not leave a gap.
  Future<String> nextNumber(String sequence, String prefix) async {
    final row = await db.customSelect(
      'INSERT INTO document_sequences (name, next_value) VALUES (?, 2) '
      'ON CONFLICT(name) DO UPDATE SET next_value = next_value + 1 '
      'RETURNING next_value - 1 AS n',
      variables: [Variable.withString(sequence)],
    ).getSingle();
    return '$prefix-${row.read<int>('n').toString().padLeft(6, '0')}';
  }

  static String need(String? value, String field) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) throw RecordException(RecordError.required, field);
    return trimmed;
  }

  static String? optional(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  static void atLeast(int value, int minimum, String field) {
    if (value < minimum) throw RecordException(RecordError.invalid, field);
  }
}
