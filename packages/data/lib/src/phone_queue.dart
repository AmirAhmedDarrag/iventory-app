import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'accounts.dart';
import 'desktop_database.dart';
import 'entering.dart';
import 'entry_desk.dart' show EntryAnswer;
import 'office_copy.dart';
import 'running_entry.dart';

/// What an entry was about, to be recognised in a list.
typedef EntryAbout = ({String? number, String? name, int? amount});

/// [held] are on the desktop, for somebody to approve.
typedef QueueCounts = ({int waiting, int held, int refused});

/// What was entered on this phone and what the desktop said to it. An entry is
/// carried out here at once, on the phone's copy, together with keeping it to be
/// sent: both or neither. Nothing else is ever written to the copy.
///
/// Beside its own, which have no device, the table may hold what others entered,
/// for someone who decides; those come with the copy and go with it.
class PhoneQueue {
  PhoneQueue(this._db, this._entering, {required String? Function() series, DateTime Function()? clock})
      : _series = series,
        _clock = clock ?? DateTime.now;

  final DesktopDatabase _db;
  final Entering _entering;

  /// What sets the numbers given here apart, known once the phone is paired.
  final String? Function() _series;
  final DateTime Function() _clock;

  /// How many of those the desktop took are still listed.
  static const _kept = 100;

  /// Called after something was entered, to have it sent.
  void Function()? onEntered;

  Future<void> _last = Future.value();

  /// One writer at a time: the copy is replaced with its safeguards off, and
  /// nothing may be entered in the middle of that.
  Future<T> _writing<T>(Future<T> Function() body) async {
    final before = _last, done = Completer<void>();
    _last = done.future;
    await before;
    try {
      await _writable();
      return await body();
    } finally {
      try {
        await OfficeCopy.readOnly(_db);
      } finally {
        done.complete();
      }
    }
  }

  Future<void> _writable() => _db.customStatement('PRAGMA query_only = OFF');

  /// Carries [kind] out here and keeps it to be sent. What it throws leaves
  /// nothing behind.
  Future<Object?> enter(Actor actor, String kind, Map<String, Object?> args) async {
    final series = _series();
    if (series == null) throw StateError('The phone has no number yet.');
    // As the desktop will read them.
    final sent = jsonDecode(jsonEncode(args)) as Map<String, Object?>;
    final result = await _writing(() => _db.transaction(() async {
          final entry = RunningEntry(
              opId: const Uuid().v7(), at: _clock().toUtc().millisecondsSinceEpoch, series: series);
          // Something removed has no name afterwards.
          final was = await _named(sent['id']), seen = await _entering.asItIs(kind, sent);
          final result = await entry.run(() => _entering.perform(actor, kind, sent, at: entry.at));
          final payload = jsonEncode({'args': sent, 'numbers': entry.numbers, if (seen != null) 'was': seen});
          final last = await _db
              .customSelect('SELECT ifnull(max(device_seq), 0) AS n FROM office_entries '
              "WHERE device_id = ''").getSingle();
          await _db.into(_db.officeEntries).insert(OfficeEntriesCompanion.insert(
              opId: entry.opId,
              deviceId: '',
              userId: actor.userId,
              deviceSeq: last.read<int>('n') + 1,
              type: kind,
              schemaVersion: Entering.version,
              deviceCreatedAt: entry.at,
              payload: payload,
              payloadSha256: sha256.convert(utf8.encode(payload)).toString(),
              state: EntryState.waiting,
              about: Value(jsonEncode(await _about(sent, was, result)))));
          return result;
        }));
    onEntered?.call();
    return result;
  }

  /// Puts a fresh copy in place, and on top of it what it cannot have yet.
  Future<void> put(Map<String, Object?> copy) => _writing(() async {
        await OfficeCopy.put(_db, copy);
        await _writable();
        final actor = OfficeCopy.actorIn(copy);
        for (final e in await _own(const [EntryState.waiting, EntryState.held])) {
          try {
            await _db.transaction(() => replay(_entering, actor, e, series: _series()));
          } catch (_) {
            // Something changed under it. The desktop is the one to say so.
          }
        }
      });

  /// Carries out an entry already made: again on the phone, or on the desktop.
  static Future<Object?> replay(Entering entering, Actor actor, OfficeEntry e,
      {String? series, String? deviceId, int? at, bool force = false}) {
    final payload = jsonDecode(e.payload);
    if (payload case {'args': final Map<String, Object?> args, 'numbers': final Map<String, Object?> numbers}) {
      final entry = RunningEntry(
          opId: e.opId,
          at: e.deviceCreatedAt,
          deviceId: deviceId,
          series: series,
          numbers: {
            for (final n in numbers.entries)
              n.key: switch (n.value) {
                final List<Object?> list when list.every((x) => x is String) => list.cast<String>().toList(),
                _ => throw const MalformedEntry('numbers'),
              }
          });
      return entry.run(() async {
        final was = payload['was'];
        final now = was is Map<String, Object?> ? await entering.asItIs(e.type, args) : null;
        return entering.perform(actor, e.type,
            now == null ? args : Entering.together(args, was! as Map<String, Object?>, now, force: force),
            at: at ?? e.deviceCreatedAt);
      });
    }
    throw const MalformedEntry();
  }

  /// In the order they were entered, which is the order they need.
  Future<List<OfficeEntry>> waiting({int? limit}) => _own(const [EntryState.waiting], limit: limit);

  Future<List<OfficeEntry>> _own(List<String> states, {int? limit}) {
    final query = _db.select(_db.officeEntries)
      ..where((e) => e.deviceId.equals('') & e.state.isIn(states))
      ..orderBy([(e) => OrderingTerm.asc(e.deviceSeq)]);
    if (limit != null) query.limit(limit);
    return query.get();
  }

  /// All that is known of, newest first.
  Future<List<OfficeEntry>> all() =>
      (_db.select(_db.officeEntries)
            ..where((e) => e.deviceId.equals(''))
            ..orderBy([(e) => OrderingTerm.desc(e.deviceSeq)]))
          .get();

  /// Those the desktop may since have decided, by it or by somebody there.
  Future<List<OfficeEntry>> undecided() async => [
        for (final e in await _own(const [EntryState.held, EntryState.refused]))
          if (!EntryState.ended.contains(e.code) && !isDecision(e.type)) e
      ];

  /// Takes in how those of [asked] stand on the desktop now. One that it was to
  /// hold and does not know went with a backup that was put back: it is sent
  /// again. Answers whether anything is other than it was.
  Future<bool> learn(List<OfficeEntry> asked, Map<String, EntryAnswer> standing) async {
    var changed = false;
    for (final e in asked) {
      final now = standing[e.opId];
      if (now == null ? e.state != EntryState.held : now == (result: e.state, code: e.code, reason: e.reason)) continue;
      changed = true;
      if (now == null) {
        await _offer(e.opId);
      } else {
        await answered(e.opId, now);
      }
    }
    return changed;
  }

  Future<QueueCounts> counts() async {
    final row = await _db.customSelect("SELECT count(*) FILTER (WHERE state = 'waiting') AS w, "
        "count(*) FILTER (WHERE state = 'held') AS h, "
        "count(*) FILTER (WHERE state = 'refused') AS r FROM office_entries WHERE device_id = ''").getSingle();
    return (waiting: row.read<int>('w'), held: row.read<int>('h'), refused: row.read<int>('r'));
  }

  /// What the desktop answered.
  Future<void> answered(String opId, EntryAnswer answer) => _writing(() => _db.transaction(() async {
        await (_db.update(_db.officeEntries)..where((e) => e.opId.equals(opId))).write(OfficeEntriesCompanion(
            state: Value(answer.result),
            code: Value(answer.code),
            reason: Value(answer.reason),
            receivedAt: Value(_clock().toUtc().millisecondsSinceEpoch)));
        await _db.customStatement(
            "DELETE FROM office_entries WHERE state = 'accepted' AND device_id = '' AND op_id NOT IN "
            "(SELECT op_id FROM office_entries WHERE state = 'accepted' AND device_id = '' ORDER BY device_seq DESC LIMIT $_kept)");
      }));

  /// Offers what was refused to the desktop once more, as it was entered, or
  /// what it was to hold and has lost.
  Future<void> again(String opId) async {
    await _offer(opId);
    onEntered?.call();
  }

  Future<void> _offer(String opId) => _writing(() => (_db.update(_db.officeEntries)
          ..where((e) =>
              e.deviceId.equals('') & e.opId.equals(opId) & e.state.isIn(const [EntryState.refused, EntryState.held])))
        .write(const OfficeEntriesCompanion(
            state: Value(EntryState.waiting), code: Value(null), reason: Value(null))));

  /// Offers again what the desktop took before: it was put back to an older
  /// backup, and may have lost it. What it still has is not entered twice.
  Future<void> offerAll() => _writing(() => (_db.update(_db.officeEntries)
        ..where((e) => e.deviceId.equals('') & e.state.equals(EntryState.accepted)))
      .write(const OfficeEntriesCompanion(state: Value(EntryState.waiting))));

  /// Takes off the list what was refused. The desktop has no more to do with it
  /// once it has [EntryState.ended] or when it [isDecision]; what may still be decided there is taken
  /// back by [Entering.withdrawEntry]. What waits may be there already.
  Future<void> discard(String opId) => _writing(() => (_db.delete(_db.officeEntries)
        ..where((e) => e.deviceId.equals('') & e.opId.equals(opId) & e.state.equals(EntryState.refused)))
      .go());

  /// Leaves nothing of anyone's on the phone.
  Future<void> clear() => _writing(() async {
        await OfficeCopy.clear(_db);
        await _writable();
        await _db.delete(_db.officeEntries).go();
      });

  Future<String?> _named(Object? id) async => id is! String
      ? null
      : (await _db.customSelect('''
SELECT name AS n FROM customers WHERE id = ?1 UNION ALL SELECT name FROM suppliers WHERE id = ?1
UNION ALL SELECT name_ar FROM products WHERE id = ?1 UNION ALL SELECT name_ar FROM expense_categories WHERE id = ?1
UNION ALL SELECT name_ar FROM categories WHERE id = ?1 UNION ALL SELECT name_ar FROM brands WHERE id = ?1
UNION ALL SELECT name_ar FROM units WHERE id = ?1 UNION ALL SELECT name FROM warehouses WHERE id = ?1
UNION ALL SELECT name FROM routes WHERE id = ?1
UNION ALL SELECT u.display_name FROM trips t JOIN representatives r ON r.id = t.representative_id
  JOIN users u ON u.id = r.user_id WHERE t.id = ?1
UNION ALL SELECT c.name FROM prepared_invoices v JOIN customers c ON c.id = v.customer_id WHERE v.id = ?1
UNION ALL SELECT w.name FROM stock_counts x JOIN warehouses w ON w.id = x.warehouse_id WHERE x.id = ?1
UNION ALL SELECT p.name_ar FROM stock_adjustment_items x JOIN products p ON p.id = x.product_id WHERE x.adjustment_id = ?1
UNION ALL SELECT c.name FROM sync_operations o JOIN customers c
  ON c.id IN (o.payload ->> 'customerId', o.payload ->> 'customer_id') WHERE o.op_id = ?1
UNION ALL SELECT c.name FROM sales_invoices v JOIN customers c ON c.id = v.customer_id WHERE v.id = ?1
UNION ALL SELECT c.name FROM returns r JOIN customers c ON c.id = r.customer_id WHERE r.id = ?1
UNION ALL SELECT s.name FROM purchase_papers p JOIN suppliers s ON s.id = p.supplier_id WHERE p.number = ?1
UNION ALL SELECT c.name FROM collections x JOIN customers c ON c.id = x.customer_id WHERE x.id = ?1 LIMIT 1''',
              variables: [Variable.withString(id)]).getSingleOrNull())
          ?.read<String>('n');

  Future<Map<String, Object?>> _about(Map<String, Object?> args, String? was, Object? result) async {
    final id = args['id'];
    // The paper it made, or the one it was done to.
    final paper = result is String ? result : id ?? args['trip'];
    final made = paper is! String
        ? null
        : await _db.customSelect('''
SELECT number, total AS amount FROM sales_invoices WHERE id = ?1 OR number = ?1
UNION ALL SELECT number, credit_total FROM returns WHERE id = ?1 OR number = ?1
UNION ALL SELECT number, total FROM purchase_papers WHERE number = ?1
UNION ALL SELECT number, amount FROM collections WHERE id = ?1 OR number = ?1
UNION ALL SELECT number, amount FROM expenses WHERE id = ?1 OR number = ?1
UNION ALL SELECT number, amount FROM vouchers WHERE id = ?1 OR number = ?1
UNION ALL SELECT number, total FROM prepared_invoices WHERE id = ?1
UNION ALL SELECT number, NULL FROM trips WHERE id = ?1 UNION ALL SELECT number, NULL FROM stock_counts WHERE id = ?1
UNION ALL SELECT number, NULL FROM stock_adjustments WHERE id = ?1
UNION ALL SELECT payload ->> 'number', coalesce(payload ->> 'total', payload ->> 'amount', payload ->> 'credit_total')
  FROM sync_operations WHERE op_id = ?1 LIMIT 1''',
            variables: [Variable.withString(paper)]).getSingleOrNull();
    return {
      'number': made?.read<String?>('number'),
      'name': args['name'] ??
          await _named(args['party']) ??
          await _named(args['product']) ??
          was ??
          await _named(args['trip']) ??
          await _named(args['representative']) ??
          await _named(args['warehouse']),
      'amount': made?.read<int?>('amount') ?? args['amount'],
    };
  }

  static EntryAbout aboutOf(OfficeEntry e) {
    final about = e.about == null ? const <String, Object?>{} : jsonDecode(e.about!) as Map<String, Object?>;
    return (number: about['number'] as String?, name: about['name'] as String?, amount: about['amount'] as int?);
  }
}
