import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';
import 'package:khazanti_server/khazanti_server.dart';
import 'package:test/test.dart';

const hasher = PasswordHasher(memoryKiB: 1024, iterations: 1);

/// Real TLS on the loopback interface, driven by the same client the phone uses.
void main() {
  useBundledSqlite();
  late DesktopDatabase db;
  late DeviceRegistry devices;
  late Accounts accounts;
  late LocalServer server;
  late Actor boss;
  late String representativeId;
  var now = DateTime.utc(2026, 1, 1);

  setUp(() async {
    now = DateTime.utc(2026, 1, 1);
    db = DesktopDatabase(NativeDatabase.memory());
    final audit = AuditTrail(db);
    final settings = AppSettings(db);
    accounts = Accounts(db, audit, hasher: hasher);
    devices = DeviceRegistry(db, audit);
    boss = await accounts.createOwner(username: 'boss', displayName: 'Boss', password: 'correct horse');
    representativeId = await accounts.createRepresentative(boss,
        username: 'ali', displayName: 'Ali', password: 'password-1', code: 'R1');
    server = LocalServer(
        certificate: await ServerCertificate.loadOrCreate(settings),
        accounts: accounts,
        devices: devices,
        settings: settings,
        snapshots: FieldSnapshot(db),
inbox: Inbox(db, audit, Inventory(db, audit, Catalog(db, audit)),
            attachments: Directory.systemTemp.createTempSync('khazanti-inbox')),
audit: audit,
        clock: () => now,
        requestsPerMinute: 200);
    await server.start(address: InternetAddress.loopbackIPv4, port: 0);
  });
  tearDown(() async {
    await server.stop();
    await db.close();
  });

  PairingOffer offer() => server.createPairingOffer(boss, representativeId, ['127.0.0.1']);
  ApiClient client(PairingOffer o) => ApiClient(host: o.hosts.first, port: o.port, fingerprint: o.fingerprint);
  Matcher fails(String code) => throwsA(isA<ApiException>().having((e) => e.code, 'code', code));

  Future<({ApiClient api, String id, DeviceKey key, PairingOffer offer})> pair({bool confirm = true}) async {
    final o = PairingOffer.parse(offer().encode());
    final api = client(o);
    addTearDown(api.close);
    final key = await DeviceKey.generate();
    final id = await api.pair(token: o.token, key: key, platform: 'android', name: 'Phone');
    if (confirm) await devices.confirm(boss, id);
    return (api: api, id: id, key: key, offer: o);
  }

  /// A caller that does not use the application's own client.
  Future<int> raw(String method, String path, List<int> body, {String? bearer}) async {
    final http = HttpClient()..badCertificateCallback = (_, __, ___) => true;
    addTearDown(() => http.close(force: true));
    final request = await http.openUrl(method, Uri.parse('https://127.0.0.1:${offer().port}/api/v1$path'));
    if (bearer != null) request.headers.set('authorization', 'Bearer $bearer');
    request.add(body);
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    // Nothing about the insides of the desktop is told to the caller.
    expect(text, isNot(contains('.dart')));
    expect(text, isNot(contains('SQL')));
    return response.statusCode;
  }

  test('malformed and oversized requests are refused', () async {
    for (final body in ['', 'not json', '[1,2]', '{"token":1}', '{"a":"b"}']) {
      expect(await raw('POST', '/pair', utf8.encode(body)), 400, reason: body);
    }
    expect(await raw('POST', '/pair', List.filled(20 * 1024, 32)), 413);
    expect(await raw('GET', '/nothing', const []), 404);

    for (final (method, path) in [
      ('GET', '/sync/hello'),
      ('GET', '/sync/snapshot'),
      ('POST', '/sync/operations'),
      ('GET', '/sync/attachments/x'),
      ('PUT', '/sync/attachments/x?offset=0'),
    ]) {
      expect(await raw(method, path, const [], bearer: 'made-up'), 401, reason: path);
    }

    final p = await pair();
    final token = (await p.api.signIn(deviceId: p.id, key: p.key, username: 'ali', password: 'password-1')).sessionToken;
    for (final body in ['{', '{"operations":1}', '{"operations":[{}]}']) {
      expect(await raw('POST', '/sync/operations', utf8.encode(body), bearer: token), 400, reason: body);
    }
    expect(await raw('PUT', '/sync/attachments/x?offset=-1', const [1], bearer: token), 400);
    // A file this phone never declared cannot be written, whatever its name.
    expect(await raw('PUT', '/sync/attachments/..%2F..%2Fx?offset=0', const [1], bearer: token), 404);
    expect((await p.api.hello(token)).representativeCode, 'R1');
  });

  test('pair, confirm, sign in and say hello', () async {
    final p = await pair(confirm: false);
    expect(await p.api.pairingStatus(p.id, p.offer.token), 'pending');
    await expectLater(p.api.signIn(deviceId: p.id, key: p.key, username: 'ali', password: 'password-1'),
        fails(ApiErrorCode.deviceNotAuthorized));
    await devices.confirm(boss, p.id);
    expect(await p.api.pairingStatus(p.id, p.offer.token), 'active');
    final session = await p.api.signIn(deviceId: p.id, key: p.key, username: 'ali', password: 'password-1');
    expect((session.hello.representativeCode, session.hello.deviceCode), ('R1', 'D01'));
    await p.api.signOut(session.sessionToken);
    await expectLater(p.api.hello(session.sessionToken), fails(ApiErrorCode.unauthenticated));
  });

  test('the phone refuses a server with another certificate', () async {
    final o = offer();
    final api = ApiClient(host: '127.0.0.1', port: o.port, fingerprint: '0' * 64);
    addTearDown(api.close);
    await expectLater(api.pairingStatus('x', o.token), fails(ApiErrorCode.untrustedServer));
  });

  test('a pairing code registers one device and expires', () async {
    final p = await pair();
    final other = await DeviceKey.generate();
    await expectLater(p.api.pair(token: p.offer.token, key: other, platform: 'ios', name: 'Second'),
        fails(ApiErrorCode.unauthenticated));
    final late = offer();
    now = now.add(const Duration(minutes: 6));
    await expectLater(client(late).pair(token: late.token, key: other, platform: 'ios', name: 'Late'),
        fails(ApiErrorCode.unauthenticated));
    expect(await devices.all(), hasLength(1));
  });

  test('wrong password, wrong key and another account are refused', () async {
    final p = await pair();
    await expectLater(p.api.signIn(deviceId: p.id, key: p.key, username: 'ali', password: 'nope'),
        fails(ApiErrorCode.unauthenticated));
    await expectLater(
        p.api.signIn(deviceId: p.id, key: await DeviceKey.generate(), username: 'ali', password: 'password-1'),
        fails(ApiErrorCode.unauthenticated));
    await expectLater(p.api.signIn(deviceId: p.id, key: p.key, username: 'boss', password: 'correct horse'),
        fails(ApiErrorCode.unauthenticated));
  });

  test('revocation ends an open session at once; suspension does not', () async {
    final p = await pair();
    final session = await p.api.signIn(deviceId: p.id, key: p.key, username: 'ali', password: 'password-1');
    await devices.suspend(boss, p.id);
    expect((await p.api.hello(session.sessionToken)).deviceStatus, 'suspended');
    await devices.revoke(boss, p.id);
    await expectLater(p.api.hello(session.sessionToken), fails(ApiErrorCode.deviceNotAuthorized));
  });

  test('a challenge cannot be used twice', () async {
    final p = await pair();
    final http = HttpClient(context: SecurityContext(withTrustedRoots: false))
      ..badCertificateCallback = (_, __, ___) => true;
    addTearDown(() => http.close(force: true));
    Future<(int, Map<String, Object?>)> call(String method, String path, [Object? body]) async {
      final request = await http.openUrl(method, Uri.parse('https://127.0.0.1:${server.port}$apiPrefix$path'));
      if (body != null) request.write(jsonEncode(body));
      final response = await request.close();
      return (response.statusCode, jsonDecode(await utf8.decoder.bind(response).join()) as Map<String, Object?>);
    }

    final nonce = (await call('GET', '/auth/nonce?deviceId=${p.id}')).$2['nonce']! as String;
    final body = {
      'deviceId': p.id,
      'nonce': nonce,
      'username': 'ali',
      'password': 'password-1',
      'signature': base64.encode(await p.key.sign(sessionMessage(
          deviceId: p.id, nonce: nonce, username: 'ali', fingerprint: p.offer.fingerprint))),
    };
    expect((await call('POST', '/auth/session', body)).$1, 200);
    expect((await call('POST', '/auth/session', body)).$1, 401, reason: 'replayed');
    // Malformed, unexpected, oversized and unknown requests.
    expect((await call('POST', '/auth/session', 'text')).$1, 400);
    expect((await call('POST', '/auth/session', {...body, 'extra': 'x'})).$1, 400);
    expect((await call('POST', '/pair', {'token': 'x' * 20000})).$1, 413);
    expect((await call('GET', '/database')).$1, 404);
    expect((await call('GET', '/sync/hello')).$1, 401);
  });

  test('repeated attempts are rate limited', () async {
    final codes = <int>[];
    for (var i = 0; i < server.requestsPerMinute + 1; i++) {
      final api = client(offer());
      addTearDown(api.close);
      try {
        await api.pairingStatus('x', 'y');
      } on ApiException catch (e) {
        codes.add(e.status!);
      }
    }
    expect(codes.last, 429);
  });

  test('nothing answers after the server stops', () async {
    final o = offer();
    await server.stop();
    final api = client(o);
    addTearDown(api.close);
    await expectLater(api.pairingStatus('x', o.token), fails(ApiErrorCode.unreachable));
  });
}
