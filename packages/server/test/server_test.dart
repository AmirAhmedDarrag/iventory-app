import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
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
        copies: OfficeCopy(db),
        inbox: Inbox(db, audit, Inventory(db, audit, Catalog(db, audit)),
            attachments: Directory.systemTemp.createTempSync('khazanti-inbox')),
        audit: audit,
        entries: EntryDesk(db, audit, Entering.over(db, audit), clock: () => now),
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
      ('GET', '/sync/copy'),
      ('POST', '/sync/operations'),
      ('POST', '/sync/entries'),
      ('POST', '/sync/entries/standing'),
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

  group('the phone of an office user', () {
    late String userId;
    setUp(() async {
      userId = await accounts.createUser(boss,
          username: 'mona', displayName: 'Mona', password: 'password-2', role: Role.accountant, from: SignsInFrom.phone);
    });

    Future<({ApiClient api, String id, DeviceKey key, String token})> signedIn() async {
      final o = PairingOffer.parse(server.createOfficeOffer(boss, userId, ['127.0.0.1']).encode());
      expect(o.office, isTrue);
      final api = client(o);
      addTearDown(api.close);
      final key = await DeviceKey.generate();
      final id = await api.pair(token: o.token, key: key, platform: 'android', name: 'Phone', office: true);
      await expectLater(api.signIn(deviceId: id, key: key, username: 'mona', password: 'password-2'),
          fails(ApiErrorCode.deviceNotAuthorized));
      await devices.confirm(boss, id);
      final session = await api.signIn(deviceId: id, key: key, username: 'mona', password: 'password-2');
      expect((session.hello.userId, session.hello.representativeName, session.hello.representativeId),
          (userId, 'Mona', ''));
      return (api: api, id: id, key: key, token: session.sessionToken);
    }

    test('takes a copy, and only once while nothing changes', () async {
      final p = await signedIn();
      final first = await p.api.officeCopy(p.token);
      expect(OfficeCopy.actorIn(first.copy!).permissions, Role.accountant.permissions);
      expect(first.takenAt.isAtSameMomentAs(now), isTrue);
      expect((await p.api.officeCopy(p.token, have: first.mark)).copy, isNull);

      await accounts.setAccess(boss, userId, role: Role.seller, chosen: {Permission.stockView});
      final second = await p.api.officeCopy(p.token, have: first.mark);
      expect(OfficeCopy.actorIn(second.copy!).permissions, {Permission.stockView});
      final phone = DesktopDatabase(NativeDatabase.memory());
      addTearDown(phone.close);
      await OfficeCopy.put(phone, second.copy!);
      expect(await phone.select(phone.users).get(), hasLength(3));
    });

    WireOperation op(({ApiClient api, String id, DeviceKey key, String token}) p, OfficeEntry e, List<int> signature,
            {String? payload}) =>
        WireOperation(
            opId: e.opId,
            deviceSeq: e.deviceSeq,
            tripId: null,
            type: e.type,
            schemaVersion: e.schemaVersion,
            createdAt: e.deviceCreatedAt,
            payload: payload ?? e.payload,
            payloadSha256: e.payloadSha256,
            signature: signature);
    Future<List<int>> sign(String deviceId, DeviceKey key, OfficeEntry e, {String? as}) => key.sign(operationMessage(
        opId: e.opId,
        deviceId: deviceId,
        representativeId: as ?? e.userId,
        tripId: null,
        deviceSeq: e.deviceSeq,
        type: e.type,
        schemaVersion: e.schemaVersion,
        createdAt: e.deviceCreatedAt,
        payloadSha256: e.payloadSha256));

    /// Entered on a phone that holds a copy, and still waiting there.
    Future<List<OfficeEntry>> entered(({ApiClient api, String id, DeviceKey key, String token}) p, List<String> names) async {
      final phone = DesktopDatabase(NativeDatabase.memory());
      addTearDown(phone.close);
      final copy = (await p.api.officeCopy(p.token)).copy!;
      final code = (await p.api.hello(p.token)).deviceCode;
      final entering = Entering.over(phone, AuditTrail(phone), clock: () => now);
      final queue = entering.queue = PhoneQueue(phone, entering, series: () => code, clock: () => now);
      await queue.put(copy);
      for (final name in names) {
        await entering.saveMoneyCategory(OfficeCopy.actorIn(copy), name);
      }
      return queue.waiting();
    }

    test('hands in what was entered, once and only as it was signed', () async {
      final p = await signedIn();
      final told = <(String, int, int, int)>[];
      server.onEntries =
          (name, {required accepted, required held, required refused}) => told.add((name, accepted, held, refused));
      final [fuel, power, rent] = await entered(p, ['بنزين', 'كهرباء', 'إيجار']);
      final names = db.select(db.expenseCategories).map((c) => c.nameAr);

      final results = await p.api.enter(p.token, [
        op(p, fuel, await sign(p.id, p.key, fuel)),
        op(p, power, await sign(p.id, p.key, power), payload: power.payload.replaceAll('كهرباء', 'سولار')),
        op(p, rent, await sign(p.id, await DeviceKey.generate(), rent)),
      ]);
      expect([for (final r in results) (r.opId, r.result, r.code)], [
        (fuel.opId, 'accepted', null),
        (power.opId, 'refused', 'hash_mismatch'),
        (rent.opId, 'refused', 'bad_signature'),
      ]);
      expect(told, [('Mona', 1, 0, 2)]);
      expect(await names.get(), allOf(contains('بنزين'), isNot(contains('كهرباء')), isNot(contains('إيجار'))));

      // The answer was lost: the same again changes nothing.
      final again = await p.api.enter(p.token, [op(p, fuel, await sign(p.id, p.key, fuel))]);
      expect(again.single.result, 'accepted');
      expect((await names.get()).where((n) => n == 'بنزين'), hasLength(1));
      // Signed for someone else.
      final other = await p.api.enter(p.token, [op(p, rent, await sign(p.id, p.key, rent, as: boss.userId))]);
      expect(other.single.code, 'bad_signature');

      // What she may do is read from the computer, not from her copy.
      await accounts.setAccess(boss, userId, role: Role.seller, chosen: {Permission.stockView}, from: SignsInFrom.phone);
      final denied = await p.api.enter(p.token, [op(p, rent, await sign(p.id, p.key, rent))]);
      expect((denied.single.result, denied.single.code), ('refused', 'denied'));
      // Allowed again, the refused one is taken.
      await accounts.setAccess(boss, userId, role: Role.accountant, from: SignsInFrom.phone);
      expect((await p.api.enter(p.token, [op(p, rent, await sign(p.id, p.key, rent))])).single.result, 'accepted');
      expect(await names.get(), contains('إيجار'));
    });

    test('what waits for approval is asked after, and only by the phone that sent it', () async {
      await accounts.setAccess(boss, userId, role: Role.accountant,
          from: SignsInFrom.phone,
          entriesWait: true,
          chosen: Role.accountant.permissions.difference({Permission.approvalsDecide}));
      final p = await signedIn();
      final [fuel, power, rent] = await entered(p, ['بنزين', 'كهرباء', 'إيجار']);
      final wires = [for (final e in [fuel, power, rent]) op(p, e, await sign(p.id, p.key, e))];
      expect([for (final r in await p.api.enter(p.token, wires.take(2).toList())) r.result], ['held', 'held']);
      expect(await db.select(db.expenseCategories).map((c) => c.nameAr).get(), isNot(contains('بنزين')));

      final entering = Entering.over(db, AuditTrail(db), clock: () => now);
      await entering.approveEntry(boss, fuel.opId);
      await entering.rejectEntry(boss, power.opId, 'مش محتاجينه');
      final ids = [fuel.opId, power.opId, rent.opId];
      final standing = await p.api.entriesStanding(p.token, ids);
      expect({for (final r in standing) (r.opId, r.result, r.code, r.reason)}, {
        (fuel.opId, 'accepted', null, null),
        (power.opId, 'refused', 'rejected', 'مش محتاجينه'),
      });
      expect(await db.select(db.expenseCategories).map((c) => c.nameAr).get(), contains('بنزين'));

      // Another phone, even of the same person, hears nothing of them.
      final second = await signedIn();
      expect(await second.api.entriesStanding(second.token, ids), isEmpty);
      for (final body in ['{', '{"opIds":1}', '{"opIds":[1]}', '{}']) {
        expect(await raw('POST', '/sync/entries/standing', utf8.encode(body), bearer: p.token), 400, reason: body);
      }
      await expectLater(p.api.entriesStanding(p.token, List.filled(maxEntriesAsked + 1, 'x')),
          fails(ApiErrorCode.invalidRequest));
      final r = await pair();
      final session = await r.api.signIn(deviceId: r.id, key: r.key, username: 'ali', password: 'password-1');
      await expectLater(r.api.entriesStanding(session.sessionToken, ids), fails(ApiErrorCode.deviceNotAuthorized));
      await devices.suspend(boss, p.id);
      await expectLater(p.api.entriesStanding(p.token, ids), fails(ApiErrorCode.deviceNotAuthorized));
    });

    test('hands in nothing while stopped, and a representative never does', () async {
      final p = await signedIn();
      final [fuel] = await entered(p, ['بنزين']);
      final wire = op(p, fuel, await sign(p.id, p.key, fuel));
      expect(await raw('POST', '/sync/entries', utf8.encode('{"operations":[{}]}'), bearer: p.token), 400);
      await expectLater(
          p.api.enter(p.token, List.filled(maxEntriesPerBatch + 1, wire)), fails(ApiErrorCode.invalidRequest));
      await devices.suspend(boss, p.id);
      await expectLater(p.api.enter(p.token, [wire]), fails(ApiErrorCode.deviceNotAuthorized));
      final r = await pair();
      final session = await r.api.signIn(deviceId: r.id, key: r.key, username: 'ali', password: 'password-1');
      await expectLater(r.api.enter(session.sessionToken, [wire]), fails(ApiErrorCode.deviceNotAuthorized));
      expect(await db.select(db.officeEntries).get(), isEmpty);
    });

    test('is not a representative, nor the other way round', () async {
      final p = await signedIn();
      await expectLater(p.api.snapshot(p.token), fails(ApiErrorCode.deviceNotAuthorized));
      await expectLater(p.api.upload(p.token, const []), fails(ApiErrorCode.deviceNotAuthorized));
      final r = await pair();
      final session = await r.api.signIn(deviceId: r.id, key: r.key, username: 'ali', password: 'password-1');
      await expectLater(r.api.officeCopy(session.sessionToken), fails(ApiErrorCode.deviceNotAuthorized));
      // Nor does either application take the other's code.
      final key = await DeviceKey.generate();
      final forOffice = server.createOfficeOffer(boss, userId, ['127.0.0.1']), forRep = offer();
      await expectLater(r.api.pair(token: forOffice.token, key: key, platform: 'android', name: 'x'),
          fails(ApiErrorCode.unauthenticated));
      await expectLater(r.api.pair(token: forRep.token, key: key, platform: 'android', name: 'x', office: true),
          fails(ApiErrorCode.unauthenticated));
      expect(() => server.createOfficeOffer(Actor(userId: userId, displayName: 'Mona', role: Role.accountant), userId, ['x']), throwsA(isA<AccessDenied>()));
    });

    test('gets nothing once stopped, suspended or kept to the computer', () async {
      final p = await signedIn();
      expect((await accounts.signIn('mona', 'password-2')).phoneOnly, isTrue);
      await accounts.setAccess(boss, userId, role: Role.accountant, from: SignsInFrom.computer);
      expect((await accounts.signIn('mona', 'password-2')).actor, isNotNull);
      await expectLater(p.api.officeCopy(p.token), fails(ApiErrorCode.deviceNotAuthorized));
      await expectLater(p.api.signIn(deviceId: p.id, key: p.key, username: 'mona', password: 'password-2'),
          fails(ApiErrorCode.deviceNotAuthorized));
      await accounts.setAccess(boss, userId, role: Role.accountant, from: SignsInFrom.both);
      await devices.suspend(boss, p.id);
      expect((await p.api.hello(p.token)).deviceStatus, 'suspended');
      await expectLater(p.api.officeCopy(p.token), fails(ApiErrorCode.deviceNotAuthorized));
      await devices.confirm(boss, p.id);
      await p.api.officeCopy(p.token);
      await accounts.setActive(boss, userId, active: false);
      await expectLater(p.api.officeCopy(p.token), fails(ApiErrorCode.deviceNotAuthorized));
    });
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
