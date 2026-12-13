import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';

import 'discovery.dart';
import 'secrets.dart';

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
  })  : _db = database,
        _secrets = secrets,
        _discover = discover,
        _hasher = hasher;

  final RepresentativeDatabase _db;
  final SecretStore _secrets;
  final Future<List<Endpoint>> Function() _discover;
  final PasswordHasher _hasher;

  late final FieldBook field = FieldBook(_db, sign: _signOperation);
  List<int>? _seed;

  /// Grows with every change, so screens know to read again.
  int revision = 0;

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
    if (connected) {
      try {
        await download();
      } on ApiException catch (e) {
        // Signed in all the same; the data can be fetched later.
        if (e.code != ApiErrorCode.unreachable) rethrow;
      }
    }
  }

  void changed() {
    revision++;
    notifyListeners();
  }

  /// Fetches the trip, stock, prices and customers. False when the password is
  /// needed again, which includes having signed in without the desktop.
  Future<bool> download() async {
    final token = _sessionToken;
    if (token == null) return false;
    try {
      final data = await _withDesktop((api) => api.snapshot(token));
      await field.applySnapshot(data);
      connected = true;
    } on ApiException catch (e) {
      if (e.code == ApiErrorCode.unauthenticated) return false;
      if (e.code == ApiErrorCode.unreachable) connected = false;
      rethrow;
    } finally {
      changed();
    }
    return true;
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
      await _db.setSetting('server_epoch', hello.serverEpoch);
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
    final fingerprint = (await _db.setting('fingerprint'))!;
    final port = int.parse((await _db.setting('port'))!);
    final last = (await _db.setting('host'))!;
    final hosts = (jsonDecode((await _db.setting('hosts'))!) as List<Object?>).cast<String>();
    final tried = <Endpoint>{};
    ApiException? failure;

    Future<({T value})?> attempt(Endpoint at) async {
      if (!tried.add(at)) return null;
      final api = _api?.host == at.host && _api?.port == at.port
          ? _api!
          : ApiClient(host: at.host, port: at.port, fingerprint: fingerprint);
      try {
        final value = await call(api);
        if (!identical(api, _api)) {
          _api?.close();
          _api = api;
          await _db.setSetting('host', at.host);
          await _db.setSetting('port', '${at.port}');
        }
        return (value: value);
      } on ApiException catch (e) {
        if (e.code != ApiErrorCode.unreachable && e.code != ApiErrorCode.untrustedServer) rethrow;
        failure = e;
        if (!identical(api, _api)) api.close();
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
    _api?.close();
    super.dispose();
  }
}
