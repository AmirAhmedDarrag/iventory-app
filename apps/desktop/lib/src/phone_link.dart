import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';

import 'discovery.dart';
import 'services.dart' show SecretStore;

enum LinkStage { unpaired, waitingApproval, paired }

/// Sign-in was refused because of the name or password.
class WrongCredentials implements Exception {
  const WrongCredentials();
}

/// The first sign-in needs the computer: until then there is no copy.
class NeedsNetwork implements Exception {
  const NeedsNetwork();
}

/// The office suspended this phone. Its copy is kept, but not opened.
class PhoneSuspended implements Exception {
  const PhoneSuspended();
}

/// The code is for the representatives' application.
class NotOfficeCode implements Exception {
  const NotOfficeCode();
}

/// The phone's tie to the desktop: pairing, signing in, and the copy of the
/// data that this person may see. All of it is kept in the phone's secure
/// storage, the copy in an encrypted database.
class PhoneLink extends ChangeNotifier {
  PhoneLink(this._db, this._secrets, this._entering,
      {Future<List<Endpoint>> Function() discover = discoverDesktops,
      PasswordHasher hasher = const PasswordHasher.mobile()})
      : _discover = discover,
        _hasher = hasher {
    queue = _entering.queue = PhoneQueue(_db, _entering, series: () => series)
      ..onEntered = () {
        unawaited(_count());
        onEntered?.call();
      };
  }

  final DesktopDatabase _db;
  final SecretStore _secrets;
  final Entering _entering;

  /// What is entered here, until the desktop has taken it.
  late final PhoneQueue queue;

  /// Asked for after something was entered, to be sent at once if it can be.
  void Function()? onEntered;

  /// How much of it waits to be sent or approved, and how much was refused.
  QueueCounts counts = (waiting: 0, held: 0, refused: 0);

  /// The desktop takes nothing for now, because its licence has ended.
  bool held = false;
  final Future<List<Endpoint>> Function() _discover;
  final PasswordHasher _hasher;

  static const _name = 'khazanti.office.link';
  var _kept = <String, Object?>{};

  /// Of the person signed in. In memory only, so that updating can go on after
  /// the desktop forgets the session.
  ({String username, String password})? _entered;
  String? _token;
  ApiClient? _api;
  Future<bool>? _refreshing;
  var _disposed = false;

  bool connected = false;
  bool get refreshing => _refreshing != null;

  LinkStage get stage => _kept['deviceId'] == null
      ? LinkStage.unpaired
      : _kept['approved'] == true
          ? LinkStage.paired
          : LinkStage.waitingApproval;

  /// In the numbers of what is entered here: the phone's own code, and a letter
  /// after it when its database, and with it the count, was ever lost.
  String? get series {
    final code = _kept['code'] as String?, lost = _kept['lost'] as int? ?? 0;
    return code == null ? null : '$code${lost == 0 ? '' : String.fromCharCode(64 + lost.clamp(1, 26))}';
  }

  /// When the computer read what this phone holds.
  DateTime? get takenAt =>
      _kept['takenAt'] == null ? null : DateTime.fromMillisecondsSinceEpoch(_kept['takenAt']! as int);

  /// The person of the copy, as they stood when it was taken.
  Actor? get actor => _kept['me'] == null ? null : OfficeCopy.actorIn(_kept);

  Future<void> load() async {
    final text = await _secrets.read(_name);
    if (text != null) _kept = jsonDecode(text) as Map<String, Object?>;
    counts = await queue.counts();
  }

  Future<void> _count() async {
    counts = await queue.counts();
    _changed();
  }

  /// Offers what was refused once more.
  Future<void> again(String opId) async {
    await queue.again(opId);
    await _count();
  }

  /// Gives up [e], here and, while somebody might still decide it, there.
  Future<void> giveUp(OfficeEntry e) async {
    if (EntryState.ended.contains(e.code) || isDecision(e.type)) {
      await queue.discard(e.opId);
    } else {
      final who = actor;
      if (who != null) await _entering.withdrawEntry(who, e.opId, name: PhoneQueue.aboutOf(e).name);
    }
    await _count();
  }

  Future<void> _keep(Map<String, Object?> changes) async {
    _kept = {..._kept, ...changes}..removeWhere((_, value) => value == null);
    await _secrets.write(_name, jsonEncode(_kept));
    _changed();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  Future<void> pair(PairingOffer offer, {required String phone}) async {
    if (!offer.office) throw const NotOfficeCode();
    final key = await DeviceKey.generate();
    ApiException? last;
    for (final host in offer.hosts) {
      final api = ApiClient(host: host, port: offer.port, fingerprint: offer.fingerprint);
      try {
        final id = await api.pair(token: offer.token, key: key, platform: 'android', name: phone, office: true);
        return await _keep({
          'deviceId': id,
          'seed': base64.encode(key.seed),
          'token': offer.token,
          'hosts': offer.hosts,
          'host': host,
          'port': offer.port,
          'fingerprint': offer.fingerprint,
        });
      } on ApiException catch (e) {
        if (!_missing(e)) rethrow;
        last = e;
      } finally {
        api.close();
      }
    }
    throw last ?? const ApiException(ApiErrorCode.unreachable);
  }

  /// Asks whether the administrator has approved this phone.
  Future<void> checkApproval() async {
    final id = _kept['deviceId'] as String?;
    if (id == null) return;
    final status = await _withDesktop((api) => api.pairingStatus(id, _kept['token']! as String));
    if (status == 'active') await _keep({'approved': true, 'token': null});
    if (status == 'revoked') await unpair();
  }

  /// At the computer when it can be reached, and otherwise with the copy that is
  /// here, for whoever has signed in on this phone before.
  Future<Actor> signIn(String username, String password) async {
    final entered = (username: username.trim(), password: password);
    try {
      await _open(entered);
      await _take(_token!);
    } on ApiException catch (e) {
      if (e.code == ApiErrorCode.unauthenticated) throw const WrongCredentials();
      if (!_missing(e)) rethrow;
      connected = false;
      if (_token == null) {
        final verifier = _kept['verifier'] as String?;
        if (verifier == null) throw const NeedsNetwork();
        if ((_kept['username']! as String).toLowerCase() != entered.username.toLowerCase() ||
            !await PasswordHasher.verify(password, verifier)) {
          throw const WrongCredentials();
        }
      } else if (actor == null) {
        // Signed in, but the copy did not come through.
        rethrow;
      }
    }
    if (_token != null) await _keep({'username': entered.username, 'verifier': await _hasher.hash(password)});
    _entered = entered;
    _changed();
    return actor!;
  }

  Future<void> _open(({String username, String password}) who) async {
    _token = null;
    final key = await DeviceKey.fromSeed(base64.decode(_kept['seed']! as String));
    try {
      final result = await _withDesktop((api) => api.signIn(
          deviceId: _kept['deviceId']! as String, key: key, username: who.username, password: who.password));
      _token = result.sessionToken;
    } on ApiException catch (e) {
      if (e.code == ApiErrorCode.deviceNotAuthorized) await _erase();
      rethrow;
    }
  }

  /// Fetches the copy again. Answers whether anything in it changed.
  Future<bool> refresh() {
    if (_refreshing case final running?) return running;
    final running = _refresh().whenComplete(() {
      _refreshing = null;
      _changed();
    });
    _refreshing = running;
    _changed();
    return running;
  }

  Future<bool> _refresh() async {
    final who = _entered;
    if (who == null) throw const WrongCredentials();
    try {
      if (_token == null) await _open(who);
      try {
        return await _take(_token!);
      } on ApiException catch (e) {
        if (e.code != ApiErrorCode.unauthenticated) rethrow;
        await _open(who);
        return await _take(_token!);
      }
    } on ApiException catch (e) {
      connected = false;
      // The password was changed on the computer.
      if (e.code == ApiErrorCode.unauthenticated) {
        await _keep({'verifier': null});
        throw const WrongCredentials();
      }
      rethrow;
    }
  }

  Future<bool> _take(String token) async {
    try {
      final hello = await _withDesktop((api) => api.hello(token));
      if (hello.deviceStatus != 'active') {
        await _keep({'verifier': null});
        throw const PhoneSuspended();
      }
      if (_kept['code'] != hello.deviceCode) await _keep({'code': hello.deviceCode});
      if (_kept['epoch'] != hello.serverEpoch) {
        if (_kept['epoch'] != null) await queue.offerAll();
        await _keep({'epoch': hello.serverEpoch});
      }
      await _send(token);
      final reply = await _withDesktop((api) => api.officeCopy(token, have: _kept['mark'] as String?));
      final copy = reply.copy;
      if (copy != null) await queue.put(copy);
      connected = true;
      await _keep({
        'takenAt': reply.takenAt.millisecondsSinceEpoch,
        if (copy != null) ...{'mark': reply.mark, 'me': copy['me']},
      });
      return copy != null;
    } on ApiException catch (e) {
      if (e.code == ApiErrorCode.deviceNotAuthorized) await _erase();
      rethrow;
    }
  }

  /// Asks what became of what was held or refused, hands in what was entered, in
  /// its order, and keeps what the desktop says.
  Future<void> _send(String token) async {
    held = false;
    final asked = await queue.undecided();
    for (var from = 0; from < asked.length; from += maxEntriesAsked) {
      final some = asked.skip(from).take(maxEntriesAsked).toList();
      final standing = await _withDesktop((api) => api.entriesStanding(token, [for (final e in some) e.opId]));
      if (await queue.learn(some, {for (final r in standing) r.opId: _answer(r)})) {
        await _keep({'mark': null});
        await _count();
      }
    }
    final key = await DeviceKey.fromSeed(base64.decode(_kept['seed']! as String));
    final deviceId = _kept['deviceId']! as String;
    while (true) {
      final batch = await queue.waiting(limit: maxEntriesPerBatch);
      if (batch.isEmpty) break;
      // Whatever becomes of them, what is here is no longer what the mark names.
      if (_kept['mark'] != null) await _keep({'mark': null});
      final results = await _withDesktop((api) async => api.enter(token, [
            for (final e in batch)
              WireOperation(
                  opId: e.opId,
                  deviceSeq: e.deviceSeq,
                  tripId: null,
                  type: e.type,
                  schemaVersion: e.schemaVersion,
                  createdAt: e.deviceCreatedAt,
                  payload: e.payload,
                  payloadSha256: e.payloadSha256,
                  signature: await key.sign(operationMessage(
                      opId: e.opId,
                      deviceId: deviceId,
                      representativeId: e.userId,
                      tripId: null,
                      deviceSeq: e.deviceSeq,
                      type: e.type,
                      schemaVersion: e.schemaVersion,
                      createdAt: e.deviceCreatedAt,
                      payloadSha256: e.payloadSha256)))
          ]));
      for (final r in results) {
        if (r.result == EntryDesk.later) {
          held = true;
        } else {
          await queue.answered(r.opId, _answer(r));
        }
      }
      await _count();
      if (held || results.isEmpty) break;
    }
  }

  static EntryAnswer _answer(EntryResult r) => (result: r.result, code: r.code, reason: r.reason);

  /// This phone may hold nothing any more: it was revoked, or its user stopped.
  Future<void> _erase() async {
    await queue.clear();
    await _forget();
    await _count();
  }

  Future<void> _forget() => _keep({'mark': null, 'me': null, 'takenAt': null, 'verifier': null, 'username': null});

  /// The database was lost, and is empty now whatever was kept about it. Its
  /// numbers begin again, under another name.
  Future<void> forgetCopy() async {
    await _keep({'lost': (_kept['lost'] as int? ?? 0) + 1});
    await _forget();
  }

  void signOut() {
    _entered = null;
    _token = null;
    connected = false;
    _changed();
  }

  Future<void> unpair() async {
    signOut();
    await _erase();
    _api?.close();
    _api = null;
    _kept = {};
    await _secrets.delete(_name);
    _changed();
  }

  static bool _missing(ApiException e) =>
      e.code == ApiErrorCode.unreachable || e.code == ApiErrorCode.untrustedServer;

  /// Runs [call] against the last known address, then the other known ones, then
  /// whatever discovery finds. Every attempt pins the same certificate.
  Future<T> _withDesktop<T>(Future<T> Function(ApiClient api) call) async {
    // A connection kept open may have died with a restarted desktop, so a
    // failure on it is tried once more from scratch.
    if (_api case final kept?) {
      try {
        return await call(kept);
      } on ApiException catch (e) {
        if (!_missing(e)) rethrow;
        kept.close();
        _api = null;
      }
    }
    final port = _kept['port']! as int;
    final tried = <Endpoint>{};
    ApiException? failure;

    Future<({T value})?> attempt(Endpoint at) async {
      if (!tried.add(at)) return null;
      final api = ApiClient(host: at.host, port: at.port, fingerprint: _kept['fingerprint']! as String);
      try {
        final value = await call(api);
        _api = api;
        if (_kept['host'] != at.host || _kept['port'] != at.port) await _keep({'host': at.host, 'port': at.port});
        return (value: value);
      } on ApiException catch (e) {
        api.close();
        if (!_missing(e)) rethrow;
        failure = e;
        return null;
      }
    }

    for (final host in [_kept['host']! as String, ...(_kept['hosts']! as List<Object?>).cast<String>()]) {
      if (await attempt((host: host, port: port)) case final result?) return result.value;
    }
    for (final endpoint in await _discover()) {
      if (await attempt(endpoint) case final result?) return result.value;
    }
    throw failure ?? const ApiException(ApiErrorCode.unreachable);
  }

  @override
  void dispose() {
    _disposed = true;
    _api?.close();
    super.dispose();
  }
}
