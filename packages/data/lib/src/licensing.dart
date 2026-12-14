/// The desktop's side of licensing: naming this computer, checking the licence
/// that was imported, and saying whether the application opens. Nothing here can
/// create a licence.
library;

import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_license_format/khazanti_license_format.dart';
import 'package:uuid/uuid.dart';

import 'audit.dart';
import 'desktop_database.dart';
import 'settings.dart';

/// The operating system's secure store.
typedef Secrets = ({
  Future<String?> Function(String key) read,
  Future<void> Function(String key, String value) write,
});

class LicenseStatus {
  const LicenseStatus(this.state, {this.license, this.daysLeft, this.clockBehind = false});
  final LicenseState state;
  final License? license;
  final int? daysLeft;

  /// The computer's clock is well behind times already recorded.
  final bool clockBehind;

  /// Whether the application opens. Field work that phones send is received and
  /// held either way, so a late renewal loses nothing.
  bool get isActive => state.isActive;
}

class Licensing {
  Licensing(this.db, this.audit,
      {required this.secrets,
      required this.trustedKeys,
      required this.fingerprint,
      DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  static const reminderDays = 14;
  static const clockTolerance = Duration(hours: 48);

  static const _markKey = 'license_trusted_time';
  static const _markSeqKey = 'license_mark_seq';
  static const _latestKey = 'khazanti.license.latest';
  static const _latestRevocationKey = 'khazanti.license.latest_revocation';

  final DesktopDatabase db;
  final AuditTrail audit;
  final Secrets secrets;
  final Map<String, List<int>> trustedKeys;

  /// Measures this computer. Throws [DeviceFingerprintException] if it cannot
  /// be told from another.
  final Future<DeviceFingerprint> Function() fingerprint;
  final DateTime Function() _clock;

  late final _settings = AppSettings(db);
  DeviceFingerprint? _computer;

  Future<DeviceFingerprint> _thisComputer() async => _computer ??= await fingerprint();

  /// The short code the customer sends to the product owner.
  Future<String> deviceCode() async => (await _thisComputer()).deviceCode;

  /// The licence in use, for the customer to keep. It works on this computer only.
  Future<String?> licenseText() async {
    final row = await _current();
    return row == null || row.status != 'active' ? null : _textOf(row);
  }

  String _textOf(LicenseRecord row) =>
      '$licensePrefix.${utf8.decode(row.payload)}.${utf8.decode(row.signature)}';

  Future<void> _history(String? licenseId, String event) async {
    final at = _clock().toUtc().millisecondsSinceEpoch;
    await db.into(db.licenseActivationHistory).insert(LicenseActivationHistoryCompanion.insert(
        id: const Uuid().v7(), licenseId: Value(licenseId), event: event, at: at));
    await audit.record('license.$event', entity: 'license', entityId: licenseId);
  }

  Future<LicenseRecord?> _current() => (db.select(db.licenseRecords)
        ..where((l) => l.status.isIn(const ['active', 'revoked']))
        ..orderBy([(l) => OrderingTerm.desc(l.importedAt), (l) => OrderingTerm.desc(l.licenseId)])
        ..limit(1))
      .getSingleOrNull();

  /// Imports a licence or a revocation. Throws [LicenseException] and changes
  /// nothing if it does not belong here.
  Future<void> import(String text) => _import(text, byHand: true);

  /// Puts back the newest licence this computer has seen, so that restoring an
  /// older database does not bring back an older licence or undo a revocation.
  Future<void> reapply() async {
    for (final key in [_latestKey, _latestRevocationKey]) {
      final text = await secrets.read(key);
      if (text == null) continue;
      try {
        await _import(text, byHand: false);
      } on LicenseException {
        // Already applied, or not newer than what the database holds.
      }
    }
  }

  Future<void> _import(String text, {required bool byHand}) async {
    final payload = await verifyLicenseFile(text, trustedKeys);
    final clean = text.replaceAll(RegExp(r'\s'), '');
    final current = await _current();

    if (payload['kind'] == 'revocation') {
      final revocation = parseRevocation(payload);
      if (current == null || current.licenseId != revocation.licenseId) {
        throw const LicenseException(LicenseRejection.unknownLicense);
      }
      if (revocation.sequence <= current.sequence) {
        throw const LicenseException(LicenseRejection.oldSequence);
      }
      await db.transaction(() async {
        await (db.update(db.licenseRecords)..where((l) => l.licenseId.equals(current.licenseId))).write(
            LicenseRecordsCompanion(sequence: Value(revocation.sequence), status: const Value('revoked')));
        await _history(current.licenseId, 'revoked');
      });
      await secrets.write(_latestRevocationKey, clean);
      return;
    }

    final license = License.parse(payload);
    if (license.device != (await _thisComputer()).hex) {
      throw const LicenseException(LicenseRejection.wrongDevice);
    }
    final known = await (db.select(db.licenseRecords)..where((l) => l.licenseId.equals(license.licenseId)))
        .getSingleOrNull();
    // An older file must not undo a later change. The same file may come back:
    // after reinstalling, or from the copy the customer kept.
    if (known != null && license.sequence < known.sequence) {
      throw const LicenseException(LicenseRejection.oldSequence);
    }
    final isNew = known == null || license.sequence > known.sequence;
    final end = license.expiresAt;
    if (byHand && end != null) {
      // Only a file not seen before may correct the clock: bringing an old one
      // back must not bring its time back.
      final now = isNew
          ? max(license.issuedAt, _clock().toUtc().millisecondsSinceEpoch)
          : (await _trustedTime()).at;
      if (now >= end) throw const LicenseException(LicenseRejection.expired);
    }
    if (!isNew && known.licenseId == current?.licenseId) return;
    final parts = clean.split('.');
    await db.transaction(() async {
      await (db.update(db.licenseRecords)..where((l) => l.status.isIn(const ['active', 'revoked'])))
          .write(const LicenseRecordsCompanion(status: Value('superseded')));
      await db.into(db.licenseRecords).insertOnConflictUpdate(LicenseRecordsCompanion.insert(
          licenseId: license.licenseId,
          sequence: license.sequence,
          customerRef: license.customerId,
          payload: Uint8List.fromList(utf8.encode(parts[1])),
          signature: Uint8List.fromList(utf8.encode(parts[2])),
          keyId: payload['keyId']! as String,
          importedAt: _clock().toUtc().millisecondsSinceEpoch,
          status: 'active'));
      await _history(license.licenseId, 'imported');
      // A newly issued licence repairs a mark left by a clock that was set ahead.
      if (byHand && isNew) {
        await _setMark(max(license.issuedAt, _clock().toUtc().millisecondsSinceEpoch));
        await _settings.write(_markSeqKey, '${await _lastAuditSeq()}');
      }
    });
    await secrets.write(_latestKey, clean);
  }

  Future<int> _lastAuditSeq() async =>
      (await db.customSelect('SELECT ifnull(max(seq), 0) AS n FROM audit_logs').getSingle()).read<int>('n');

  Future<void> _setMark(int value) async {
    await _settings.write(_markKey, '$value');
    await secrets.write(_markKey, '$value');
  }

  /// The latest time this installation has seen, which a clock turned back
  /// cannot undo.
  Future<({int at, bool behind})> _trustedTime() async {
    final now = _clock().toUtc().millisecondsSinceEpoch;
    final since = int.tryParse(await _settings.read(_markSeqKey) ?? '') ?? 0;
    final recorded = (await db.customSelect('SELECT ifnull(max(at), 0) AS n FROM audit_logs WHERE seq > ?',
            variables: [Variable.withInt(since)]).getSingle())
        .read<int>('n');
    final mark = [
      now,
      recorded,
      int.tryParse(await _settings.read(_markKey) ?? '') ?? 0,
      int.tryParse(await secrets.read(_markKey) ?? '') ?? 0,
    ].reduce(max);
    await _setMark(mark);
    return (at: mark, behind: mark - now > clockTolerance.inMilliseconds);
  }

  /// Checks the stored licence again from the start: nothing about it is cached.
  Future<LicenseStatus> status() async {
    final row = await _current();
    final time = await _trustedTime();
    LicenseStatus of(LicenseState state, [License? license, int? days]) =>
        LicenseStatus(state, license: license, daysLeft: days, clockBehind: time.behind);
    if (row == null) return of(LicenseState.unlicensed);
    final License license;
    try {
      license = License.parse(await verifyLicenseFile(_textOf(row), trustedKeys));
    } on LicenseException {
      return of(LicenseState.unlicensed);
    }
    if (row.status == 'revoked') return of(LicenseState.revoked, license);
    try {
      if (license.device != (await _thisComputer()).hex) return of(LicenseState.otherComputer, license);
    } on DeviceFingerprintException {
      return of(LicenseState.otherComputer, license);
    }
    if (time.at < license.startsAt) return of(LicenseState.notStarted, license);
    final end = license.expiresAt;
    if (end == null) return of(LicenseState.valid, license);
    const day = Duration.millisecondsPerDay;
    final days = ((end - time.at) / day).ceil();
    if (time.at >= end) return of(LicenseState.expired, license, days);
    return of(days <= reminderDays ? LicenseState.expiringSoon : LicenseState.valid, license, days);
  }

  /// Applies the licence to what the database will accept.
  Future<LicenseStatus> enforce() async {
    final result = await status();
    db
      ..licensed = result.isActive
      ..maxRepDevices = result.license?.maxRepDevices;
    return result;
  }
}
