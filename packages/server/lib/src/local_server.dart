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

class _Offer {
  _Offer(this.representativeId, this.expires);
  final String representativeId;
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
    DateTime Function()? clock,
    void Function(Object error, StackTrace stack)? onError,
    this.requestsPerMinute = 30,
  })  : _accounts = accounts,
        _devices = devices,
        _settings = settings,
        _audit = audit,
        _snapshots = snapshots,
        _inbox = inbox,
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
  final DateTime Function() _clock;
  final void Function(Object, StackTrace)? _onError;

  final _offers = <String, _Offer>{};
  final _nonces = <String, ({String deviceId, DateTime expires})>{};
  final _sessions = <String, _Session>{};
  final _recent = <String, List<DateTime>>{};
  HttpServer? _http;

  /// Called after a phone asks to pair, so the desktop can show it.
  void Function()? onPairingRequest;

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
  PairingOffer createPairingOffer(Actor actor, String representativeId, List<String> hosts) {
    requirePermission(actor.role, Permission.devicesManage);
    final now = _clock();
    _offers.removeWhere((_, o) => o.expires.isBefore(now));
    final token = _random();
    _offers[token] = _Offer(representativeId, now.add(_offerLifetime));
    return PairingOffer(hosts: hosts, port: port, fingerprint: certificate.fingerprint, token: token);
  }

  Handler get handler {
    final router = Router(notFoundHandler: (_) => _error(const _Failure(404, ApiErrorCode.notFound, 'Not found.')))
      ..post('$apiPrefix/pair', _pair)
      ..get('$apiPrefix/pair/<deviceId>', _pairingStatus)
      ..get('$apiPrefix/auth/nonce', _nonce)
      ..post('$apiPrefix/auth/session', _signIn)
      ..delete('$apiPrefix/auth/session', _signOut)
      ..get('$apiPrefix/sync/hello', _hello)
      ..get('$apiPrefix/sync/snapshot', _snapshot)
      ..post('$apiPrefix/sync/operations', _operations)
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

  Future<Response> _pair(Request request) async {
    final body = await _body(request, const {'token', 'publicKey', 'platform', 'name', 'signature'});
    final token = body['token']!, publicKey = body['publicKey']!, platform = body['platform']!;
    final name = body['name']!.trim();
    final offer = _offers[token];
    if (offer == null || offer.deviceId != null || offer.expires.isBefore(_clock())) throw _unauthenticated;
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
      representativeId: device.representative.id,
      serverEpoch: await _settings.serverEpoch(),
      serverTime: _clock().toUtc(),
      deviceStatus: device.device.status,
      representativeName: device.user.displayName,
      representativeCode: device.representative.code,
      deviceCode: device.device.deviceCode,
    ).toJson());
  }

  /// Reference data goes only to a fully active device.
  Future<Response> _snapshot(Request request) async {
    final device = await _authenticate(request);
    if (DeviceStatus.parse(device.device.status) != DeviceStatus.active) throw _notAuthorized;
    await _devices.touch(device.device.id);
    return _json(await _snapshots.forRepresentative(device.representative.id));
  }

  /// A suspended phone may still hand in its work.
  Future<Response> _operations(Request request) async {
    final device = await _authenticate(request);
    final Object? json;
    try {
      // Payloads travel as base64 inside JSON.
      json = jsonDecode(utf8.decode(await _bytes(request, maxBatchBytes * 2)));
    } on FormatException {
      throw _badRequest;
    }
    if (json case {'operations': final List<Object?> list} when list.length <= maxOperationsPerBatch) {
      final from = (
        deviceId: device.device.id,
        representativeId: device.representative.id,
        userId: device.user.id,
      );
      final results = <Map<String, Object?>>[];
      for (final item in list) {
        final op = WireOperation.tryParse(item);
        if (op == null) throw _badRequest;
        final ack = await _accept(from, device.device.publicKey, op);
        results.add({'opId': op.opId, 'result': ack.result, 'code': ack.code});
      }
      return _json({'results': results});
    }
    throw _badRequest;
  }

  Future<Acknowledgment> _accept(Submitter from, List<int> publicKey, WireOperation op) async {
    if (sha256.convert(utf8.encode(op.payload)).toString() != op.payloadSha256) {
      return (result: 'rejected_transport', code: 'hash_mismatch');
    }
    final message = operationMessage(
        opId: op.opId,
        deviceId: from.deviceId,
        representativeId: from.representativeId,
        tripId: op.tripId,
        deviceSeq: op.deviceSeq,
        type: op.type,
        schemaVersion: op.schemaVersion,
        createdAt: op.createdAt,
        payloadSha256: op.payloadSha256);
    if (!await verifyDeviceSignature(message, op.signature, publicKey)) {
      await _audit.record('security.bad_operation_signature', deviceId: from.deviceId);
      return (result: 'rejected_transport', code: 'bad_signature');
    }
    return _inbox.accept(from, (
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
  }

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

  /// Suspended devices may still connect so unsent work can be uploaded.
  void _requireUsable(PairedDevice paired) {
    final status = DeviceStatus.parse(paired.device.status);
    if (status != DeviceStatus.active && status != DeviceStatus.suspended) throw _notAuthorized;
    if (paired.user.isActive != 1) throw _notAuthorized;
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

  Future<Map<String, String>> _body(Request request, Set<String> fields) async {
    final bytes = await _bytes(request, _maxBodyBytes);
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw _badRequest;
    }
    if (json is! Map<String, Object?> ||
        json.length != fields.length ||
        !fields.every((f) => json is Map && json[f] is String)) {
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
