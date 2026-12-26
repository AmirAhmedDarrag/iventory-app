import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'audit.dart';
import 'desktop_database.dart';
import 'entering.dart';
import 'entry_review.dart';
import 'inbox.dart' show SubmittedOperation;
import 'records.dart';
import 'running_entry.dart';

/// `accepted`; `held` until somebody approves it; `refused` with a code that
/// [refusalOf] reads, and the reason when somebody gave one; or `later` when the
/// desktop takes nothing now and the phone is to keep it.
typedef EntryAnswer = ({String result, String? code, String? reason});

EntryAnswer _answer(String result, [String? code, String? reason]) => (result: result, code: code, reason: reason);

/// The desktop's side of what office users enter on their phones: each entry is
/// carried out here by the same rules as if they had sat at the desktop, once
/// however often it comes, and kept with what became of it.
class EntryDesk {
  EntryDesk(this._db, this._audit, this._entering, {DateTime Function()? clock, this.onError})
      : _clock = clock ?? DateTime.now;

  final DesktopDatabase _db;
  final AuditTrail _audit;
  final Entering _entering;
  final DateTime Function() _clock;

  /// Told of what no rule explains.
  final void Function(Object error, StackTrace stack)? onError;

  static const later = 'later';

  /// [op] has been checked against the signature of [device], whose user [user]
  /// is, as they stand now. The answer is given after it is stored.
  Future<EntryAnswer> accept(RegisteredDevice device, User user, SubmittedOperation op) => _db.transaction(() async {
        final old =
            await (_db.select(_db.officeEntries)..where((e) => e.opId.equals(op.opId))).getSingleOrNull();
        if (old != null && (old.payloadSha256 != op.payloadSha256 || old.deviceId != device.id || old.type != op.type)) {
          await _audit.record('security.tampered_duplicate', deviceId: device.id, entity: 'entry', entityId: op.opId);
          return _answer(EntryState.refused, 'tampered');
        }
        // The answer was lost on the way, or somebody has decided. What was
        // refused by a rule is tried again: that is why it comes again.
        if (old != null && (old.state != EntryState.refused || EntryState.ended.contains(old.code))) return _of(old);
        if (!_db.licensed) return _answer(later, 'license');

        final now = _clock().toUtc().millisecondsSinceEpoch;
        final entry = OfficeEntry(
            opId: op.opId,
            deviceId: device.id,
            userId: user.id,
            deviceSeq: op.deviceSeq,
            type: op.type,
            schemaVersion: op.schemaVersion,
            deviceCreatedAt: op.createdAt,
            receivedAt: now,
            payload: op.payload,
            payloadSha256: op.payloadSha256,
            signature: op.signature,
            state: EntryState.accepted);
        String? code;
        var state = EntryState.accepted;
        try {
          if (op.schemaVersion != Entering.version) throw const MalformedEntry('version');
          _checkNumbers(op.payload, device.deviceCode);
          if (EntryReview.waits(user, op.type)) {
            state = EntryState.held;
          } else {
            await _db.transaction(() => _entering.review.carryOut(entry, user), requireNew: true);
          }
        } on LicenseBlocked {
          return _answer(later, 'license');
        } catch (error, stack) {
          code = refusalCode(error);
          if (code == null) {
            onError?.call(error, stack);
            code = 'internal';
          }
          state = EntryState.refused;
        }
        await _db.into(_db.officeEntries).insertOnConflictUpdate(entry.copyWith(state: state, code: Value(code)));
        await _db.customStatement(
            'UPDATE registered_devices SET last_sync_at = ?, last_device_seq = max(last_device_seq, ?) WHERE id = ?',
            [now, op.deviceSeq, device.id]);
        await _audit.record('entry.$state',
            userId: user.id, deviceId: device.id, entity: 'entry', entityId: op.opId);
        return _answer(state, code);
      });

  static EntryAnswer _of(OfficeEntry e) => _answer(e.state, e.code, e.reason);

  /// How those of [opIds] stand that came from [deviceId]. One that is missing
  /// never came, or went with a backup that was put back.
  Future<Map<String, EntryAnswer>> standing(String deviceId, List<String> opIds) async => {
        for (final e in await (_db.select(_db.officeEntries)
              ..where((e) => e.deviceId.equals(deviceId) & e.opId.isIn(opIds)))
            .get())
          e.opId: _of(e)
      };

  /// A phone gives numbers in its own series only.
  static void _checkNumbers(String payload, String deviceCode) {
    final Object? json;
    try {
      json = jsonDecode(payload);
    } on FormatException {
      throw const MalformedEntry();
    }
    final own = RegExp('^[A-Z]{3}-${RegExp.escape(deviceCode)}[A-Z]?-\\d{6,9}\$');
    if (json case {'numbers': final Map<String, Object?> numbers}
        when numbers.values.every((v) => v is List<Object?> && v.every((n) => n is String && own.hasMatch(n)))) {
      return;
    }
    throw const MalformedEntry('numbers');
  }
}

/// Why an entry could not be carried out, to be sent to its phone; null when no
/// rule of the program says so.
String? refusalCode(Object error) => switch (error) {
      RecordException(:final error, :final field) => 'record.${error.name}${field == null ? '' : '.$field'}',
      AccessDenied() => 'denied',
      EntryConflict(:final fields) => ['conflict', ...fields].join('.'),
      MalformedEntry(what: 'version') => 'version',
      MalformedEntry() || FormatException() => 'malformed',
      // It names something that is not here: removed, or itself refused.
      StateError() => EntryReview.missing,
      _ when '$error'.contains('FOREIGN KEY constraint failed') => EntryReview.missing,
      _ when '$error'.contains('UNIQUE constraint failed') => 'record.${RecordError.duplicate.name}',
      _ => null,
    };

/// The same refusal as the desktop's own pages would have met, or null.
Object? refusalOf(String? code) {
  if (code == 'denied') return const AccessDenied(Permission.salesManage);
  if (code == null) return null;
  final parts = code.split('.');
  if (parts.first == 'conflict') return EntryConflict(parts.sublist(1));
  if (parts.first != 'record') return null;
  final error = RecordError.values.asNameMap()[parts[1]];
  return error == null ? null : RecordException(error, parts.length > 2 ? parts.sublist(2).join('.') : null);
}
