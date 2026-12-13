/// The desktop's side of licensing: asking for a licence, checking the one that
/// was imported, and saying whether new work may be recorded. Nothing here can
/// create a licence.
library;

import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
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

  /// Whether new documents, postings, trips and pairing are allowed. Reading,
  /// backup and receiving field work are always allowed.
  bool get allowsWork => isAllowed(state, ProtectedAction.createDocuments);
}

class Licensing {
  Licensing(this.db, this.audit,
      {required this.secrets,
      required this.trustedKeys,
      required this.fingerprint,
      required this.platform,
      required this.appVersion,
      DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  static const graceDays = 7;
  static const reminderDays = 14;
  static const clockTolerance = Duration(hours: 48);

  static const _installIdKey = 'khazanti.license.install_id';
  static const _installSeedKey = 'khazanti.license.install_seed';
  static const _markKey = 'license_trusted_time';
  static const _markSeqKey = 'license_mark_seq';
  static const _latestKey = 'khazanti.license.latest';
  static const _latestRevocationKey = 'khazanti.license.latest_revocation';

  final DesktopDatabase db;
  final AuditTrail audit;
  final Secrets secrets;
  final Map<String, List<int>> trustedKeys;

  /// Hashed parts of this computer.
  final Future<Fingerprint> Function() fingerprint;
  final String platform, appVersion;
  final DateTime Function() _clock;

  late final _settings = AppSettings(db);
  Fingerprint? _computer;

  Future<Fingerprint> _thisComputer() async => _computer ??= await fingerprint();

  Future<({String id, SimpleKeyPair key})> _install() async {
    var id = await secrets.read(_installIdKey);
    var seed = await secrets.read(_installSeedKey);
    if (id == null || seed == null) {
      final random = Random.secure();
      id = const Uuid().v4();
      seed = base64.encode(List.generate(32, (_) => random.nextInt(256)));
      await secrets.write(_installIdKey, id);
      await secrets.write(_installSeedKey, seed);
    }
    return (id: id, key: await Ed25519().newKeyPairFromSeed(base64.decode(seed)));
  }

  /// The text to give the product owner.
  Future<String> createRequest(String businessName) async {
    final install = await _install();
    final unsigned = unsignedText(requestPrefix, {
      'formatVersion': 1,
      'productId': productId,
      'installId': install.id,
      'installKey': encodeSegment((await install.key.extractPublicKey()).bytes),
      'fingerprint': await _thisComputer(),
      'businessName': businessName.trim(),
      'appVersion': appVersion,
      'platform': platform,
      'requestedAt': _clock().toUtc().millisecondsSinceEpoch,
    });
    final signature = await Ed25519().sign(utf8.encode(unsigned), keyPair: install.key);
    await _history(null, 'request_created');
    return '$unsigned.${encodeSegment(signature.bytes)}';
  }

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
  Future<void> import(String text) => _import(text, resetClock: true);

  /// Puts back the newest licence this computer has seen, so that restoring an
  /// older database does not bring back an older licence or undo a revocation.
  Future<void> reapply() async {
    for (final key in [_latestKey, _latestRevocationKey]) {
      final text = await secrets.read(key);
      if (text == null) continue;
      try {
        await _import(text, resetClock: false);
      } on LicenseException {
        // Already applied, or not newer than what the database holds.
      }
    }
  }

  Future<void> _import(String text, {required bool resetClock}) async {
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
    if (license.installId != (await _install()).id) {
      throw const LicenseException(LicenseRejection.wrongInstall);
    }
    if (!sameComputer(license.fingerprint, await _thisComputer())) {
      throw const LicenseException(LicenseRejection.wrongDevice);
    }
    final known = await (db.select(db.licenseRecords)..where((l) => l.licenseId.equals(license.licenseId)))
        .getSingleOrNull();
    // An older file must not undo a later change.
    if (known != null && license.sequence <= known.sequence) {
      throw const LicenseException(LicenseRejection.oldSequence);
    }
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
      if (resetClock) {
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
      license = License.parse(await verifyLicenseFile(
          '$licensePrefix.${utf8.decode(row.payload)}.${utf8.decode(row.signature)}', trustedKeys));
    } on LicenseException {
      return of(LicenseState.unlicensed);
    }
    if (row.status == 'revoked') return of(LicenseState.revoked, license);
    if (license.installId != (await _install()).id ||
        !sameComputer(license.fingerprint, await _thisComputer())) {
      return of(LicenseState.otherComputer, license);
    }
    if (time.at < license.startsAt) return of(LicenseState.notStarted, license);
    final end = license.expiresAt;
    if (end == null) return of(LicenseState.valid, license);
    const day = Duration.millisecondsPerDay;
    final days = ((end - time.at) / day).ceil();
    if (time.at >= end + graceDays * day) return of(LicenseState.expired, license, days);
    if (time.at >= end) return of(LicenseState.grace, license, days);
    return of(days <= reminderDays ? LicenseState.expiringSoon : LicenseState.valid, license, days);
  }

  /// Applies the licence to what the database will accept.
  Future<LicenseStatus> enforce() async {
    final result = await status();
    db
      ..licensed = result.allowsWork
      ..maxRepDevices = result.license?.maxRepDevices;
    return result;
  }
}
