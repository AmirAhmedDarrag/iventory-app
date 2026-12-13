/// End of a trip: what should be there, what was counted, and an explanation
/// for every difference.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'approvals.dart';
import 'desktop_database.dart';
import 'finance.dart';
import 'inventory.dart';
import 'records.dart';

enum Resolution {
  chargeRepresentative('charge_representative'),
  writeOff('write_off'),
  carryForward('carry_forward'),
  corrected('corrected');

  const Resolution(this.code);
  final String code;
}

typedef Explanation = ({String text, Resolution resolution});

typedef SettlementLine = ({
  String productId,
  String batchId,
  String name,
  String batchNo,
  int opening,
  int received,
  int sold,
  int customerReturned,
  int returnedToWarehouse,
  int recovered,
  int damaged,
  int expected,
});

typedef SettlementPreview = ({
  Trip trip,
  String representative,
  int expectedCash,
  int collected,
  int creditSales,
  int expenses,
  int undecided,
  int exceptions,
  List<SettlementLine> lines,
  SubmittedCount? submitted,
});

/// What the representative counted and sent from the phone.
typedef SubmittedCount = ({String opId, int cash, Map<String, int> counted, String? note});

class Settlements extends Repository {
  Settlements(super.db, super.audit, {required this.inventory, required this.finance, super.clock});

  final Inventory inventory;
  final Finance finance;

  /// The key under which a cash difference is explained; stock uses batch ids.
  static const cashKey = 'cash';

  Future<List<Map<String, Object?>>> _rows(String sql, List<Object> args) async => [
        for (final r in await db.customSelect(sql, variables: [for (final a in args) Variable(a)]).get())
          r.data
      ];

  Future<SettlementPreview> preview(String tripId) async {
    final trip = await (db.select(db.trips)..where((t) => t.id.equals(tripId))).getSingle();
    final rep = trip.representativeId;
    final name = (await _rows(
            'SELECT u.display_name AS n FROM representatives r JOIN users u ON u.id = r.user_id WHERE r.id = ?',
            [rep]))
        .single['n']! as String;

    // Everything since this representative's last trip was closed.
    final since = (await _rows(
                "SELECT ifnull(max(closed_at), 0) AS at FROM trips WHERE representative_id = ? AND status = 'closed'",
                [rep]))
            .single['at']! as int;

    final lines = <SettlementLine>[];
    for (final r in await _rows('''
SELECT s.product_id, s.batch_id, p.name_ar, x.batch_no,
  sum(s.qty) AS held,
  sum(CASE WHEN s.bucket <> 'sellable' THEN s.qty ELSE 0 END) AS damaged
FROM representative_stock s JOIN products p ON p.id = s.product_id JOIN batches x ON x.id = s.batch_id
WHERE s.representative_id = ?1
GROUP BY s.product_id, s.batch_id ORDER BY p.name_ar, x.batch_no''', [rep])) {
      final batch = r['batch_id']! as String;
      final moved = {
        for (final m in await _rows('''
SELECT m.type, sum(CASE WHEN t.representative_id = ?1 THEN m.qty ELSE -m.qty END) AS qty
FROM inventory_movements m
JOIN stock_accounts f ON f.id = m.from_account_id JOIN stock_accounts t ON t.id = m.to_account_id
WHERE m.batch_id = ?2 AND (f.representative_id = ?1 OR t.representative_id = ?1) AND m.posted_at > ?3
  AND m.type <> 'reclassify'
GROUP BY m.type''', [rep, batch, since]))
          m['type']! as String: m['qty']! as int
      };
      final held = r['held']! as int;
      final received = moved['handover'] ?? 0;
      final sold = -(moved['sale_delivery'] ?? 0);
      final back = -(moved['return_to_warehouse'] ?? 0);
      final returned = moved['customer_return'] ?? 0;
      final recovered = moved['sale_recovery'] ?? 0;
      if (held == 0 && received == 0 && sold == 0 && returned == 0) continue;
      lines.add((
        productId: r['product_id']! as String,
        batchId: batch,
        name: r['name_ar']! as String,
        batchNo: r['batch_no']! as String,
        opening: held - (received - sold - back + returned + recovered),
        received: received,
        sold: sold,
        customerReturned: returned,
        returnedToWarehouse: back,
        recovered: recovered,
        damaged: r['damaged']! as int,
        expected: held,
      ));
    }

    Future<int> number(String sql, List<Object> args) async => (await _rows(sql, args)).single['n'] as int? ?? 0;
    final types = Approvals.needsDecision.where((t) => t != 'settlement').map((t) => "'$t'").join(',');
    return (
      trip: trip,
      representative: name,
      expectedCash: await finance.balance(await finance.custodyBox(rep)),
      collected: await number(
          'SELECT sum(amount) AS n FROM cash_transactions t JOIN cashboxes c ON c.id = t.cashbox_id '
          "WHERE c.representative_id = ? AND t.voucher_type = 'receipt' AND t.posted_at > ?",
          [rep, since]),
      creditSales: await number(
          'SELECT sum(total - ifnull((SELECT sum(amount) FROM cash_transactions c WHERE c.source_type = '
          "'invoice' AND c.source_id = v.id), 0)) AS n FROM sales_invoices v "
          "WHERE representative_id = ? AND status = 'posted' AND posted_at > ?",
          [rep, since]),
      expenses: await number(
          "SELECT sum(amount) AS n FROM expenses WHERE representative_id = ? AND status = 'posted' AND posted_at > ?",
          [rep, since]),
      undecided: await number(
          'SELECT count(*) AS n FROM sync_operations WHERE representative_id = ? AND type IN ($types) '
          "AND state IN ('received','under_review','clarification','flagged','conflict')",
          [rep]),
      exceptions: await number(
          "SELECT count(*) AS n FROM sales_invoices WHERE representative_id = ? AND delivery_status = 'exception'",
          [rep]),
      lines: lines,
      submitted: await _submitted(tripId),
    );
  }

  Future<List<SyncOperation>> _submissions(String tripId) => (db.select(db.syncOperations)
        ..where((o) =>
            o.tripId.equals(tripId) &
            o.type.equals('settlement') &
            o.state.isIn(const ['received', 'under_review', 'clarification', 'flagged']))
        ..orderBy([(o) => OrderingTerm.desc(o.deviceSeq)]))
      .get();

  Future<SubmittedCount?> _submitted(String tripId) async {
    final op = (await _submissions(tripId)).firstOrNull;
    if (op == null) return null;
    final payload = jsonDecode(op.payload) as Map<String, Object?>;
    if (payload case {'actualCash': final int cash, 'items': final List<Object?> items}) {
      return (
        opId: op.opId,
        cash: cash,
        counted: {
          for (final item in items)
            if (item case {'batch_id': final String batch, 'qty': final int quantity}) batch: quantity
        },
        note: payload['note'] as String?,
      );
    }
    return null;
  }

  /// Takes the counted cash and goods into the office and closes the trip.
  /// [counted] maps batch id to pieces handed back; every difference needs an
  /// entry in [explained].
  Future<String> settle(Actor actor, String tripId,
          {required int actualCash,
          required Map<String, int> counted,
          Map<String, Explanation> explained = const {},
          String? note}) =>
      change(actor, Permission.financeManage, () async {
        Repository.atLeast(actualCash, 0, 'cash');
        final data = await preview(tripId);
        final trip = data.trip;
        if (trip.status != 'returned') throw const RecordException(RecordError.inUse, 'trip');
        if (data.undecided > 0) throw const RecordException(RecordError.inUse, 'undecided');
        if (data.exceptions > 0) throw const RecordException(RecordError.inUse, 'exceptions');
        final rep = trip.representativeId;

        Explanation explanation(String key) {
          final e = explained[key];
          if (e == null || e.text.trim().isEmpty) {
            throw RecordException(RecordError.required, 'explanation:$key');
          }
          return e;
        }

        final id = newId(), number = await nextNumber('settlement', 'STL');
        await db.into(db.dailySettlements).insert(DailySettlementsCompanion.insert(
            id: id,
            number: number,
            representativeId: rep,
            tripId: tripId,
            status: 'submitted',
            expectedCash: data.expectedCash,
            actualCash: Value(actualCash),
            creditSales: Value(data.creditSales),
            expensesTotal: Value(data.expenses),
            note: Value(Repository.optional(note))));

        Future<void> discrepancy(String kind, String? productId, int difference, Explanation e) =>
            db.into(db.settlementDiscrepancies).insert(SettlementDiscrepanciesCompanion.insert(
                id: newId(),
                settlementId: id,
                kind: kind,
                productId: Value(productId),
                difference: difference,
                explanation: Value(e.text.trim()),
                resolution: Value(e.resolution.code),
                resolvedBy: Value(actor.userId),
                resolvedAt: Value(now)));

        final custody = await finance.custodyBox(rep);
        for (final line in data.lines) {
          final count = counted[line.batchId] ?? (throw RecordException(RecordError.required, line.batchId));
          Repository.atLeast(count, 0, 'count');
          await db.into(db.settlementItems).insert(SettlementItemsCompanion.insert(
              id: newId(),
              settlementId: id,
              productId: line.productId,
              batchId: line.batchId,
              openingQty: line.opening,
              receivedQty: line.received,
              soldQty: line.sold,
              customerReturnedQty: line.customerReturned,
              damagedQty: line.damaged,
              returnedToWarehouseQty: line.returnedToWarehouse,
              recoveredQty: line.recovered,
              expectedQty: line.expected,
              countedQty: Value(count)));

          Future<void> move(String type, Bucket bucket, int quantity, StockPlace to) async {
            if (quantity <= 0) return;
            await inventory.post(actor,
                type: type,
                productId: line.productId,
                batchId: line.batchId,
                quantity: quantity,
                from: representativePlace(rep, bucket),
                to: to,
                sourceType: 'settlement',
                sourceId: id);
          }

          Future<Map<Bucket, int>> held() async => {
                for (final r in await _rows(
                    'SELECT bucket, qty FROM representative_stock WHERE representative_id = ? AND batch_id = ? AND qty > 0',
                    [rep, line.batchId]))
                  Bucket.values.byName(r['bucket']! as String): r['qty']! as int
              };

          // What is not for sale goes back first and stays not for sale. A rejected
          // return is still in quarantine, and goes back as such.
          var left = count < line.expected ? count : line.expected;
          final stock = await held();
          final ordered = [Bucket.quarantine, Bucket.damaged, Bucket.expired, Bucket.sellable];
          for (final bucket in ordered) {
            final take = (stock[bucket] ?? 0).clamp(0, left);
            left -= take;
            await move('return_to_warehouse', bucket, take, warehousePlace(trip.warehouseId, bucket));
          }

          final difference = count - line.expected;
          if (difference == 0) continue;
          final e = explanation(line.batchId);
          await discrepancy('stock', line.productId, difference, e);
          if (difference > 0) {
            await inventory.post(actor,
                type: 'count_adjustment',
                productId: line.productId,
                batchId: line.batchId,
                quantity: difference,
                from: adjustmentPlace,
                to: warehousePlace(trip.warehouseId),
                sourceType: 'settlement',
                sourceId: id);
          } else if (e.resolution != Resolution.carryForward) {
            // Missing goods leave the representative; charged ones become money owed.
            final cost = await _cost(rep, line.productId);
            for (final entry in (await held()).entries) {
              await move('write_off', entry.key, entry.value, lossPlace);
            }
            if (e.resolution == Resolution.chargeRepresentative) {
              await finance.cash(actor, custody, (cost * -difference / 10000).round(),
                  voucher: 'shortage',
                  number: number,
                  sourceType: 'settlement:${line.batchId}',
                  sourceId: id);
            }
          }
        }

        await finance.cash(actor, custody, -actualCash,
            voucher: 'transfer', number: number, sourceType: 'settlement', sourceId: id);
        await finance.cash(actor, await finance.mainBox(), actualCash,
            voucher: 'transfer', number: number, sourceType: 'settlement', sourceId: id);
        final cash = actualCash - data.expectedCash;
        if (cash != 0) {
          final e = explanation(cashKey);
          await discrepancy(cashKey, null, cash, e);
          if (cash > 0) {
            await finance.cash(actor, custody, cash,
                voucher: 'overage', number: number, sourceType: 'settlement', sourceId: id);
          } else if (e.resolution == Resolution.writeOff || e.resolution == Resolution.corrected) {
            await finance.cash(actor, custody, cash,
                voucher: 'shortage', number: number, sourceType: 'settlement', sourceId: id);
          }
          // Charged or carried forward: it simply stays owed.
        }

        // What the phone sent for this trip is decided by this settlement.
        final sent = await _submissions(tripId);
        for (final op in sent) {
          await recordDecision(this, actor, op, 'approved', 'approve');
        }
        await (db.update(db.dailySettlements)..where((s) => s.id.equals(id))).write(DailySettlementsCompanion(
            opId: Value(sent.firstOrNull?.opId),
            status: const Value('approved'), approvedBy: Value(actor.userId), approvedAt: Value(now)));
        await (db.update(db.trips)..where((t) => t.id.equals(tripId))).write(
            TripsCompanion(status: const Value('closed'), closedAt: Value(now), updatedAt: Value(now)));
        await log(actor, 'settlement.approved', 'settlement', id,
            {'trip': trip.number, 'expected': data.expectedCash, 'actual': actualCash});
        return number;
      });

  Future<int> _cost(String representativeId, String productId) async {
    final row = (await _rows('''
SELECT sum(CASE WHEN t.representative_id = ?1 THEN m.qty ELSE -m.qty END * ifnull(m.unit_cost_u, 0)) AS value,
       sum(CASE WHEN t.representative_id = ?1 THEN m.qty ELSE -m.qty END) AS qty
FROM inventory_movements m
JOIN stock_accounts f ON f.id = m.from_account_id JOIN stock_accounts t ON t.id = m.to_account_id
WHERE m.product_id = ?2 AND (ifnull(t.representative_id,'') = ?1) <> (ifnull(f.representative_id,'') = ?1)''',
            [representativeId, productId]))
        .single;
    final qty = row['qty'] as int? ?? 0;
    return qty > 0 ? ((row['value'] as int? ?? 0) / qty).round() : 0;
  }

  Future<List<({DailySettlement settlement, String representative})>> history() async => [
        for (final row in await (db.select(db.dailySettlements)
              ..orderBy([(s) => OrderingTerm.desc(s.number)]))
            .join([
          innerJoin(db.representatives, db.representatives.id.equalsExp(db.dailySettlements.representativeId)),
          innerJoin(db.users, db.users.id.equalsExp(db.representatives.userId)),
        ]).get())
          (settlement: row.readTable(db.dailySettlements), representative: row.readTable(db.users).displayName)
      ];
}
