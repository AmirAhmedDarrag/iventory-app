import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';
import 'package:path/path.dart' as p;

import 'place.dart';
import 'rep_controller.dart';
import 'secrets.dart';

/// The application with invented data and no desktop, for trying it out. The
/// phone's side and a small office both live in memory: nothing is written to
/// the representative's own database and nothing leaves the phone.
class Demo {
  Demo._(this.controller, this._office, this._phone, this.photos);

  final RepController controller;
  final DesktopDatabase _office;
  final RepresentativeDatabase _phone;

  /// Photos taken in the demo, kept apart from real ones and erased with it.
  final Directory photos;

  static const _folder = 'khazanti-demo-';
  static const _username = 'demo', _password = 'demo-password';
  // Guards nothing: the accounts vanish with the demo.
  static const _hasher = PasswordHasher(memoryKiB: 1024, iterations: 1);

  static Future<Demo> start({required bool arabic}) async {
    final office = memoryDesktop();
    final phone = memoryPhone();
    // One the system closed halfway could not clean up after itself.
    await for (final old in Directory.systemTemp.list()) {
      if (old is Directory && p.basename(old.path).startsWith(_folder)) old.deleteSync(recursive: true);
    }
    final photos = await Directory.systemTemp.createTemp(_folder);
    final filled = await fillSampleOffice(office,
        arabic: arabic,
        // Stands on every receipt, so none can pass for a real one.
        business: arabic ? 'شركة نموذجية (تجربة)' : 'Sample Company (demo)',
        username: _username,
        password: _password,
        hasher: _hasher);

    final audit = AuditTrail(office);
    final key = await DeviceKey.generate();
    final devices = DeviceRegistry(office, audit);
    final device = await devices.registerPending(
        representativeId: filled.representativeId,
        publicKey: Uint8List.fromList(key.publicKey),
        platform: 'android',
        name: 'Demo');
    await devices.confirm(filled.owner, device.id);

    final secrets = _MemoryStore();
    await secrets.write(deviceSeedName, base64.encode(key.seed));
    await phone.setSetting('device_id', device.id);
    await phone.setSetting('approved', '1');
    final controller = RepController(
        database: phone,
        secrets: secrets,
        hasher: _hasher,
        // Invented like the rest: the demo does not ask where the phone is.
        place: FixedPlace(),
        desktop: _Office(office, devices, device.id,
            Inbox(office, audit, Inventory(office, audit, Catalog(office, audit)), attachments: Directory(p.join(photos.path, 'office')))));
    await controller.signIn(_username, _password);
    return Demo._(controller, office, phone, photos);
  }

  Future<void> end() async {
    controller.dispose();
    await _phone.close();
    await _office.close();
    if (photos.existsSync()) await photos.delete(recursive: true);
  }
}

class CurrentDemo extends Notifier<Demo?> {
  @override
  Demo? build() => null;

  Future<void> start({required bool arabic}) async {
    if (state != null) return;
    final demo = await Demo.start(arabic: arabic);
    // Signing out of the demo is leaving it.
    demo.controller.addListener(() {
      if (demo.controller.stage != Stage.signedIn) leave();
    });
    state = demo;
  }

  void leave() {
    final demo = state;
    if (demo == null) return;
    state = null;
    // After the screens that were reading from it are gone.
    Future<void>.delayed(const Duration(seconds: 1), demo.end);
  }
}

final demoProvider = NotifierProvider<CurrentDemo, Demo?>(CurrentDemo.new);

class _MemoryStore implements SecretStore {
  final _values = <String, String>{};
  @override
  Future<String?> read(String key) async => _values[key];
  @override
  Future<void> write(String key, String value) async => _values[key] = value;
  @override
  Future<void> delete(String key) async => _values.remove(key);
}

/// Answers as the desktop's server would, from the office in memory. What the
/// phone sends goes through the same inbox and the same checks.
class _Office implements ApiClient {
  _Office(this._db, this._devices, this._deviceId, this._inbox);
  final DesktopDatabase _db;
  final DeviceRegistry _devices;
  final String _deviceId;
  final Inbox _inbox;
  final _token = '${Random.secure().nextInt(1 << 32)}';

  @override
  String get host => '';
  @override
  int get port => 0;
  @override
  String get fingerprint => '';

  Future<PairedDevice> get _device async => (await _devices.find(_deviceId))!;

  @override
  Future<({String sessionToken, ServerHello hello})> signIn(
          {required String deviceId,
          required DeviceKey key,
          required String username,
          required String password}) async =>
      (sessionToken: _token, hello: await hello(_token));

  @override
  Future<ServerHello> hello(String sessionToken) async {
    final device = await _device;
    return ServerHello(
        userId: device.user.id,
        representativeId: device.representative!.id,
        serverEpoch: await AppSettings(_db).serverEpoch(),
        serverTime: DateTime.now().toUtc(),
        deviceStatus: device.device.status,
        representativeName: device.user.displayName,
        representativeCode: device.representative!.code,
        deviceCode: device.device.deviceCode);
  }

  @override
  Future<Map<String, Object?>> snapshot(String sessionToken) async =>
      // As it would arrive over the network.
      jsonDecode(jsonEncode(await FieldSnapshot(_db).forRepresentative((await _device).representative!.id)))
          as Map<String, Object?>;

  @override
  Future<List<OperationResult>> upload(String sessionToken, List<WireOperation> operations) async {
    final device = await _device;
    final from = (
      deviceId: device.device.id,
      representativeId: device.representative!.id,
      userId: device.user.id,
    );
    final results = <OperationResult>[];
    for (final op in operations) {
      final ack = await _inbox.accept(from, (
        opId: op.opId,
        deviceSeq: op.deviceSeq,
        tripId: op.tripId,
        type: op.type,
        schemaVersion: op.schemaVersion,
        createdAt: op.createdAt,
        payload: op.payload,
        payloadSha256: op.payloadSha256,
        signature: Uint8List.fromList(op.signature),
      ));
      results.add((opId: op.opId, result: ack.result, code: ack.code));
    }
    return results;
  }

  static const _missing = ApiException(ApiErrorCode.notFound);

  @override
  Future<({int received, bool complete})> attachmentState(String sessionToken, String id) async {
    final state = await _inbox.attachmentState(_deviceId, id);
    if (state == null) throw _missing;
    return (received: state.received, complete: state.complete);
  }

  @override
  Future<({int received, bool complete})> putChunk(
      String sessionToken, String id, int offset, List<int> bytes) async {
    final state = await _inbox.writeChunk(_deviceId, id, offset, bytes);
    if (state == null) throw _missing;
    return (received: state.received, complete: state.complete);
  }

  @override
  Future<String> pair(
          {required String token,
          required DeviceKey key,
          required String platform,
          required String name,
          bool office = false}) =>
      throw _missing;
  @override
  Future<({String mark, DateTime takenAt, Map<String, Object?>? copy})> officeCopy(String sessionToken,
          {String? have}) =>
      throw _missing;
  @override
  Future<List<EntryResult>> enter(String sessionToken, List<WireOperation> entries) => throw _missing;
  @override
  Future<List<EntryResult>> entriesStanding(String sessionToken, List<String> opIds) => throw _missing;
  @override
  Future<String> pairingStatus(String deviceId, String token) => throw _missing;
  @override
  Future<void> signOut(String sessionToken) async {}
  @override
  void close() {}
}
