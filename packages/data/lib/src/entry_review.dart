import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'desktop_database.dart';
import 'entering.dart';
import 'entry_desk.dart' show refusalCode;
import 'phone_queue.dart';
import 'records.dart';
import 'running_entry.dart';

/// One line of a paper, as it would be made out.
typedef ReviewLine = ({String product, String unit, int quantity, int? price, int discount, int amount});

/// An entry from a phone, laid out for whoever decides it.
class EntryToDecide {
  const EntryToDecide._(this.entry, this.person, this.args, this.was, this.now, this.conflicts, this.names, this.lines);

  final OfficeEntry entry;

  /// Who entered it.
  final String person;

  /// What it says, by the names of [Entering].
  final Map<String, Object?> args;

  /// The record it changes, as the phone had it and as it is here now. Null
  /// when it changes none.
  final Map<String, Object?>? was, now;

  /// What somebody else has changed since, to something else.
  final List<String> conflicts;

  /// What the ids in it stand for.
  final Map<String, String> names;
  final List<ReviewLine> lines;

  int? get total => lines.isEmpty ? args['amount'] as int? : lines.fold<int>(0, (sum, l) => sum + l.amount);

  /// The parts of the record that it changes.
  Iterable<String> get changed => was == null
      ? const []
      : was!.keys.where((f) => args.containsKey(f) && Entering.plain(args[f]) != Entering.plain(was![f]));
}

/// What office users entered on their phones and somebody has to decide:
/// because the administrator wants to see what this user enters first, or
/// because it could not be carried out as it came.
class EntryReview extends Repository {
  EntryReview(this._entering)
      : super(_entering.catalog.db, _entering.catalog.audit, clock: _entering.catalog.clock);
  final Entering _entering;

  /// These wait by the rules of the program itself, for whoever may not approve
  /// them, so they are not held back as well. The last is about what waits.
  static const _never = {'stock.transfer', 'stock.set_aside', 'stock.write_off', 'stock.correct', 'count.open', 'count.post', //
    'count.cancel', 'entry.withdraw'};

  /// Whether what [user] enters on a phone is to be approved. Someone who may
  /// approve would only approve themselves.
  static bool waits(User user, String kind) =>
      user.entriesWait == 1 && !_never.contains(kind) && !permissionsOf(user).contains(Permission.approvalsDecide);

  /// What an entry names is not here.
  static const missing = 'missing';

  /// Whether it can still be entered, or only be rejected.
  static bool canCarryOut(OfficeEntry e) => e.code != 'malformed' && e.code != 'version';

  /// Does what [e] says, as the person who entered it and as they stand now.
  Future<void> carryOut(OfficeEntry e, User user, {bool force = false}) => PhoneQueue.replay(
      _entering, actorOf(user), e,
      deviceId: e.deviceId,
      // A phone whose clock is ahead does not enter things in the future.
      at: e.deviceCreatedAt < now ? e.deviceCreatedAt : now,
      force: force);

  Future<OfficeEntry> _open(String opId) async => await (db.select(db.officeEntries)
            ..where((e) => e.opId.equals(opId) & const CustomExpression<bool>(entriesToDecide)))
          .getSingleOrNull() ??
      (throw const RecordException(RecordError.inUse, 'decided'));

  Future<void> _answer(String opId, String state, {String? code, String? reason}) =>
      (db.update(db.officeEntries)..where((e) => e.opId.equals(opId)))
          .write(OfficeEntriesCompanion(state: Value(state), code: Value(code), reason: Value(reason)));

  /// Carries it out after all. On a phone it only leaves the list there: what it
  /// did comes with the next copy.
  Future<void> approve(Actor actor, String opId, {bool force = false}) =>
      change(actor, Permission.approvalsDecide, () async {
        final e = await _open(opId);
        // Nobody can put right what did not come in order.
        if (!canCarryOut(e)) throw const RecordException(RecordError.invalid);
        if (_entering.queue == null) {
          final user = await (db.select(db.users)..where((u) => u.id.equals(e.userId))).getSingle();
          try {
            await carryOut(e, user, force: force);
          } catch (error) {
            if (refusalCode(error) == missing) throw const RecordException(RecordError.notFound, missing);
            rethrow;
          }
        }
        await _answer(opId, EntryState.accepted);
        await log(actor, 'entry.approved', 'entry', opId, force ? {'over_changes': true} : null);
      });

  Future<void> reject(Actor actor, String opId, String reason) =>
      change(actor, Permission.approvalsDecide, () async {
        final why = Repository.need(reason, 'reason');
        await _open(opId);
        await _answer(opId, EntryState.refused, code: EntryState.rejected, reason: why);
        await log(actor, 'entry.rejected', 'entry', opId, {'reason': why});
      });

  /// Its own user takes it back. On the phone it is gone at once.
  Future<void> withdraw(Actor actor, String opId) => db.transaction(() async {
        final e = await (db.select(db.officeEntries)..where((e) => e.opId.equals(opId))).getSingleOrNull();
        if (_entering.queue != null) {
          await (db.delete(db.officeEntries)
                ..where((x) => x.opId.equals(opId) & x.state.isIn(const [EntryState.held, EntryState.refused])))
              .go();
          return;
        }
        // It may never have been kept here, or be decided already.
        if (e == null || e.userId != actor.userId || e.state == EntryState.refused && EntryState.ended.contains(e.code)) {
          return;
        }
        if (e.state == EntryState.accepted) throw const RecordException(RecordError.inUse, 'decided');
        await _answer(opId, EntryState.refused, code: EntryState.withdrawn);
        await log(actor, 'entry.withdrawn', 'entry', opId);
      });

  // ---------------------------------------------------------------- Laying it out

  /// All that waits to be decided, in the order it was entered: what comes later
  /// may stand on what came before it.
  Future<List<EntryToDecide>> queue() async {
    final entries = await (db.select(db.officeEntries)
          ..where((_) => const CustomExpression<bool>(entriesToDecide))
          ..orderBy([(e) => OrderingTerm.asc(e.receivedAt), (e) => OrderingTerm.asc(e.deviceSeq)]))
        .get();
    if (entries.isEmpty) return const [];
    final people = {for (final u in await db.select(db.users).get()) u.id: u.displayName};
    final said = {for (final e in entries) e.opId: _said(e)};
    final names = await _names({for (final x in said.values) ..._ids(x)});
    final units = <String, _Unit>{};
    for (final e in entries) {
      _made(e, said[e.opId]!, names, units);
    }
    await _units(said.values, units);
    final laidOut = [
      for (final e in entries) await _laidOut(e, people[e.userId] ?? '', said[e.opId]!, names, units),
    ];
    // Somebody else may have put another in its place.
    names.addAll(await _names({for (final x in laidOut) ..._ids(x.now)}.difference(names.keys.toSet())));
    names.addAll({for (final MapEntry(key: id, value: u) in units.entries) id: '${u.product} · ${u.unit}'});
    return laidOut;
  }

  static Map<String, Object?> _said(OfficeEntry e) {
    try {
      if (jsonDecode(e.payload) case final Map<String, Object?> payload) return payload;
    } on FormatException {
      // Refused for that very reason.
    }
    return const {};
  }

  static Map<String, Object?> _argsOf(Map<String, Object?> said) => switch (said['args']) {
        final Map<String, Object?> args => args,
        _ => const {},
      };

  static final _id = RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-');
  static Iterable<String> _ids(Object? value) sync* {
    if (value is String && _id.hasMatch(value)) yield value;
    if (value is Map<String, Object?>) {
      yield* value.keys.expand(_ids);
      yield* value.values.expand(_ids);
    }
    if (value is List<Object?>) yield* value.expand(_ids);
  }

  Future<Map<String, String>> _names(Set<String> ids) async {
    if (ids.isEmpty) return {};
    final names = <String, String>{};
    for (final sql in const [
      'SELECT id, name AS n FROM customers', 'SELECT id, name AS n FROM suppliers', //
      'SELECT id, name_ar AS n FROM products', 'SELECT id, name AS n FROM warehouses',
      'SELECT id, name_ar AS n FROM categories', 'SELECT id, name_ar AS n FROM brands',
      'SELECT id, name_ar AS n FROM units', 'SELECT id, name_ar AS n FROM expense_categories',
      'SELECT id, name AS n FROM routes', 'SELECT id, number AS n FROM trips',
      'SELECT r.id, u.display_name AS n FROM representatives r JOIN users u ON u.id = r.user_id',
      'SELECT id, number AS n FROM sales_invoices', 'SELECT id, number AS n FROM returns',
      'SELECT id, number AS n FROM collections', 'SELECT id, number AS n FROM expenses',
      'SELECT id, number AS n FROM vouchers', 'SELECT id, number AS n FROM prepared_invoices',
      'SELECT id, number AS n FROM stock_adjustments', 'SELECT id, number AS n FROM stock_counts',
      'SELECT b.id, p.name_ar AS n FROM batches b JOIN products p ON p.id = b.product_id',
    ]) {
      final list = ids.toList();
      // SQLite takes so many variables and no more.
      for (var from = 0; from < list.length; from += 500) {
        final some = list.skip(from).take(500).toList();
        for (final r in await db.customSelect(
            'SELECT id, n FROM ($sql) WHERE id IN (${List.filled(some.length, '?').join(', ')})',
            variables: [for (final id in some) Variable.withString(id)]).get()) {
          names[r.read<String>('id')] = r.read<String>('n');
        }
      }
    }
    return names;
  }

  /// What [e] would make has no record yet. What is entered after it names it
  /// all the same.
  static void _made(OfficeEntry e, Map<String, Object?> said, Map<String, String> names, Map<String, _Unit> units) {
    final args = _argsOf(said), name = args['name'];
    String id(String name) => RunningEntry(opId: e.opId, at: e.deviceCreatedAt).id(name);
    if (args['id'] != null) return;
    if (e.type.endsWith('.save') && name is String) {
      final kind = e.type.split('.').first;
      names.putIfAbsent(id(switch (kind) { 'customer' || 'supplier' || 'product' || 'warehouse' || 'route' => kind, _ => 'item' }),
          () => name);
      if (kind == 'product' && args['units'] is List<Object?>) {
        for (final u in args['units']! as List<Object?>) {
          if (u case {'unit': final String unit}) {
            units[id('unit $unit')] =
                (product: name, unit: names[unit] ?? '', tax: switch (args['tax']) { final int t => t, _ => 0 });
          }
        }
      }
    }
    final numbers = said['numbers'];
    if (numbers is Map<String, Object?>) {
      for (final (sequence, made) in [('invoice', 'invoice'), ('invoice', 'prepared'), ('return', 'return'), ('trip', 'trip')]) {
        if (numbers[sequence] case [final String number, ...]) names.putIfAbsent(id(made), () => number);
      }
    }
  }

  Future<void> _units(Iterable<Map<String, Object?>> said, Map<String, _Unit> units) async {
    if (!said.any((x) => _argsOf(x)['lines'] is List)) return;
    for (final r in await db.customSelect(
        'SELECT u.id, p.name_ar AS product, k.name_ar AS unit, p.tax_rate_bp AS tax FROM product_units u '
        'JOIN products p ON p.id = u.product_id JOIN units k ON k.id = u.unit_id').get()) {
      units[r.read<String>('id')] =
          (product: r.read<String>('product'), unit: r.read<String>('unit'), tax: r.read<int>('tax'));
    }
  }

  Future<EntryToDecide> _laidOut(OfficeEntry e, String person, Map<String, Object?> said, Map<String, String> names,
      Map<String, _Unit> units) async {
    final args = _argsOf(said);
    Map<String, Object?>? was, here;
    var conflicts = const <String>[];
    if (said['was'] case final Map<String, Object?> seen) {
      was = seen;
      try {
        here = await _entering.asItIs(e.type, args);
        if (here != null) Entering.together(args, seen, here);
      } on EntryConflict catch (c) {
        conflicts = c.fields;
      } catch (_) {
        // The record is gone, or what was sent is not in order: approving says so.
      }
    }
    // A supplier's paper is for what they charged; the tax is ours to add.
    final taxed = e.type.startsWith('sale.') || e.type.startsWith('return.') || e.type.startsWith('prepared.');
    final lines = <ReviewLine>[];
    if (args['lines'] case final List<Object?> list) {
      for (final l in list) {
        if (l case {'unit': final String id, 'quantity': final int quantity} when quantity > 0) {
          final unit = units[id] ?? (product: '', unit: '', tax: 0);
          final price = l['price'], discount = switch (l['discount']) { final int d => d, _ => 0 };
          final sound = price is int && price >= 0 && discount >= 0 && discount <= price * quantity;
          lines.add((
            product: unit.product,
            unit: unit.unit,
            quantity: quantity,
            price: price is int ? price : null,
            discount: discount,
            amount: !sound
                ? 0
                : LineAmounts.of(
                        unitPrice: price, quantity: quantity, discount: discount, taxRateBp: taxed ? unit.tax : 0)
                    .total,
          ));
        }
      }
    }
    return EntryToDecide._(e, person, args, was, here, conflicts, names, lines);
  }
}

typedef _Unit = ({String product, String unit, int tax});
