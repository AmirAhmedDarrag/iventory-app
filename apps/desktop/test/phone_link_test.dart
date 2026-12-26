import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_desktop/src/phone_link.dart';
import 'package:khazanti_desktop/src/services.dart' show SecretStore;
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';
import 'package:khazanti_server/khazanti_server.dart';

import '../../../packages/data/test/office_world.dart' show cheapHasher, stateOf;

class _Secrets implements SecretStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

/// The Wi-Fi between the phone and the computer: it can be down, go dead
/// without a word, or break off after so many bytes.
class _Network {
  _Network._(this._socket, this._to);
  static Future<_Network> to(int port) async {
    final network = _Network._(await ServerSocket.bind(InternetAddress.loopbackIPv4, 0), port);
    network._socket.listen(network._join);
    return network;
  }

  final ServerSocket _socket;
  final int _to;
  final _open = <Socket>{};
  int get port => _socket.port;

  var down = false, dead = false;

  /// What may still pass, both ways together, before everything breaks off.
  int? left;

  void cut() {
    for (final s in [..._open]) {
      s.destroy();
    }
    _open.clear();
  }

  Future<void> _join(Socket phone) async {
    if (down) return phone.destroy();
    final Socket office;
    try {
      office = await Socket.connect(InternetAddress.loopbackIPv4, _to);
    } on SocketException {
      return phone.destroy();
    }
    _open.addAll([phone, office]);
    void pass(Socket from, Socket to) {
      to.done.ignore();
      from.listen((bytes) {
        // Broken off already: what still arrives is lost.
        if (dead || !_open.contains(from)) return;
        if (left case final n?) {
          left = n - bytes.length;
          if (left! <= 0) {
            if (n > 0) to.add(bytes.sublist(0, n));
            left = null;
            down = true;
            // These alone: another connection may have been made before they are gone.
            final broken = [..._open];
            _open.clear();
            to.flush().whenComplete(() {
              for (final s in broken) {
                s.destroy();
              }
            }).ignore();
            return;
          }
        }
        to.add(bytes);
      }, onDone: () => to.destroy(), onError: (_) => to.destroy());
    }

    pass(phone, office);
    pass(office, phone);
  }

  Future<void> close() async {
    cut();
    await _socket.close();
  }
}

/// A computer with invented work, and phones that reach it over a [_Network].
class _Office {
  _Office(this.db, this.server, this.network, this.owner, this.accounts, this.devices);

  static Future<_Office> open() async {
    final db = memoryDesktop(), audit = AuditTrail(db), settings = AppSettings(db);
    await fillSampleWork(db, arabic: true, business: 'محل', hasher: cheapHasher);
    final accounts = Accounts(db, audit, hasher: cheapHasher), devices = DeviceRegistry(db, audit);
    final server = LocalServer(
        certificate: await ServerCertificate.loadOrCreate(settings),
        accounts: accounts,
        devices: devices,
        settings: settings,
        audit: audit,
        entries: EntryDesk(db, audit, Entering.over(db, audit)),
        snapshots: FieldSnapshot(db),
        copies: OfficeCopy(db),
        inbox: Inbox(db, audit, Inventory(db, audit, Catalog(db, audit)), attachments: Directory.systemTemp),
        requestsPerMinute: 1 << 20);
    await server.start(address: InternetAddress.loopbackIPv4, port: 0);
    final owner = await (db.select(db.users)..where((u) => u.roleId.equals(Role.owner.code))).getSingle();
    final office = _Office(db, server, await _Network.to(server.port), actorOf(owner), accounts, devices);
    addTearDown(() async {
      await office.network.close();
      await server.stop();
      await db.close();
    });
    return office;
  }

  final DesktopDatabase db;
  final LocalServer server;
  final _Network network;
  final Actor owner;
  final Accounts accounts;
  final DeviceRegistry devices;
  late final entering = Entering.over(db, AuditTrail(db));

  Future<_Phone> phone(String username, String password, String userId) async {
    final local = memoryDesktop(), entering = Entering.over(local, AuditTrail(local));
    final link = PhoneLink(local, _Secrets(), entering, discover: () async => [], hasher: cheapHasher);
    await link.load();
    final offer = PairingOffer.parse(server.createOfficeOffer(owner, userId, ['127.0.0.1']).encode());
    await link.pair(
        PairingOffer(
            hosts: offer.hosts,
            port: network.port,
            token: offer.token,
            fingerprint: offer.fingerprint,
            office: true),
        phone: 'Phone');
    final waiting = (await devices.all()).firstWhere((d) => d.device.status == DeviceStatus.pending.name);
    await devices.confirm(owner, waiting.device.id);
    await link.checkApproval();
    final actor = await link.signIn(username, password);
    addTearDown(() async {
      link.dispose();
      await local.close();
    });
    return _Phone(this, local, entering, link, actor);
  }

  Future<_Phone> own() => phone('sample-office', sampleOfficePassword, owner.userId);
}

class _Phone {
  _Phone(this.office, this.db, this.entering, this.link, this.actor);
  final _Office office;
  final DesktopDatabase db;
  final Entering entering;
  final PhoneLink link;
  final Actor actor;

  Future<void> customer(String name) => entering.saveCustomer(actor, CustomerInput(name: name));

  /// Tries, and answers whether it came through.
  Future<bool> update() async {
    try {
      await link.refresh();
      return true;
    } on ApiException catch (e) {
      expect(e.code, ApiErrorCode.unreachable);
      return false;
    }
  }

  /// What is here is what the computer would hand over now, and nothing waits.
  Future<void> same() async {
    final fresh = memoryDesktop();
    final copy = await OfficeCopy(office.db)
        .forUser(await (office.db.select(office.db.users)..where((u) => u.id.equals(actor.userId))).getSingle());
    await OfficeCopy.put(fresh, jsonDecode(utf8.decode(gzip.decode(copy.packed))) as Map<String, Object?>);
    final here = await stateOf(db), there = await stateOf(fresh);
    await fresh.close();
    for (final part in there.keys) {
      expect(here[part], there[part], reason: part);
    }
    expect(link.counts.waiting, 0);
  }
}

void main() {
  useBundledSqlite();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  Future<int> named(_Office office, String name) async =>
      (await office.entering.customers.list()).where((c) => c.customer.name == name).length;

  test('the answer is lost after everything was entered: it is not entered twice', () async {
    final office = await _Office.open(), phone = await office.own();
    await phone.customer('الأول');
    await phone.customer('الثاني');
    var arrived = 0;
    office.server.onEntries = (_, {required accepted, required held, required refused}) {
      arrived++;
      // Stored on the computer, and the line breaks before it can say so.
      office.network
        ..down = true
        ..cut();
    };
    expect(await phone.update(), isFalse);
    expect(arrived, 1);
    expect(await named(office, 'الأول'), 1);
    expect(phone.link.counts.waiting, 2);
    expect(phone.link.connected, isFalse);
    // Work goes on meanwhile.
    await phone.customer('الثالث');
    office.server.onEntries = null;
    office.network.down = false;
    expect(await phone.update(), isTrue);
    for (final name in ['الأول', 'الثاني', 'الثالث']) {
      expect(await named(office, name), 1, reason: name);
    }
    await phone.same();
  });

  test('the network goes dead without a word: what is entered is not held up', () async {
    final office = await _Office.open(), phone = await office.own();
    office.network.dead = true;
    final hanging = phone.update();
    await phone.customer('في الطريق').timeout(const Duration(seconds: 5));
    expect((await phone.entering.customers.list()).map((c) => c.customer.name), contains('في الطريق'));
    office.network
      ..dead = false
      ..down = true
      ..cut();
    expect(await hanging, isFalse);
    office.network.down = false;
    expect(await phone.update(), isTrue);
    expect(await named(office, 'في الطريق'), 1);
    await phone.same();
  });

  test('more than one sending holds, broken off between two of them', () async {
    final office = await _Office.open(), phone = await office.own();
    const count = maxEntriesPerBatch * 2 + 5;
    for (var i = 0; i < count; i++) {
      await phone.customer('عميل رقم $i');
    }
    office.server.onEntries = (_, {required accepted, required held, required refused}) {
      expect(accepted, maxEntriesPerBatch);
      // The next connection finds nobody there.
      office.server.onEntries = (_, {required accepted, required held, required refused}) => office.network
        ..down = true
        ..cut();
    };
    expect(await phone.update(), isFalse);
    // The first was answered, the second was not.
    expect(phone.link.counts.waiting, count - maxEntriesPerBatch);
    office.server.onEntries = null;
    office.network.down = false;
    expect(await phone.update(), isTrue);
    expect((await office.entering.customers.list()).where((c) => c.customer.name.startsWith('عميل رقم')),
        hasLength(count));
    await phone.same();
  });

  test('the decision on what waits comes through a line that breaks', () async {
    final office = await _Office.open();
    final id = await office.accounts.createUser(office.owner,
        username: 'waits', displayName: 'نهى', password: 'password-1', role: Role.seller,
        chosen: {...Role.seller.permissions, Permission.customersManage}, entriesWait: true);
    final phone = await office.phone('waits', 'password-1', id);
    await phone.customer('يوافق عليه');
    await phone.customer('يترفض');
    expect(await phone.update(), isTrue);
    expect(phone.link.counts, (waiting: 0, held: 2, refused: 0));
    final [yes, no] = await office.entering.review.queue();
    await office.entering.approveEntry(office.owner, yes.entry.opId);
    await office.entering.rejectEntry(office.owner, no.entry.opId, 'مكرر');
    // Enough to begin with, and not to end.
    for (final bytes in [600, 2000, 4000, 9000]) {
      office.network
        ..down = false
        ..cut()
        ..left = bytes;
      await phone.update();
    }
    office.network
      ..left = null
      ..down = false;
    expect(await phone.update(), isTrue);
    expect(phone.link.counts, (waiting: 0, held: 0, refused: 1));
    expect((await phone.link.queue.all()).firstWhere((e) => e.state == EntryState.refused).reason, 'مكرر');
    await phone.same();
    // What was rejected is let go of here alone, and what still waits there too.
    await phone.link.giveUp((await phone.link.queue.all()).firstWhere((e) => e.state == EntryState.refused));
    await phone.customer('رجعت فيه');
    expect(await phone.update(), isTrue);
    await phone.link.giveUp((await phone.link.queue.undecided()).single);
    expect(phone.link.counts, (waiting: 1, held: 0, refused: 0));
    expect(await phone.update(), isTrue);
    expect(await office.entering.review.queue(), isEmpty);
    await phone.same();
  });

  test('broken off anywhere, again and again, with work on both sides: the same in the end', () async {
    final office = await _Office.open(), phone = await office.own();
    final id = await office.accounts.createUser(office.owner,
        username: 'waits', displayName: 'نهى', password: 'password-1', role: Role.seller,
        chosen: {...Role.seller.permissions, Permission.customersManage}, entriesWait: true);
    final other = await office.phone('waits', 'password-1', id);
    final chance = Random(20), entered = <String>[];
    final main = (await office.entering.inventory.warehouses()).first.id;
    var broken = 0, decided = 0;

    /// What stands on something that was rejected can only be rejected as well.
    Future<void> approve(EntryToDecide x) async {
      try {
        await office.entering.approveEntry(office.owner, x.entry.opId, force: true);
      } on RecordException catch (e) {
        expect(e.field, 'missing');
        entered.remove(x.args['name']);
        await office.entering.rejectEntry(office.owner, x.entry.opId, 'صاحبها مرفوض');
      }
    }

    Future<void> work(_Phone p, String name) async {
      final e = p.entering;
      final shops = await e.customers.list(), shop = shops[chance.nextInt(shops.length)].customer;
      switch (chance.nextInt(5)) {
        case 0 || 1:
          await p.customer(name);
          entered.add(name);
        case 2:
          await e.receive(p.actor, customerId: shop.id, amount: 100 + chance.nextInt(900)).then((_) {}, onError: (_) {});
        case 3:
          await e.saveCustomer(p.actor,
              CustomerInput(name: shop.name, phone: '01${chance.nextInt(1000)}', creditLimit: shop.creditLimit), id: shop.id);
        default:
          final held = await e.inventory.availableIn(main);
          final goods = [
            for (final g in await e.catalog.forInvoices())
              if ((held[g.product.id] ?? 0) > 3 && g.units.first.salePrice != null) g
          ];
          if (goods.isEmpty) return;
          await e.sell(p.actor,
              warehouseId: main,
              customerId: shop.id,
              lines: [OfficeLineInput(productUnitId: goods[chance.nextInt(goods.length)].units.first.unit.id, quantity: 1)],
              paid: 0);
      }
    }

    for (var round = 0; round < 60; round++) {
      final p = round.isEven ? phone : other;
      for (var i = chance.nextInt(3); i > 0; i--) {
        await work(p, 'جديد $round-$i');
      }
      if (chance.nextInt(4) == 0) {
        final waiting = await office.entering.review.queue();
        if (waiting.isNotEmpty) {
          final x = waiting.first;
          decided++;
          if (chance.nextInt(3) == 0) {
            entered.remove(x.args['name']);
            await office.entering.rejectEntry(office.owner, x.entry.opId, 'لأ');
          } else {
            await approve(x);
          }
        }
      }
      // From not even a greeting to most of the copy.
      office.network
        ..down = false
        ..cut()
        ..left = pow(2, 8 + chance.nextInt(12)).toInt() + chance.nextInt(200);
      if (!await p.update()) broken++;
    }
    expect(broken, greaterThan(15));
    expect(decided, greaterThan(3));

    office.network
      ..left = null
      ..down = false;
    expect(await phone.update(), isTrue);
    expect(await other.update(), isTrue);
    for (final x in await office.entering.review.queue()) {
      await approve(x);
    }
    expect(await phone.update(), isTrue);
    expect(await other.update(), isTrue);
    expect(other.link.counts.held, 0);
    await phone.same();
    await other.same();
    for (final name in entered) {
      expect(await named(office, name), 1, reason: name);
    }
    expect(await office.entering.inventory.mismatchedBalances(), 0);
    expect(await AuditTrail(office.db).firstBrokenEntry(), isNull);
  });
}
