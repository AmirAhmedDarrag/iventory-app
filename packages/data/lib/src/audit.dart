import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import 'desktop_database.dart';

/// Append-only log where each entry includes the hash of the one before it, so
/// an edited or removed entry is detectable.
class AuditTrail {
  AuditTrail(this._db, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DesktopDatabase _db;
  final DateTime Function() _clock;

  Future<void> record(String action,
      {String? userId, String? deviceId, String? entity, String? entityId, Map<String, Object?>? detail}) {
    return _db.transaction(() async {
      final last = await (_db.select(_db.auditLogs)
            ..orderBy([(t) => OrderingTerm.desc(t.seq)])
            ..limit(1))
          .getSingleOrNull();
      final at = _clock().toUtc().millisecondsSinceEpoch;
      final previous = last?.hash ?? '';
      final detailJson = detail == null ? null : jsonEncode(detail);
      await _db.into(_db.auditLogs).insert(AuditLogsCompanion.insert(
            at: at,
            userId: Value(userId),
            deviceId: Value(deviceId),
            action: action,
            entity: Value(entity),
            entityId: Value(entityId),
            detailJson: Value(detailJson),
            prevHash: previous,
            hash: _hash([previous, at, userId, deviceId, action, entity, entityId, detailJson]),
          ));
    });
  }

  /// The sequence number of the first entry that does not check out, or null.
  Future<int?> firstBrokenEntry() async {
    var previous = '';
    final entries = await (_db.select(_db.auditLogs)..orderBy([(t) => OrderingTerm.asc(t.seq)])).get();
    for (final e in entries) {
      final expected =
          _hash([previous, e.at, e.userId, e.deviceId, e.action, e.entity, e.entityId, e.detailJson]);
      if (e.prevHash != previous || e.hash != expected) return e.seq;
      previous = e.hash;
    }
    return null;
  }

  static String _hash(List<Object?> fields) => sha256.convert(utf8.encode(jsonEncode(fields))).toString();
}
