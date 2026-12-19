import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'messages.dart';
import 'signing.dart';

class ApiException implements Exception {
  const ApiException(this.code, [this.message = '', this.status]);
  final String code;
  final String message;
  final int? status;
  @override
  String toString() => 'ApiException($code, $message)';
}

/// The phone's side of the local API. It trusts exactly one certificate: the
/// one whose fingerprint came from the pairing code.
class ApiClient {
  ApiClient({required this.host, required this.port, required this.fingerprint}) {
    _http = HttpClient(context: SecurityContext(withTrustedRoots: false))
      ..connectionTimeout = const Duration(seconds: 4)
      // With no trusted roots every certificate arrives here to be judged.
      ..badCertificateCallback = (certificate, _, __) {
        final matches = sha256.convert(certificate.der).toString() == fingerprint;
        if (!matches) _sawWrongCertificate = true;
        return matches;
      };
  }

  final String host;
  final int port;
  final String fingerprint;
  late final HttpClient _http;
  var _sawWrongCertificate = false;

  Future<String> pair(
      {required String token, required DeviceKey key, required String platform, required String name}) async {
    final publicKey = base64.encode(key.publicKey);
    final reply = await _send('POST', '/pair', body: {
      'token': token,
      'publicKey': publicKey,
      'platform': platform,
      'name': name,
      'signature': base64.encode(await key.sign(pairingMessage(token, publicKey))),
    });
    return reply['deviceId']! as String;
  }

  Future<String> pairingStatus(String deviceId, String token) async {
    final reply = await _send('GET', '/pair/$deviceId', bearer: token);
    return reply['status']! as String;
  }

  Future<({String sessionToken, ServerHello hello})> signIn(
      {required String deviceId,
      required DeviceKey key,
      required String username,
      required String password}) async {
    final challenge = await _send('GET', '/auth/nonce?deviceId=${Uri.encodeQueryComponent(deviceId)}');
    final nonce = challenge['nonce']! as String;
    final signature = await key.sign(sessionMessage(
        deviceId: deviceId, nonce: nonce, username: username, fingerprint: fingerprint));
    final reply = await _send('POST', '/auth/session', body: {
      'deviceId': deviceId,
      'nonce': nonce,
      'username': username,
      'password': password,
      'signature': base64.encode(signature),
    });
    final token = reply['token']! as String;
    return (sessionToken: token, hello: await hello(token));
  }

  Future<ServerHello> hello(String sessionToken) async =>
      ServerHello.fromJson(await _send('GET', '/sync/hello', bearer: sessionToken));

  /// The representative's reference data, trip and stock.
  Future<Map<String, Object?>> snapshot(String sessionToken) =>
      _send('GET', '/sync/snapshot', bearer: sessionToken);

  /// One answer per operation, each given after the desktop stored it.
  Future<List<OperationResult>> upload(String sessionToken, List<WireOperation> operations) async {
    final reply = await _send('POST', '/sync/operations',
        bearer: sessionToken, body: {'operations': [for (final op in operations) op.toJson()]});
    final results = reply['results'];
    if (results is! List<Object?>) throw const ApiException(ApiErrorCode.internal, 'bad response');
    return [
      for (final r in results.cast<Map<String, Object?>>())
        (opId: r['opId']! as String, result: r['result']! as String, code: r['code'] as String?)
    ];
  }

  Future<({int received, bool complete})> attachmentState(String sessionToken, String id) async {
    final reply = await _send('GET', '/sync/attachments/$id', bearer: sessionToken);
    return (received: reply['received']! as int, complete: reply['complete']! as bool);
  }

  Future<({int received, bool complete})> putChunk(
      String sessionToken, String id, int offset, List<int> bytes) async {
    final reply =
        await _send('PUT', '/sync/attachments/$id?offset=$offset', bearer: sessionToken, bytes: bytes);
    return (received: reply['received']! as int, complete: reply['complete']! as bool);
  }

  Future<void> signOut(String sessionToken) => _send('DELETE', '/auth/session', bearer: sessionToken);

  void close() => _http.close(force: true);

  Future<Map<String, Object?>> _send(String method, String path,
      {Map<String, Object?>? body, List<int>? bytes, String? bearer}) async {
    _sawWrongCertificate = false;
    try {
      final uri = Uri.parse('https://${host.contains(':') ? '[$host]' : host}:$port$apiPrefix$path');
      final request = await _http.openUrl(method, uri).timeout(const Duration(seconds: 8));
      request.followRedirects = false;
      if (bearer != null) request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $bearer');
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.add(utf8.encode(jsonEncode(body)));
      }
      if (bytes != null) {
        request.headers.contentType = ContentType.binary;
        request.add(bytes);
      }
      final response = await request.close().timeout(const Duration(seconds: 20));
      final text = await utf8.decoder.bind(response).join().timeout(const Duration(seconds: 20));
      final Object? json = jsonDecode(text);
      if (json is! Map<String, Object?>) throw const ApiException(ApiErrorCode.internal, 'bad response');
      if (response.statusCode >= 400) {
        final error = json['error'];
        if (error case {'code': final String code, 'message': final String message}) {
          throw ApiException(code, message, response.statusCode);
        }
        throw ApiException(ApiErrorCode.internal, 'bad response', response.statusCode);
      }
      return json;
    } on ApiException {
      rethrow;
    } on HandshakeException catch (e) {
      throw ApiException(
          _sawWrongCertificate ? ApiErrorCode.untrustedServer : ApiErrorCode.unreachable, e.message);
    } on IOException catch (e) {
      throw ApiException(ApiErrorCode.unreachable, '$e');
    } on TimeoutException {
      throw const ApiException(ApiErrorCode.unreachable, 'timeout');
    } on FormatException {
      throw const ApiException(ApiErrorCode.internal, 'bad response');
    }
  }
}
