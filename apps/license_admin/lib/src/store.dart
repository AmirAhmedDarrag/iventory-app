import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:khazanti_data/khazanti_data.dart' show PasswordHasher, minPasswordLength;
import 'package:khazanti_license_format/khazanti_license_format.dart';
import 'package:uuid/uuid.dart';

import 'database.dart';
import 'signing.dart';

typedef Vault = ({
  Future<String?> Function(String key) read,
  Future<void> Function(String key, String value) write,
});

enum AdminError { weakPassword, wrongPassword, locked, noKey, keyExists, badRequest, invalid, notEmpty }

class AdminException implements Exception {
  const AdminException(this.error);
  final AdminError error;
  @override
  String toString() => 'AdminException(${error.name})';
}

/// What a licence allows. [endsAt] is used by custom licences only.
typedef Terms = ({LicenseType type, DateTime? endsAt, int maxRepDevices, List<String> features});

typedef Expiring = ({LicenseRow license, Customer customer});

const trialDays = 14;

/// When a licence of this type, starting at [start], ends.
DateTime? endOf(Terms terms, DateTime start) => switch (terms.type) {
      LicenseType.trial => start.add(const Duration(days: trialDays)),
      LicenseType.monthly => _monthsAfter(start, 1),
      LicenseType.quarterly => _monthsAfter(start, 3),
      LicenseType.annual => _monthsAfter(start, 12),
      LicenseType.custom => terms.endsAt?.toUtc(),
      LicenseType.lifetime => null,
    };

/// The same day of a later month, or its last day: 31 January plus one month is
/// the end of February, not early March.
DateTime _monthsAfter(DateTime start, int months) {
  final last = DateTime.utc(start.year, start.month + months + 1, 0).day;
  return DateTime.utc(start.year, start.month + months, min(start.day, last), start.hour, start.minute);
}

/// The end already paid for, kept when the type stays the same and no new date
/// was chosen. A change of phones or of computer must not add time.
DateTime? _keptEnd(Terms terms, LicenseRow old) =>
    terms.endsAt == null && terms.type.name == old.licenseType && old.expiresAt != null
        ? DateTime.fromMillisecondsSinceEpoch(old.expiresAt!, isUtc: true)
        : null;

class AdminStore {
  AdminStore(this.db, this.vault, {DateTime Function()? clock, this.hasher = const PasswordHasher.mobile()})
      : _clock = clock ?? DateTime.now;

  static const _keyName = 'khazanti.admin.signing_key';
  static const maxAttempts = 5;

  final AdminDatabase db;
  final Vault vault;
  final PasswordHasher hasher;
  final DateTime Function() _clock;

  /// Set by a successful sign-in.
  String? adminId;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;
  String get _me => adminId ?? (throw StateError('Not signed in'));
  String _id() => const Uuid().v7();

  Future<void> _log(String action, [String? entity, Map<String, Object?>? detail]) async {
    final last = await (db.select(db.auditLogs)
          ..orderBy([(a) => OrderingTerm.desc(a.seq)])
          ..limit(1))
        .getSingleOrNull();
    final previous = last?.hash ?? '';
    final at = _now;
    final text = detail == null ? null : jsonEncode(detail);
    final hash =
        sha256.convert(utf8.encode(jsonEncode([previous, at, adminId, action, entity, text]))).toString();
    await db.into(db.auditLogs).insert(AuditLogsCompanion.insert(
        at: at,
        adminId: Value(adminId),
        action: action,
        entityId: Value(entity),
        detailJson: Value(text),
        prevHash: previous,
        hash: hash));
  }

  // ---------------------------------------------------------------- Owner

  Future<bool> get hasAdmin async => (await db.select(db.adminUsers).get()).isNotEmpty;

  Future<void> createAdmin(String name, String password) async {
    if (await hasAdmin) throw const AdminException(AdminError.invalid);
    if (password.length < minPasswordLength || name.trim().isEmpty) {
      throw const AdminException(AdminError.weakPassword);
    }
    final id = _id();
    await db.into(db.adminUsers).insert(AdminUsersCompanion.insert(
        id: id, displayName: name.trim(), passwordHash: await hasher.hash(password), createdAt: _now));
    adminId = id;
    await _log('admin.created', id);
  }

  Future<void> signIn(String password) async {
    final user = await db.select(db.adminUsers).getSingle();
    if ((user.lockedUntil ?? 0) > _now) throw const AdminException(AdminError.locked);
    if (await PasswordHasher.verify(password, user.passwordHash)) {
      await (db.update(db.adminUsers)..where((u) => u.id.equals(user.id)))
          .write(const AdminUsersCompanion(failedAttempts: Value(0), lockedUntil: Value(null)));
      adminId = user.id;
      await _log('admin.signed_in', user.id);
      return;
    }
    final failures = user.failedAttempts + 1;
    // The wait doubles with every failure past the limit.
    final lock = failures >= maxAttempts ? _now + 60000 * pow(2, min(failures - maxAttempts, 8)).toInt() : null;
    await (db.update(db.adminUsers)..where((u) => u.id.equals(user.id)))
        .write(AdminUsersCompanion(failedAttempts: Value(failures), lockedUntil: Value(lock)));
    await _log('admin.sign_in_failed', user.id);
    throw const AdminException(AdminError.wrongPassword);
  }

  // ---------------------------------------------------------------- Key

  Future<SigningKey?> key() async {
    final text = await vault.read(_keyName);
    return text == null ? null : SigningKey.decode(text);
  }

  Future<SigningKey> createKey(String passphrase) async {
    if (await key() != null) throw const AdminException(AdminError.keyExists);
    // Longer than the sign-in password: this protects every licence.
    if (passphrase.length < 12) throw const AdminException(AdminError.weakPassword);
    final created = await SigningKey.create(passphrase);
    await vault.write(_keyName, created.encode());
    await _log('key.created', created.keyId);
    return created;
  }

  // ---------------------------------------------------------------- Customers

  Future<List<Customer>> customers([String search = '']) {
    final like = '%${search.trim()}%';
    return (db.select(db.customers)
          ..where((c) => c.name.like(like) | c.businessName.like(like) | c.phone.like(like))
          ..orderBy([(c) => OrderingTerm.asc(c.name)]))
        .get();
  }

  Future<String> saveCustomer(
      {String? id,
      required String name,
      String? businessName,
      String? contactPerson,
      String? phone,
      String? email,
      String? address,
      String? notes,
      String status = 'active'}) async {
    if (name.trim().isEmpty) throw const AdminException(AdminError.invalid);
    final existing = id == null
        ? null
        : await (db.select(db.customers)..where((c) => c.id.equals(id))).getSingle();
    final rowId = id ?? _id();
    await db.into(db.customers).insertOnConflictUpdate(CustomersCompanion.insert(
        id: rowId,
        name: name.trim(),
        businessName: Value(businessName?.trim()),
        contactPerson: Value(contactPerson?.trim()),
        phone: Value(phone?.trim()),
        email: Value(email?.trim()),
        address: Value(address?.trim()),
        notes: Value(notes?.trim()),
        status: status,
        createdAt: existing?.createdAt ?? _now,
        updatedAt: _now));
    await _log(id == null ? 'customer.created' : 'customer.changed', rowId);
    return rowId;
  }

  // ---------------------------------------------------------------- Licences

  /// Licences of active customers that end within [days], or lately ended, soonest first.
  Future<List<Expiring>> expiring({int days = 30}) async {
    final span = Duration(days: days).inMilliseconds;
    final query = db.select(db.licenses).join([
      innerJoin(db.customers, db.customers.id.equalsExp(db.licenses.customerId)),
    ])
      ..where(db.customers.status.equals('active') &
          db.licenses.status.isNotValue('revoked') &
          db.licenses.expiresAt.isBetweenValues(_now - span, _now + span))
      ..orderBy([OrderingTerm.asc(db.licenses.expiresAt)]);
    return [
      for (final row in await query.get())
        (license: row.readTable(db.licenses), customer: row.readTable(db.customers))
    ];
  }

  Future<List<LicenseRow>> licenses(String customerId) =>
      (db.select(db.licenses)..where((l) => l.customerId.equals(customerId))).get();

  Future<List<Issuance>> history(String licenseId) => (db.select(db.issuances)
        ..where((i) => i.licenseId.equals(licenseId))
        ..orderBy([(i) => OrderingTerm.desc(i.sequence)]))
      .get();

  Future<ActivationRequest> readRequest(String text) async {
    try {
      return await verifyActivationRequest(text);
    } on LicenseException {
      throw const AdminException(AdminError.badRequest);
    }
  }

  Future<SigningKey> _requireKey() async => await key() ?? (throw const AdminException(AdminError.noKey));

  Map<String, Object?> _payload(
          {required String licenseId,
          required int sequence,
          required Customer customer,
          required LicenseType type,
          required int startsAt,
          required int? expiresAt,
          required int devices,
          required List<String> features,
          required String installId,
          required Map<String, Object?> fingerprint}) =>
      {
        'kind': 'license',
        'formatVersion': 1,
        'productId': productId,
        'licenseId': licenseId,
        'sequence': sequence,
        'customerId': customer.id,
        'customerName': customer.businessName?.isNotEmpty == true ? customer.businessName : customer.name,
        'licenseType': type.name,
        'issuedAt': _now,
        'startsAt': startsAt,
        'expiresAt': expiresAt,
        'maxRepDevices': devices,
        'features': features,
        'installId': installId,
        'fingerprint': fingerprint,
      };

  void _check(Terms terms, DateTime? end) {
    if (terms.maxRepDevices < 0 ||
        (terms.type != LicenseType.lifetime && (end == null || !end.isAfter(_clock())))) {
      throw const AdminException(AdminError.invalid);
    }
  }

  Future<Customer> _customer(String id) =>
      (db.select(db.customers)..where((c) => c.id.equals(id))).getSingle();

  Future<void> _record(
      String licenseId, int sequence, String keyId, String file, String reason, String? note) async {
    await db.into(db.issuances).insert(IssuancesCompanion.insert(
        id: _id(),
        licenseId: licenseId,
        sequence: sequence,
        keyId: keyId,
        file: file,
        reason: reason,
        note: Value(note),
        issuedBy: _me,
        issuedAt: _now));
    await _log('license.$reason', licenseId, {'sequence': sequence});
  }

  /// A licence for the computer that made [requestText]. With [replacing], the
  /// same licence moves to that computer.
  Future<String> issue(
      {required String customerId,
      required String requestText,
      required Terms terms,
      required String passphrase,
      String? replacing}) async {
    final signer = await _requireKey();
    final request = await readRequest(requestText);
    final customer = await _customer(customerId);
    final old = replacing == null
        ? null
        : await (db.select(db.licenses)..where((l) => l.licenseId.equals(replacing))).getSingle();
    final start = _clock().toUtc();
    final end = (old == null ? null : _keptEnd(terms, old)) ?? endOf(terms, start);
    _check(terms, end);
    final licenseId = old?.licenseId ?? _id();
    final sequence = (old?.sequence ?? 0) + 1;
    final file = await signer.sign(
        _payload(
            licenseId: licenseId,
            sequence: sequence,
            customer: customer,
            type: terms.type,
            startsAt: start.millisecondsSinceEpoch,
            expiresAt: end?.millisecondsSinceEpoch,
            devices: terms.maxRepDevices,
            features: terms.features,
            installId: request.installId,
            fingerprint: request.fingerprint),
        passphrase);
    await db.transaction(() async {
      await db.into(db.activationRequests).insert(ActivationRequestsCompanion.insert(
          id: _id(),
          customerId: customerId,
          installId: request.installId,
          raw: requestText,
          businessName: request.businessName,
          appVersion: request.appVersion,
          platform: request.platform,
          requestedAt: request.requestedAt,
          importedAt: _now,
          status: 'used'));
      await db.into(db.licenses).insertOnConflictUpdate(LicensesCompanion.insert(
          licenseId: licenseId,
          customerId: customerId,
          installId: request.installId,
          fingerprintJson: jsonEncode(request.fingerprint),
          platform: request.platform,
          licenseType: terms.type.name,
          startsAt: start.millisecondsSinceEpoch,
          expiresAt: Value(end?.millisecondsSinceEpoch),
          maxRepDevices: terms.maxRepDevices,
          featuresJson: jsonEncode(terms.features),
          status: 'active',
          sequence: sequence));
      await _record(licenseId, sequence, signer.keyId, file, old == null ? 'new' : 'device_transfer', null);
    });
    return file;
  }

  /// A new file for the same computer. [renew] adds a period after the current
  /// end (or from now if it already passed). Otherwise the terms are changed, and
  /// the end moves only with a new type or date.
  Future<String> reissue(
      {required String licenseId, required Terms terms, required String passphrase, required bool renew}) async {
    final signer = await _requireKey();
    final old = await (db.select(db.licenses)..where((l) => l.licenseId.equals(licenseId))).getSingle();
    final customer = await _customer(old.customerId);
    final now = _clock().toUtc();
    var from = now;
    if (renew && old.expiresAt != null && old.expiresAt! > now.millisecondsSinceEpoch) {
      from = DateTime.fromMillisecondsSinceEpoch(old.expiresAt!, isUtc: true);
    }
    final end = (renew ? null : _keptEnd(terms, old)) ?? endOf(terms, from);
    _check(terms, end);
    final sequence = old.sequence + 1;
    final file = await signer.sign(
        _payload(
            licenseId: licenseId,
            sequence: sequence,
            customer: customer,
            type: terms.type,
            startsAt: old.startsAt,
            expiresAt: end?.millisecondsSinceEpoch,
            devices: terms.maxRepDevices,
            features: terms.features,
            installId: old.installId,
            fingerprint: jsonDecode(old.fingerprintJson) as Map<String, Object?>),
        passphrase);
    await db.transaction(() async {
      await (db.update(db.licenses)..where((l) => l.licenseId.equals(licenseId))).write(LicensesCompanion(
          licenseType: Value(terms.type.name),
          expiresAt: Value(end?.millisecondsSinceEpoch),
          maxRepDevices: Value(terms.maxRepDevices),
          featuresJson: Value(jsonEncode(terms.features)),
          status: const Value('active'),
          sequence: Value(sequence)));
      await _record(licenseId, sequence, signer.keyId, file, renew ? 'renewal' : 'modification', null);
    });
    return file;
  }

  /// A signed revocation. It takes effect only if the customer imports it.
  Future<String> revoke(
      {required String licenseId, required String reason, required String passphrase}) async {
    if (reason.trim().isEmpty) throw const AdminException(AdminError.invalid);
    final signer = await _requireKey();
    final old = await (db.select(db.licenses)..where((l) => l.licenseId.equals(licenseId))).getSingle();
    final sequence = old.sequence + 1;
    final file = await signer.sign({
      'kind': 'revocation',
      'productId': productId,
      'licenseId': licenseId,
      'sequence': sequence,
      'revokedAt': _now,
      'reason': reason.trim(),
    }, passphrase);
    await db.transaction(() async {
      await (db.update(db.licenses)..where((l) => l.licenseId.equals(licenseId)))
          .write(LicensesCompanion(status: const Value('revoked'), sequence: Value(sequence)));
      await _record(licenseId, sequence, signer.keyId, file, 'revocation', reason.trim());
    });
    return file;
  }

  // ---------------------------------------------------------------- Backup

  List<TableInfo<Table, Object?>> get _tables =>
      [db.adminUsers, db.customers, db.activationRequests, db.licenses, db.issuances, db.auditLogs];

  /// Everything needed to carry on from another phone: the signing key and the
  /// records, encrypted with the signing passphrase.
  Future<String> backup(String passphrase) async {
    final signer = await _requireKey();
    await unseal(signer.sealedSeed, passphrase);
    final data = {
      for (final table in _tables)
        table.actualTableName: [
          for (final row in await db.customSelect('SELECT * FROM ${table.actualTableName}').get()) row.data
        ]
    };
    await _log('backup.created');
    return jsonEncode({
      'format': 'KZADM1',
      'key': signer.encode(),
      'records': await seal(utf8.encode(jsonEncode(data)), passphrase),
    });
  }

  /// Only into an installation that has nothing yet.
  Future<void> restore(String text, String passphrase) async {
    if (await hasAdmin || await key() != null) throw const AdminException(AdminError.notEmpty);
    final Map<String, Object?> file;
    try {
      file = jsonDecode(text) as Map<String, Object?>;
    } on FormatException {
      throw const AdminException(AdminError.invalid);
    }
    if (file['format'] != 'KZADM1') throw const AdminException(AdminError.invalid);
    final signer = SigningKey.decode(file['key']! as String);
    final data = jsonDecode(utf8.decode(await unseal(file['records']! as Map<String, Object?>, passphrase)))
        as Map<String, Object?>;
    await db.transaction(() async {
      for (final table in _tables) {
        for (final row in (data[table.actualTableName]! as List).cast<Map<String, Object?>>()) {
          await db.customStatement(
              'INSERT INTO ${table.actualTableName} (${row.keys.map((k) => '"$k"').join(',')}) '
              'VALUES (${List.filled(row.length, '?').join(',')})',
              row.values.toList());
        }
      }
    });
    await vault.write(_keyName, signer.encode());
    await _log('backup.restored');
  }
}
