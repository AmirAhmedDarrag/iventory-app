import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';

import 'discovery.dart';
import 'place.dart';
import 'secrets.dart';

/// What became of an attempt to sync.
enum SyncOutcome { done, needsPassword, suspended }

enum Stage { unpaired, waitingApproval, signedOut, signedIn }

/// Sign-in was refused because of the name or password.
class WrongCredentials implements Exception {}

/// Offline sign-in needs one successful sign-in at the warehouse first.
class NeedsNetwork implements Exception {}

/// Unpairing would destroy work the desktop has not received.
class UnsentWork implements Exception {}

/// Pairing, sign-in and connection state of the phone.
class RepController extends ChangeNotifier {
  RepController({
    required RepresentativeDatabase database,
    required SecretStore secrets,
    Future<List<Endpoint>> Function() discover = discoverDesktops,
    PasswordHasher hasher = const PasswordHasher.mobile(),
    ApiClient? desktop,
    PlaceFinder? place,
    this.retryDelays = const [
      Duration(seconds: 5),
      Duration(seconds: 15),
      Duration(seconds: 45),
      Duration(minutes: 2),
      Duration(minutes: 5),
    ],
  })  : _db = database,
        _secrets = secrets,
        _discover = discover,
        _hasher = hasher,
        _fixed = desktop,
        place = place ?? PhonePlace();

  final RepresentativeDatabase _db;
  final SecretStore _secrets;
  final Future<List<Endpoint>> Function() _discover;
  final PasswordHasher _hasher;

  /// Stands in for the paired desktop; only the demo has one.
  final ApiClient? _fixed;
  bool get isDemo => _fixed != null;

  /// Where the phone is; no operation is recorded without it.
  final PlaceFinder place;

  late final FieldBook field = FieldBook(_db, sign: _signOperation, locate: place.find);
  List<int>? _seed;

  /// Grows with every change, so screens know to read again.
  int revision = 0;

  /// Waits between automatic tries; the last one repeats.
  final List<Duration> retryDelays;
  Future<SyncOutcome>? _syncing;
  Timer? _retry;
  var _attempt = 0;
  var _disposed = false;
  var _username = '';
  String? _password;
  bool clockIsWrong = false;

  Stage stage = Stage.unpaired;
  String displayName = '';
  String representativeCode = '';
  String deviceCode = '';
  bool connected = false;
  String? _sessionToken;
  ApiClient? _api;

  Future<void> load() async {
    final deviceId = await _db.setting('device_id');
    stage = deviceId == null
        ? Stage.unpaired
        : await _db.setting('approved') == '1'
            ? Stage.signedOut
            : Stage.waitingApproval;
    displayName = await _db.setting('display_name') ?? '';
    representativeCode = await _db.setting('representative_code') ?? '';
    deviceCode = await _db.setting('device_code') ?? '';
    notifyListeners();
  }

  Future<void> pair(PairingOffer offer, {required String platform, required String deviceName}) async {
    final key = await DeviceKey.generate();
    // Kept before registering, so the desktop never holds a key the phone lost.
    await _secrets.write(deviceSeedName, base64.encode(key.seed));
    ApiException? last;
    for (final host in offer.hosts) {
      final api = ApiClient(host: host, port: offer.port, fingerprint: offer.fingerprint);
      try {
        final deviceId =
            await api.pair(token: offer.token, key: key, platform: platform, name: deviceName);
        await _secrets.write(pairingTokenName, offer.token);
        await _db.setSetting('hosts', jsonEncode(offer.hosts));
        await _db.setSetting('host', host);
        await _db.setSetting('port', '${offer.port}');
        await _db.setSetting('fingerprint', offer.fingerprint);
        await _db.setSetting('approved', '0');
        await _db.setSetting('device_id', deviceId);
        stage = Stage.waitingApproval;
        notifyListeners();
        return;
      } on ApiException catch (e) {
        last = e;
        if (e.code != ApiErrorCode.unreachable && e.code != ApiErrorCode.untrustedServer) rethrow;
      } finally {
        api.close();
      }
    }
    throw last ?? const ApiException(ApiErrorCode.unreachable);
  }

  /// Asks whether the administrator has approved this phone.
  Future<void> checkApproval() async {
    final token = await _secrets.read(pairingTokenName) ?? '';
    final deviceId = (await _db.setting('device_id'))!;
    final status = await _withDesktop((api) => api.pairingStatus(deviceId, token));
    if (status == 'active') {
      await _secrets.delete(pairingTokenName);
      await _db.setSetting('approved', '1');
      stage = Stage.signedOut;
      notifyListeners();
    } else if (status == 'revoked') {
      await unpair();
    }
  }

  Future<void> signIn(String username, String password) async {
    final deviceId = (await _db.setting('device_id'))!;
    final key = await DeviceKey.fromSeed(base64.decode((await _secrets.read(deviceSeedName))!));
    try {
      final result = await _withDesktop(
          (api) => api.signIn(deviceId: deviceId, key: key, username: username.trim(), password: password));
      _sessionToken = result.sessionToken;
      await _remember(username.trim(), password, result.hello);
      connected = true;
    } on ApiException catch (e) {
      switch (e.code) {
        case ApiErrorCode.unauthenticated:
          throw WrongCredentials();
        case ApiErrorCode.deviceNotAuthorized:
          // Revoked: the offline sign-in stops working too.
          await _db.delete(_db.localUser).go();
          rethrow;
        case ApiErrorCode.unreachable || ApiErrorCode.untrustedServer:
          await _signInOffline(username.trim(), password);
          connected = false;
        default:
          rethrow;
      }
    }
    stage = Stage.signedIn;
    changed();
    _username = username.trim();
    _password = password;
    if (connected) {
      try {
        await sync();
      } on ApiException catch (e) {
        // Signed in all the same; syncing is retried later.
        if (e.code != ApiErrorCode.unreachable) rethrow;
      }
    }
  }

  void changed() {
    revision++;
    notifyListeners();
    unawaited(_scheduleRetry());
  }

  /// Sends what is waiting, then fetches fresh data. Only one runs at a time.
  Future<SyncOutcome> sync() => _syncing ??= _sync().whenComplete(() => _syncing = null);

  Future<SyncOutcome> _sync() async {
    try {
      if (_sessionToken == null && !await _renewSession()) return SyncOutcome.needsPassword;
      try {
        return await _exchange(_sessionToken!);
      } on ApiException catch (e) {
        if (e.code != ApiErrorCode.unauthenticated || !await _renewSession()) rethrow;
        return await _exchange(_sessionToken!);
      }
    } on ApiException catch (e) {
      if (e.code == ApiErrorCode.unreachable) {
        connected = false;
        await field.noteRetry();
      }
      if (e.code == ApiErrorCode.deviceNotAuthorized) {
        await _db.delete(_db.localUser).go();
        signOut();
      }
      rethrow;
    } finally {
      changed();
    }
  }

  /// The password stays in memory only while signed in, so syncing can carry
  /// on after the desktop forgets the session.
  Future<bool> _renewSession() async {
    final password = _password;
    if (password == null) return false;
    final deviceId = (await _db.setting('device_id'))!;
    final key = await DeviceKey.fromSeed(base64.decode((await _secrets.read(deviceSeedName))!));
    try {
      final result = await _withDesktop(
          (api) => api.signIn(deviceId: deviceId, key: key, username: _username, password: password));
      _sessionToken = result.sessionToken;
      return true;
    } on ApiException catch (e) {
      // The password was changed on the desktop.
      if (e.code == ApiErrorCode.unauthenticated) return false;
      rethrow;
    }
  }

  Future<SyncOutcome> _exchange(String token) async {
    final hello = await _withDesktop((api) => api.hello(token));
    connected = true;
    await field.adoptEpoch(hello.serverEpoch);
    clockIsWrong = hello.serverTime.difference(DateTime.now().toUtc()).abs() > const Duration(minutes: 10);

    // Upload first, so the data downloaded afterwards already reflects it.
    await _sendOperations(token);
    await _sendAttachments(token);
    if (hello.deviceStatus == 'suspended') return SyncOutcome.suspended;
    final data = await _withDesktop((api) => api.snapshot(token));
    await field.applySnapshot(data);
    return SyncOutcome.done;
  }

  Future<void> _sendOperations(String token) async {
    var after = 0;
    while (true) {
      final batch = await field.outboxAfter(after, maxCount: maxOperationsPerBatch, maxBytes: maxBatchBytes);
      if (batch.isEmpty) return;
      after = batch.last.deviceSeq;
      final results = await _withDesktop((api) => api.upload(token, [
            for (final row in batch)
              WireOperation(
                  opId: row.opId,
                  deviceSeq: row.deviceSeq,
                  tripId: row.tripId,
                  type: row.type,
                  schemaVersion: row.schemaVersion,
                  createdAt: row.createdAt,
                  payload: row.payload,
                  payloadSha256: row.payloadSha256,
                  signature: row.signature)
          ]));
      for (final r in results) {
        final stored = r.result == 'received' || r.result == 'duplicate';
        await field.markSent(r.opId, received: stored, error: stored ? null : r.code ?? r.result);
      }
    }
  }

  Future<void> _sendAttachments(String token) async {
    for (final attachment in await field.attachmentsToSend()) {
      final file = File(attachment.path);
      if (!await file.exists()) {
        await field.markAttachment(attachment.id, state: 'failed', uploaded: 0);
        continue;
      }
      final bytes = await file.readAsBytes();
      var state = await _withDesktop((api) => api.attachmentState(token, attachment.id));
      // Bounded, so a desktop that keeps refusing cannot hold the phone here.
      var attempts = bytes.length ~/ attachmentChunkBytes + 3;
      while (!state.complete && attempts-- > 0 && state.received < bytes.length) {
        final offset = state.received;
        final end = min(offset + attachmentChunkBytes, bytes.length);
        state = await _withDesktop(
            (api) => api.putChunk(token, attachment.id, offset, bytes.sublist(offset, end)));
        await field.markAttachment(attachment.id, state: 'uploading', uploaded: state.received);
      }
      await field.markAttachment(attachment.id,
          state: state.complete ? 'received' : 'pending', uploaded: state.received);
    }
  }

  Future<void> _scheduleRetry() async {
    if (retryDelays.isEmpty || _disposed || stage != Stage.signedIn || (_retry?.isActive ?? false)) return;
    if (await field.pendingCount() == 0) {
      _attempt = 0;
      return;
    }
    if (_disposed || (_retry?.isActive ?? false)) return;
    final base = retryDelays[min(_attempt, retryDelays.length - 1)];
    // Spread out, so phones arriving together do not knock in step.
    _retry = Timer(base + Duration(milliseconds: Random().nextInt(1000)), () async {
      _attempt++;
      try {
        await sync();
      } on ApiException {
        // Expected while away from the warehouse; sync() scheduled the next try.
      }
    });
  }

  Future<List<int>> _signOperation(OperationHeader h) async {
    _seed ??= base64.decode((await _secrets.read(deviceSeedName))!);
    final key = await DeviceKey.fromSeed(_seed!);
    return key.sign(operationMessage(
        opId: h.opId,
        deviceId: h.deviceId,
        representativeId: h.representativeId,
        tripId: h.tripId,
        deviceSeq: h.deviceSeq,
        type: h.type,
        schemaVersion: h.schemaVersion,
        createdAt: h.createdAt,
        payloadSha256: h.payloadSha256));
  }

  Future<void> _signInOffline(String username, String password) async {
    final user = await _db.select(_db.localUser).getSingleOrNull();
    if (user == null) throw NeedsNetwork();
    if (user.username.toLowerCase() != username.toLowerCase() ||
        !await PasswordHasher.verify(password, user.offlineVerifier)) {
      throw WrongCredentials();
    }
  }

  Future<void> _remember(String username, String password, ServerHello hello) async {
    final verifier = await _hasher.hash(password);
    await _db.transaction(() async {
      await _db.delete(_db.localUser).go();
      await _db.into(_db.localUser).insert(LocalUserCompanion.insert(
            userId: hello.userId,
            representativeId: hello.representativeId,
            username: username,
            displayName: hello.representativeName,
            offlineVerifier: verifier,
            // Selling permissions arrive with reference data; until then, none.
            permissionsJson: '[]',
            maxDiscountBp: 0,
            mayOverridePrice: 0,
            maySellOnCredit: 0,
            serverCheckedAt: hello.serverTime.millisecondsSinceEpoch,
          ));
      await _db.setSetting('display_name', hello.representativeName);
      await _db.setSetting('representative_code', hello.representativeCode);
      await _db.setSetting('device_code', hello.deviceCode);
    });
    displayName = hello.representativeName;
    representativeCode = hello.representativeCode;
    deviceCode = hello.deviceCode;
  }

  /// Returns false when the sign-in has expired and the password is needed again.
  Future<bool> checkConnection() async {
    final token = _sessionToken;
    if (token == null) return false;
    try {
      await _withDesktop((api) => api.hello(token));
      connected = true;
    } on ApiException catch (e) {
      connected = false;
      if (e.code == ApiErrorCode.deviceNotAuthorized) {
        await _db.delete(_db.localUser).go();
        signOut();
        rethrow;
      }
      if (e.code == ApiErrorCode.unauthenticated) return false;
      if (e.code != ApiErrorCode.unreachable) rethrow;
    } finally {
      notifyListeners();
    }
    return true;
  }

  void signOut() {
    _sessionToken = null;
    _password = null;
    _retry?.cancel();
    connected = false;
    stage = Stage.signedOut;
    notifyListeners();
  }

  Future<void> unpair() async {
    final unsent = await (_db.select(_db.syncOutbox)..where((o) => o.transferState.isNotValue('received')))
        .get();
    if (unsent.isNotEmpty) throw UnsentWork();
    await _db.transaction(() async {
      // Nothing is unsent, so everything here belongs to the old pairing.
      // Children first: the list is in creation order.
      for (final table in _db.allTables.toList().reversed) {
        if (table.actualTableName != 'local_settings') {
          await _db.customStatement('DELETE FROM ${table.actualTableName}');
        }
      }
      // Language and appearance belong to the person, not to the pairing.
      await (_db.delete(_db.localSettings)..where((t) => t.key.isNotIn(const ['locale', 'theme']))).go();
    });
    await _secrets.delete(deviceSeedName);
    await _secrets.delete(pairingTokenName);
    _sessionToken = null;
    _seed = null;
    _api?.close();
    _api = null;
    connected = false;
    displayName = representativeCode = deviceCode = '';
    stage = Stage.unpaired;
    notifyListeners();
  }

  /// Runs [call] against the last known address, then the other known ones,
  /// then whatever discovery finds. Every attempt pins the same certificate.
  Future<T> _withDesktop<T>(Future<T> Function(ApiClient api) call) async {
    if (_fixed case final desktop?) return call(desktop);
    final fingerprint = (await _db.setting('fingerprint'))!;
    final port = int.parse((await _db.setting('port'))!);
    final last = (await _db.setting('host'))!;
    final hosts = (jsonDecode((await _db.setting('hosts'))!) as List<Object?>).cast<String>();
    final tried = <Endpoint>{};
    ApiException? failure;

    // A connection kept open may have died with a restarted desktop, so a
    // failure on it is tried once more from scratch.
    if (_api case final kept?) {
      try {
        return await call(kept);
      } on ApiException catch (e) {
        if (e.code != ApiErrorCode.unreachable && e.code != ApiErrorCode.untrustedServer) rethrow;
        kept.close();
        _api = null;
      }
    }

    Future<({T value})?> attempt(Endpoint at) async {
      if (!tried.add(at)) return null;
      final api = ApiClient(host: at.host, port: at.port, fingerprint: fingerprint);
      try {
        final value = await call(api);
        _api = api;
        await _db.setSetting('host', at.host);
        await _db.setSetting('port', '${at.port}');
        return (value: value);
      } on ApiException catch (e) {
        if (e.code != ApiErrorCode.unreachable && e.code != ApiErrorCode.untrustedServer) rethrow;
        failure = e;
        api.close();
        return null;
      }
    }

    for (final host in [last, ...hosts]) {
      final result = await attempt((host: host, port: port));
      if (result != null) return result.value;
    }
    for (final endpoint in await _discover()) {
      final result = await attempt(endpoint);
      if (result != null) return result.value;
    }
    throw failure ?? const ApiException(ApiErrorCode.unreachable);
  }

  @override
  void dispose() {
    _disposed = true;
    _retry?.cancel();
    _api?.close();
    super.dispose();
  }
}
