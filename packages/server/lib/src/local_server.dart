import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import 'package:uuid/uuid.dart';

import 'certificate.dart';

const _maxBodyBytes = 16 * 1024;
const _offerLifetime = Duration(minutes: 5);
const _approvalWait = Duration(hours: 24);
const _nonceLifetime = Duration(minutes: 1);
const _sessionLifetime = Duration(minutes: 30);
const _seenEvery = Duration(minutes: 10);

class _Offer {
  _Offer({this.representativeId, this.userId, required this.expires});

  /// Whose phone it is for: a representative's, or an office user's.
  final String? representativeId;
  final String? userId;
  DateTime expires;
  String? deviceId;
}

class _Session {
  _Session(this.deviceId, this.expires);
  final String deviceId;
  final DateTime expires;
}

class _Failure implements Exception {
  const _Failure(this.status, this.code, this.message);
  final int status;
  final String code;
  final String message;
}

const _badRequest = _Failure(400, ApiErrorCode.invalidRequest, 'The request is not valid.');
const _unauthenticated = _Failure(401, ApiErrorCode.unauthenticated, 'Sign-in failed.');
const _notAuthorized = _Failure(403, ApiErrorCode.deviceNotAuthorized, 'This device is not authorized.');

class LocalServer {
  LocalServer({
    required this.certificate,
    required Accounts accounts,
    required DeviceRegistry devices,
    required AppSettings settings,
    required AuditTrail audit,
    required FieldSnapshot snapshots,
    required Inbox inbox,
    required OfficeCopy copies,
    EntryDesk? entries,
    DateTime Function()? clock,
    void Function(Object error, StackTrace stack)? onError,
    this.requestsPerMinute = 30,
  })  : _accounts = accounts,
        _devices = devices,
        _settings = settings,
        _audit = audit,
        _snapshots = snapshots,
        _inbox = inbox,
        _copies = copies,
        _entries = entries,
        _clock = clock ?? DateTime.now,
        _onError = onError;

  final ServerCertificate certificate;

  /// Limit per client address for pairing and sign-in routes.
  final int requestsPerMinute;

  final Accounts _accounts;
  final DeviceRegistry _devices;
  final AppSettings _settings;
  final AuditTrail _audit;
  final FieldSnapshot _snapshots;
  final Inbox _inbox;
  final OfficeCopy _copies;
  final EntryDesk? _entries;
  final DateTime Function() _clock;
  final void Function(Object, StackTrace)? _onError;

  final _offers = <String, _Offer>{};
  final _nonces = <String, ({String deviceId, DateTime expires})>{};
  final _sessions = <String, _Session>{};
  final _recent = <String, List<DateTime>>{};
  HttpServer? _http;

  /// Called after a phone asks to pair, so the desktop can show it.
  void Function()? onPairingRequest;

  /// Called after an office user's phone handed in what they entered.
  void Function(String name, {required int accepted, required int held, required int refused})? onEntries;

  int get port => _http!.port;
  bool get isRunning => _http != null;

  Future<void> start({Object? address, int port = defaultPort}) async {
    if (_http != null) return;
    _http = await shelf_io.serve(handler, address ?? InternetAddress.anyIPv4, port,
        securityContext: certificate.securityContext(), poweredByHeader: null);
  }

  Future<void> stop() async {
    final server = _http;
    _http = null;
    _offers.clear();
    _nonces.clear();
    _sessions.clear();
    await server?.close(force: true);
  }

  /// A single-use code that lets one phone ask to join for this representative.
  PairingOffer createPairingOffer(Actor actor, String representativeId, List<String> hosts) =>
      _offer(actor, hosts, representativeId: representativeId);

  /// The same for an office user, whose phone gets the office program.
  PairingOffer createOfficeOffer(Actor actor, String userId, List<String> hosts) =>
      _offer(actor, hosts, userId: userId);

  PairingOffer _offer(Actor actor, List<String> hosts, {String? representativeId, String? userId}) {
    requirePermission(actor.permissions, Permission.devicesManage);
    final now = _clock();
    _offers.removeWhere((_, o) => o.expires.isBefore(now));
    final token = _random();
    _offers[token] = _Offer(representativeId: representativeId, userId: userId, expires: now.add(_offerLifetime));
    return PairingOffer(
        hosts: hosts, port: port, fingerprint: certificate.fingerprint, token: token, office: userId != null);
  }

  Handler get handler {
    final router = Router(notFoundHandler: (_) => _error(const _Failure(404, ApiErrorCode.notFound, 'Not found.')))
      ..post('$apiPrefix/pair', _pair)
      ..post('$apiPrefix/pair/office', (Request r) => _pair(r, office: true))
      ..get('$apiPrefix/pair/<deviceId>', _pairingStatus)
      ..get('$apiPrefix/auth/nonce', _nonce)
      ..post('$apiPrefix/auth/session', _signIn)
      ..delete('$apiPrefix/auth/session', _signOut)
      ..get('$apiPrefix/sync/hello', _hello)
      ..get('$apiPrefix/sync/snapshot', _snapshot)
      ..get('$apiPrefix/sync/copy', _copy)
      ..post('$apiPrefix/sync/operations', _operations)
      ..post('$apiPrefix/sync/entries', _enter)
      ..post('$apiPrefix/sync/entries/standing', _standing)
      ..get('$apiPrefix/sync/attachments/<id>', _attachmentState)
      ..put('$apiPrefix/sync/attachments/<id>', _attachmentChunk);

    return (Request request) async {
      final requestId = const Uuid().v4();
      Response response;
      try {
        if (!request.url.path.startsWith('api/v1/sync/')) _limit(request);
        response = await router.call(request);
      } on _Failure catch (failure) {
        response = _error(failure);
      } catch (error, stack) {
        // Details stay on the desktop; the caller learns only that it failed.
        _onError?.call(error, stack);
        response = _error(const _Failure(500, ApiErrorCode.internal, 'The server could not do that.'));
      }
      return response.change(headers: {'x-request-id': requestId, 'cache-control': 'no-store'});
    };
  }

  Future<Response> _pair(Request request, {bool office = false}) async {
    final body = await _body(request, const {'token', 'publicKey', 'platform', 'name', 'signature'});
    final token = body['token']!, publicKey = body['publicKey']!, platform = body['platform']!;
    final name = body['name']!.trim();
    final offer = _offers[token];
    if (offer == null || offer.deviceId != null || offer.expires.isBefore(_clock())) throw _unauthenticated;
    if (office != (offer.userId != null)) throw _unauthenticated;
    final key = _decode(publicKey);
    if (!const {'android', 'ios'}.contains(platform) || name.isEmpty || name.length > 60) throw _badRequest;
    final ok = await verifyDeviceSignature(pairingMessage(token, publicKey), _decode(body['signature']!), key);
    if (!ok) throw _unauthenticated;
    // Claimed before the first await that writes, so a code registers one device.
    if (offer.deviceId != null) throw _unauthenticated;
    offer
      ..deviceId = ''
      ..expires = _clock().add(_approvalWait);
    final device = await _devices.registerPending(
        representativeId: offer.representativeId,
        userId: offer.userId,
        publicKey: Uint8List.fromList(key),
        platform: platform,
        name: name);
    offer.deviceId = device.id;
    onPairingRequest?.call();
    return _json({'deviceId': device.id, 'deviceCode': device.deviceCode});
  }

  Future<Response> _pairingStatus(Request request, String deviceId) async {
    final offer = _offers[_bearer(request)];
    if (offer == null || offer.deviceId != deviceId) throw _unauthenticated;
    return _json({'status': (await _devices.find(deviceId))!.device.status});
  }

  Future<Response> _nonce(Request request) async {
    final deviceId = request.url.queryParameters['deviceId'] ?? '';
    final now = _clock();
    _nonces.removeWhere((_, n) => n.expires.isBefore(now));
    if (deviceId.isEmpty || deviceId.length > 64 || _nonces.length > 1000) throw _badRequest;
    final nonce = _random();
    _nonces[nonce] = (deviceId: deviceId, expires: now.add(_nonceLifetime));
    return _json({'nonce': nonce});
  }

  Future<Response> _signIn(Request request) async {
    final body = await _body(request, const {'deviceId', 'nonce', 'username', 'password', 'signature'});
    final deviceId = body['deviceId']!, username = body['username']!;
    final challenge = _nonces.remove(body['nonce']); // single use, whatever happens next
    if (challenge == null || challenge.deviceId != deviceId || challenge.expires.isBefore(_clock())) {
      throw _unauthenticated;
    }
    final paired = await _devices.find(deviceId);
    if (paired == null) throw _unauthenticated;
    final message = sessionMessage(
        deviceId: deviceId, nonce: body['nonce']!, username: username, fingerprint: certificate.fingerprint);
    if (!await verifyDeviceSignature(message, _decode(body['signature']!), paired.device.publicKey)) {
      await _audit.record('security.bad_device_signature', deviceId: deviceId);
      throw _unauthenticated;
    }
    _requireUsable(paired);
    // Checked before the password, so one device cannot try other accounts.
    if (username.trim().toLowerCase() != paired.user.username.toLowerCase()) throw _unauthenticated;
    final result = await _accounts.checkCredentials(username, body['password']!);
    if (result.actor == null) throw _unauthenticated;
    final token = _random();
    final now = _clock();
    _sessions.removeWhere((_, s) => s.expires.isBefore(now));
    _sessions[token] = _Session(deviceId, now.add(_sessionLifetime));
    return _json({'token': token});
  }

  Future<Response> _signOut(Request request) async {
    _sessions.remove(_bearer(request));
    return _json(const {});
  }

  Future<Response> _hello(Request request) async {
    final device = await _authenticate(request);
    await _devices.touch(device.device.id);
    return _json(ServerHello(
      userId: device.user.id,
      representativeId: device.representative?.id ?? '',
      serverEpoch: await _settings.serverEpoch(),
      serverTime: _clock().toUtc(),
      deviceStatus: device.device.status,
      representativeName: device.user.displayName,
      representativeCode: device.representative?.code ?? '',
      deviceCode: device.device.deviceCode,
    ).toJson());
  }

  /// Reference data goes only to a fully active device.
  Future<Response> _snapshot(Request request) async {
    final (device, representative) = await _representative(request);
    if (DeviceStatus.parse(device.device.status) != DeviceStatus.active) throw _notAuthorized;
    await _devices.touch(device.device.id);
    return _json(await _snapshots.forRepresentative(representative.id));
  }

  /// The office program on a phone takes what its user may see now, so what was
  /// taken from them is gone from the phone with the next copy.
  Future<Response> _copy(Request request) async {
    final device = await _active(request);
    // Not each time: the devices page is part of the copy, and would never be the same twice.
    final now = _clock();
    if (now.millisecondsSinceEpoch - (device.device.lastSeenAt ?? 0) > _seenEvery.inMilliseconds) {
      await _devices.touch(device.device.id);
    }
    final copy = await _copies.forUser(device.user);
    final headers = {
      'content-type': 'application/json',
      copyMarkHeader: copy.mark,
      copyTimeHeader: '${now.millisecondsSinceEpoch}',
    };
    if (request.url.queryParameters['have'] == copy.mark) return Response.ok('{}', headers: headers);
    return Response.ok(copy.packed, headers: {...headers, 'content-encoding': 'gzip'});
  }

  /// A suspended phone may still hand in its work.
  Future<Response> _operations(Request request) async {
    final (device, representative) = await _representative(request);
    final from = (
      deviceId: device.device.id,
      representativeId: representative.id,
      userId: device.user.id,
    );
    final results = <Map<String, Object?>>[];
    for (final op in await _handed(request, maxOperationsPerBatch)) {
      final ack = await _accept(from, device.device.publicKey, op);
      results.add({'opId': op.opId, 'result': ack.result, 'code': ack.code});
    }
    return _json({'results': results});
  }

  /// All that was handed in, or none of it when one is not as it should be.
  Future<List<WireOperation>> _handed(Request request, int limit) async {
    // Payloads travel as base64 inside JSON.
    final json = await _read(request, maxBatchBytes * 2);
    if (json case {'operations': final List<Object?> list} when list.length <= limit) {
      return [for (final item in list) WireOperation.tryParse(item) ?? (throw _badRequest)];
    }
    throw _badRequest;
  }

  /// What an office user entered on their phone, carried out as that user in the
  /// order it came. What they may do is read again for each.
  Future<Response> _enter(Request request) async {
    final desk = _entries;
    if (desk == null) throw const _Failure(404, ApiErrorCode.notFound, 'Not found.');
    await _active(request);
    final ops = await _handed(request, maxEntriesPerBatch);
    final results = <Map<String, Object?>>[];
    var accepted = 0, held = 0, refused = 0;
    String? name;
    for (final op in ops) {
      final device = await _active(request);
      name = device.user.displayName;
      final problem = await _proven(op, device.device.id, device.user.id, device.device.publicKey);
      final answer = problem == null
          ? await desk.accept(device.device, device.user, _submitted(op))
          : (result: EntryState.refused, code: problem, reason: null);
      if (answer.result == EntryState.accepted) accepted++;
      if (answer.result == EntryState.held) held++;
      if (answer.result == EntryState.refused) refused++;
      results.add(_told(op.opId, answer));
      if (answer.result == EntryDesk.later) break;
    }
    if (accepted + held + refused > 0) onEntries?.call(name!, accepted: accepted, held: held, refused: refused);
    return _json({'results': results});
  }

  static Map<String, Object?> _told(String opId, EntryAnswer a) =>
      {'opId': opId, 'result': a.result, 'code': a.code, 'reason': a.reason};

  /// How what this phone handed in before stands now.
  Future<Response> _standing(Request request) async {
    final desk = _entries;
    if (desk == null) throw const _Failure(404, ApiErrorCode.notFound, 'Not found.');
    final device = await _active(request);
    if (await _read(request, _maxBodyBytes) case {'opIds': final List<Object?> ids} when ids.length <= maxEntriesAsked && ids.every((id) => id is String)) {
      final standing = await desk.standing(device.device.id, ids.cast<String>());
      return _json({'results': [for (final e in standing.entries) _told(e.key, e.value)]});
    }
    throw _badRequest;
  }

  /// The phone of an office user, not stopped.
  Future<PairedDevice> _active(Request request) async {
    final device = await _authenticate(request);
    if (device.representative != null || DeviceStatus.parse(device.device.status) != DeviceStatus.active) {
      throw _notAuthorized;
    }
    return device;
  }

  Future<Acknowledgment> _accept(Submitter from, List<int> publicKey, WireOperation op) async {
    final problem = await _proven(op, from.deviceId, from.representativeId, publicKey);
    return problem == null ? await _inbox.accept(from, _submitted(op)) : (result: 'rejected_transport', code: problem);
  }

  /// Null when [op] is whole and was signed by this phone for this person.
  Future<String?> _proven(WireOperation op, String deviceId, String personId, List<int> publicKey) async {
    if (sha256.convert(utf8.encode(op.payload)).toString() != op.payloadSha256) return 'hash_mismatch';
    final message = operationMessage(
        opId: op.opId,
        deviceId: deviceId,
        representativeId: personId,
        tripId: op.tripId,
        deviceSeq: op.deviceSeq,
        type: op.type,
        schemaVersion: op.schemaVersion,
        createdAt: op.createdAt,
        payloadSha256: op.payloadSha256);
    if (!await verifyDeviceSignature(message, op.signature, publicKey)) {
      await _audit.record('security.bad_operation_signature', deviceId: deviceId);
      return 'bad_signature';
    }
    return null;
  }

  static SubmittedOperation _submitted(WireOperation op) => (
        opId: op.opId,
        deviceSeq: op.deviceSeq,
        tripId: op.tripId,
        type: op.type,
        schemaVersion: op.schemaVersion,
        createdAt: op.createdAt,
        payload: op.payload,
        payloadSha256: op.payloadSha256,
        signature: Uint8List.fromList(op.signature),
      );

  Future<Response> _attachmentState(Request request, String id) async {
    final device = await _authenticate(request);
    final state = await _inbox.attachmentState(device.device.id, id);
    if (state == null) throw const _Failure(404, ApiErrorCode.notFound, 'Not found.');
    return _json({'received': state.received, 'complete': state.complete});
  }

  Future<Response> _attachmentChunk(Request request, String id) async {
    final device = await _authenticate(request);
    final offset = int.tryParse(request.url.queryParameters['offset'] ?? '');
    if (offset == null || offset < 0) throw _badRequest;
    final state =
        await _inbox.writeChunk(device.device.id, id, offset, await _bytes(request, attachmentChunkBytes));
    if (state == null) throw const _Failure(404, ApiErrorCode.notFound, 'Not found.');
    return _json({'received': state.received, 'complete': state.complete});
  }

  /// Device status is read on every request, so revocation is immediate.
  Future<PairedDevice> _authenticate(Request request) async {
    final session = _sessions[_bearer(request)];
    if (session == null || session.expires.isBefore(_clock())) throw _unauthenticated;
    final paired = await _devices.find(session.deviceId);
    if (paired == null) throw _unauthenticated;
    _requireUsable(paired);
    return paired;
  }

  /// For what only a representative's phone does.
  Future<(PairedDevice, Representative)> _representative(Request request) async {
    final device = await _authenticate(request);
    return (device, device.representative ?? (throw _notAuthorized));
  }

  /// Suspended devices may still connect so unsent work can be uploaded.
  void _requireUsable(PairedDevice paired) {
    final status = DeviceStatus.parse(paired.device.status);
    if (status != DeviceStatus.active && status != DeviceStatus.suspended) throw _notAuthorized;
    if (paired.user.isActive != 1) throw _notAuthorized;
    if (paired.representative == null && !SignsInFrom.of(paired.user).onPhone) throw _notAuthorized;
  }

  void _limit(Request request) {
    final info = request.context['shelf.io.connection_info'];
    final client = info is HttpConnectionInfo ? info.remoteAddress.address : 'local';
    final now = _clock();
    final recent = _recent.putIfAbsent(client, () => [])
      ..removeWhere((t) => now.difference(t) > const Duration(minutes: 1));
    if (recent.length >= requestsPerMinute) {
      throw const _Failure(429, ApiErrorCode.rateLimited, 'Too many requests. Wait a minute.');
    }
    recent.add(now);
  }

  /// Exactly the expected fields, all strings, within a size limit.
  Future<List<int>> _bytes(Request request, int limit) async {
    const tooLarge = _Failure(413, ApiErrorCode.payloadTooLarge, 'The request is too large.');
    final bytes = <int>[];
    var received = 0;
    await for (final chunk in request.read()) {
      received += chunk.length;
      // A modest overrun is read and discarded so the sender gets the answer;
      // a large one is cut off.
      if (received > limit * 4) throw tooLarge;
      if (received <= limit) bytes.addAll(chunk);
    }
    if (received > limit) throw tooLarge;
    return bytes;
  }

  Future<Object?> _read(Request request, int limit) async {
    final bytes = await _bytes(request, limit);
    try {
      return jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw _badRequest;
    }
  }

  Future<Map<String, String>> _body(Request request, Set<String> fields) async {
    final json = await _read(request, _maxBodyBytes);
    if (json is! Map<String, Object?> ||
        json.length != fields.length ||
        !fields.every((f) => json[f] is String)) {
      throw _badRequest;
    }
    return json.cast<String, String>();
  }

  static String _bearer(Request request) {
    final header = request.headers['authorization'] ?? '';
    return header.startsWith('Bearer ') ? header.substring(7) : '';
  }

  static List<int> _decode(String value) {
    try {
      return base64.decode(value);
    } on FormatException {
      throw _badRequest;
    }
  }

  static String _random() {
    final random = Random.secure();
    return base64Url.encode(List.generate(32, (_) => random.nextInt(256))).replaceAll('=', '');
  }

  static Response _json(Map<String, Object?> body, [int status = 200]) =>
      Response(status, body: jsonEncode(body), headers: {'content-type': 'application/json'});

  static Response _error(_Failure f) => _json({
        'error': {'code': f.code, 'message': f.message}
      }, f.status);
}
