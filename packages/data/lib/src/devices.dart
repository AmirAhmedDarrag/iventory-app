
import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:uuid/uuid.dart';

import 'accounts.dart';
import 'audit.dart';
import 'desktop_database.dart';
import 'records.dart';

/// [representative] is null for the phone of an office user.
typedef PairedDevice = ({RegisteredDevice device, Representative? representative, User user});

enum DeviceStatus {
  pending,
  active,
  suspended,
  revoked;

  static DeviceStatus parse(String value) => values.byName(value);
}

class DeviceRegistry {
  DeviceRegistry(this._db, this._audit, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DesktopDatabase _db;
  final AuditTrail _audit;
  final DateTime Function() _clock;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;

  /// A phone that presented a valid pairing code, for a representative or for the
  /// office user [userId]. It can do nothing until an administrator confirms it.
  Future<RegisteredDevice> registerPending({
    String? representativeId,
    String? userId,
    required Uint8List publicKey,
    required String platform,
    required String name,
  }) {
    if (!_db.licensed) throw const LicenseBlocked();
    return _db.transaction(() async {
      final whose = representativeId == null
          ? userId!
          : (await (_db.select(_db.representatives)..where((r) => r.id.equals(representativeId))).getSingle()).userId;
      final number = await _next('device_code');
      final id = const Uuid().v7();
      await _db.into(_db.registeredDevices).insert(RegisteredDevicesCompanion.insert(
            id: id,
            deviceCode: 'D${number.toString().padLeft(2, '0')}',
            publicKey: publicKey,
            platform: platform,
            name: name,
            status: DeviceStatus.pending.name,
            pairedAt: _now,
          ));
      await _db.into(_db.userDevices).insert(
          UserDevicesCompanion.insert(userId: whose, deviceId: id, assignedAt: _now));
      await _audit.record('device.pairing_requested', deviceId: id, entity: 'device', entityId: id);
      return (await find(id))!.device;
    });
  }

  Future<void> confirm(Actor actor, String deviceId) =>
      _change(actor, deviceId, DeviceStatus.active, from: {DeviceStatus.pending, DeviceStatus.suspended});

  Future<void> suspend(Actor actor, String deviceId) =>
      _change(actor, deviceId, DeviceStatus.suspended, from: {DeviceStatus.active});

  /// Permanent. The phone has to be paired again as a new device.
  Future<void> revoke(Actor actor, String deviceId) => _change(actor, deviceId, DeviceStatus.revoked,
      from: {DeviceStatus.pending, DeviceStatus.active, DeviceStatus.suspended});

  Future<PairedDevice?> find(String deviceId) async {
    final rows = await (_joined()..where(_db.registeredDevices.id.equals(deviceId))).get();
    return rows.isEmpty ? null : _read(rows.single);
  }

  Future<List<PairedDevice>> all() async {
    final query = _joined()..orderBy([OrderingTerm.desc(_db.registeredDevices.pairedAt)]);
    return (await query.get()).map(_read).toList();
  }

  Future<void> touch(String deviceId) =>
      (_db.update(_db.registeredDevices)..where((d) => d.id.equals(deviceId)))
          .write(RegisteredDevicesCompanion(lastSeenAt: Value(_now)));

  JoinedSelectStatement<HasResultSet, dynamic> _joined() =>
      _db.select(_db.registeredDevices).join([
        innerJoin(_db.userDevices,
            _db.userDevices.deviceId.equalsExp(_db.registeredDevices.id) & _db.userDevices.unassignedAt.isNull()),
        innerJoin(_db.users, _db.users.id.equalsExp(_db.userDevices.userId)),
        leftOuterJoin(_db.representatives, _db.representatives.userId.equalsExp(_db.users.id)),
      ]);

  PairedDevice _read(TypedResult row) => (
        device: row.readTable(_db.registeredDevices),
        representative: row.readTableOrNull(_db.representatives),
        user: row.readTable(_db.users),
      );

  Future<void> _change(Actor actor, String deviceId, DeviceStatus to, {required Set<DeviceStatus> from}) {
    requirePermission(actor.permissions, Permission.devicesManage);
    return _db.transaction(() async {
      final paired = (await find(deviceId))!, current = DeviceStatus.parse(paired.device.status);
      if (!from.contains(current)) throw StateError('Device is ${current.name}, cannot become ${to.name}');
      // Suspending and revoking stay possible whatever the licence says.
      if (to == DeviceStatus.active) {
        if (!_db.licensed) throw const LicenseBlocked();
        final limit = _db.maxRepDevices;
        // The licence counts the representatives' phones.
        final active = (await all())
            .where((d) => d.representative != null && d.device.status == DeviceStatus.active.name)
            .length;
        if (limit != null && paired.representative != null && active >= limit) throw const LicenseBlocked(deviceLimit: true);
      }
      await (_db.update(_db.registeredDevices)..where((d) => d.id.equals(deviceId))).write(
          RegisteredDevicesCompanion(
              status: Value(to.name),
              revokedAt: to == DeviceStatus.revoked ? Value(_now) : const Value.absent()));
      await _audit.record('device.${to.name}', userId: actor.userId, entity: 'device', entityId: deviceId);
    });
  }

  Future<int> _next(String name) async {
    final row = await (_db.select(_db.documentSequences)..where((s) => s.name.equals(name)))
        .getSingleOrNull();
    final value = row?.nextValue ?? 1;
    await _db
        .into(_db.documentSequences)
        .insertOnConflictUpdate(DocumentSequencesCompanion.insert(name: name, nextValue: value + 1));
    return value;
  }
}
