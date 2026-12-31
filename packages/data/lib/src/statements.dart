import 'dart:math';

import 'package:drift/drift.dart';

import 'finance.dart';
import 'parties.dart';

/// What moved an account.
enum StatementEntry {
  opening,
  invoice,
  collection,
  returned,
  paidOut,
  receipt,
  sentBack,
  supplierPaid,
  supplierRefund,
  noteFrom,
  noteTo,
  other,

  /// All that was sold to them, or bought from them, in one figure: for who may
  /// not see the papers.
  soldSide,
  boughtSide,
}

/// One product of an invoice, a return or a receipt. [quantity] and [price] are
/// in [unit]; [total] is after [discount] and tax.
typedef StatementItem = ({String product, String unit, int quantity, int price, int discount, int total});

/// [debit] is charged to them and [credit] is in their favour: a customer's
/// invoice and what they paid on it, or what was paid to a supplier and the
/// goods they delivered.
typedef StatementLine = ({
  int at,
  StatementEntry entry,
  String number,
  int debit,
  int credit,
  int balance,
  List<StatementItem> items,
});

/// The account of one customer over a period. Balances are what
/// they owe, less than zero when it is owed to them. [before] is the balance the
/// period began with.
typedef Statement = ({int before, List<StatementLine> lines, int debit, int credit, int balance});

typedef _Raw = ({int at, StatementEntry entry, String number, int debit, int credit, List<StatementItem> items});

/// Papers that were reversed are left out with their reversal, so a corrected
/// invoice is seen once, as it is now, on its own day.
extension Statements on Finance {
  /// Everything between us and a customer: what they took and paid, and what
  /// was bought from them. Whoever may not see one side ([sales], [purchases])
  /// has its sum in place of its papers.
  Future<Statement> customerStatement(String customerId,
      {DateTime? from, DateTime? to, bool sales = true, bool purchases = true}) async {
    final sold = await _sold(customerId), bought = await _bought(customerId);
    List<_Raw> sum(List<_Raw> side, StatementEntry entry) {
      final net = side.fold(0, (sum, x) => sum + x.debit - x.credit);
      return [
        if (net != 0) (at: 0, entry: entry, number: '', debit: max(net, 0), credit: max(-net, 0), items: const [])
      ];
    }

    final raw = [
      ...sales ? sold : sum(sold, StatementEntry.soldSide),
      ...purchases ? bought : sum(bought, StatementEntry.boughtSide),
    ];
    // What stood before the system is one figure, whichever side it was entered on.
    final openings = [for (final x in raw) if (x.entry == StatementEntry.opening) x];
    return _statement([
      ...sum(openings, StatementEntry.opening),
      for (final x in raw) if (x.entry != StatementEntry.opening) x,
    ], from, to);
  }

  Future<List<_Raw>> _sold(String customerId) async {
    final rows = await db.customSelect('''
WITH t AS (
  SELECT CASE source_type WHEN 'opening_change' THEN 'opening' ELSE source_type END AS source,
    CASE WHEN source_type = 'opening_change' THEN customer_id ELSE source_id END AS source_id,
    sum(max(amount, 0)) AS debit, -sum(min(amount, 0)) AS credit, sum(amount) AS net,
    max(type = 'reversal') AS undone, min(posted_at) AS posted
  FROM customer_account_transactions WHERE customer_id = ?1 GROUP BY 1, 2)
SELECT t.*, w.kind, coalesce(v.number, c.number, r.number, w.number, '') AS number,
  coalesce(v.issued_at, c.collected_at, r.returned_at, w.paid_at, t.posted) AS at
FROM t
LEFT JOIN sales_invoices v ON t.source = 'invoice' AND v.id = t.source_id
LEFT JOIN collections c ON t.source = 'collection' AND c.id = t.source_id
LEFT JOIN returns r ON t.source = 'return' AND r.id = t.source_id
LEFT JOIN vouchers w ON t.source = 'voucher' AND w.id = t.source_id
-- One paid in full owed nothing, so undoing it wrote nothing here; its paper says it.
WHERE net <> 0 OR NOT (undone OR t.source = 'opening' OR ifnull(coalesce(v.status, r.status), '') = 'reversed')''', variables: [Variable.withString(customerId)]).get();
    final items = <String, List<StatementItem>>{};
    for (final r in await db.customSelect('''
SELECT i.invoice_id AS paper, i.product_name_snapshot AS product, n.name_ar AS unit, i.unit_qty AS qty,
  i.unit_price AS price, i.discount, i.line_total AS total, i.line_no AS line
FROM sales_invoice_items i JOIN sales_invoices v ON v.id = i.invoice_id JOIN units n ON n.id = i.unit_id
WHERE v.customer_id = ?1
UNION ALL
SELECT x.return_id, p.name_ar, n.name_ar, x.base_qty, CAST(round(x.credit * 1.0 / x.base_qty) AS INTEGER), 0, x.credit, x.rowid
FROM return_items x JOIN returns r ON r.id = x.return_id JOIN products p ON p.id = x.product_id
JOIN units n ON n.id = p.base_unit_id WHERE r.customer_id = ?1 AND x.line_no IS NULL
UNION ALL
SELECT x.return_id, p.name_ar, n.name_ar, sum(x.base_qty) / x.unit_factor, x.unit_price, sum(x.discount), sum(x.credit), x.line_no
FROM return_items x JOIN returns r ON r.id = x.return_id JOIN products p ON p.id = x.product_id
JOIN units n ON n.id = x.unit_id WHERE r.customer_id = ?1 AND x.line_no IS NOT NULL GROUP BY x.return_id, x.line_no
ORDER BY paper, line''', variables: [Variable.withString(customerId)]).get()) {
      (items[r.read<String>('paper')] ??= []).add(_item(r));
    }
    return [
      for (final r in rows)
        (
          at: r.read<int>('at'),
          entry: switch (r.read<String>('source')) {
            'opening' => StatementEntry.opening,
            'invoice' => StatementEntry.invoice,
            'collection' => StatementEntry.collection,
            'return' => StatementEntry.returned,
            'voucher' => switch (r.read<String?>('kind')) {
                'note_from' => StatementEntry.noteFrom,
                'note_to' => StatementEntry.noteTo,
                _ => StatementEntry.paidOut,
              },
            _ => StatementEntry.other,
          },
          number: r.read<String>('number'),
          // The opening balance is one figure, however often it was corrected.
          debit: r.read<String>('source') == 'opening' ? max(r.read<int>('net'), 0) : r.read<int>('debit'),
          credit: r.read<String>('source') == 'opening' ? max(-r.read<int>('net'), 0) : r.read<int>('credit'),
          items: items[r.read<String>('source_id')] ?? const [],
        )
    ];
  }

  Future<List<_Raw>> _bought(String supplierId) async {
    final supplier = await (db.select(db.suppliers)..where((x) => x.id.equals(supplierId))).getSingleOrNull();
    if (supplier == null) return const [];
    final receipts = <String, _Raw>{};
    for (final r in await db.customSelect('''
SELECT g.number, g.at, p.name_ar AS product, n.name_ar AS unit, g.qty,
  CAST(round(g.cost_u / 10000.0) AS INTEGER) AS price, 0 AS discount, g.value AS total
FROM ($supplierGoodsSql) g JOIN products p ON p.id = g.product_id JOIN units n ON n.id = p.base_unit_id
WHERE g.supplier_id = ?1 ORDER BY g.line''', variables: [Variable.withString(supplierId)]).get()) {
      final number = r.read<String>('number'), item = _item(r), before = receipts[number];
      receipts[number] = (
        at: r.read<int>('at'),
        entry: StatementEntry.receipt,
        number: number,
        debit: 0,
        credit: (before?.credit ?? 0) + item.total,
        items: [...?before?.items, item],
      );
    }
    final back = <String, _Raw>{};
    for (final r in await db.customSelect('''
SELECT b.number, b.issued_at AS at, b.total AS whole, p.name_ar AS product, n.name_ar AS unit, i.unit_qty AS qty, i.price,
  i.discount, i.total
FROM purchase_papers b JOIN purchase_paper_items i ON i.number = b.number JOIN products p ON p.id = i.product_id
JOIN units n ON n.id = i.unit_id
WHERE b.kind = 'return' AND b.status = 'posted' AND b.supplier_id = ?1 ORDER BY b.number, i.line_no''',
        variables: [Variable.withString(supplierId)]).get()) {
      final number = r.read<String>('number');
      back[number] = (
        at: r.read<int>('at'),
        entry: StatementEntry.sentBack,
        number: number,
        debit: r.read<int>('whole'),
        credit: 0,
        items: [...?back[number]?.items, _item(r)],
      );
    }
    final paid = await (db.select(db.vouchers)
          ..where((v) => v.supplierId.equals(supplierId) & v.status.equals('posted')))
        .get();
    final opening = supplier.openingBalance;
    return [
      if (opening != 0)
        // Before everything else, whenever it was entered.
        (
          at: 0,
          entry: StatementEntry.opening,
          number: '',
          debit: max(-opening, 0),
          credit: max(opening, 0),
          items: const []
        ),
      ...receipts.values,
      ...back.values,
      for (final v in paid)
        (
          at: v.paidAt,
          entry: v.kind == VoucherKind.supplierIn.code ? StatementEntry.supplierRefund : StatementEntry.supplierPaid,
          number: v.number,
          debit: v.kind == VoucherKind.supplierIn.code ? 0 : v.amount,
          credit: v.kind == VoucherKind.supplierIn.code ? v.amount : 0,
          items: const []
        ),
    ];
  }

  /// What was paid out to customers in a period, for goods or otherwise, less
  /// what they gave back of it.
  Future<int> paidToCustomers({required DateTime from, required DateTime to}) async {
    final row = await db.customSelect(
        "SELECT ifnull(sum(CASE kind WHEN 'supplier_in' THEN -amount ELSE amount END), 0) AS n FROM vouchers "
        "WHERE kind IN ('customer_out', 'supplier_in', 'supplier_out') AND status = 'posted' "
        'AND paid_at >= ?1 AND paid_at < ?2',
        variables: [Variable.withInt(dayStart(from)), Variable.withInt(dayStart(to, 1))]).getSingle();
    return row.read<int>('n');
  }
}

/// The first moment of a day, or of one [later] days after.
int dayStart(DateTime day, [int later = 0]) =>
    DateTime(day.year, day.month, day.day + later).millisecondsSinceEpoch;

StatementItem _item(QueryRow r) => (
      product: r.read<String>('product'),
      unit: r.read<String>('unit'),
      quantity: r.read<int>('qty'),
      price: r.read<int>('price'),
      discount: r.read<int>('discount'),
      total: r.read<int>('total'),
    );

Statement _statement(List<_Raw> all, DateTime? from, DateTime? to) {
  all.sort((a, b) {
    if (a.entry != b.entry) {
      if (a.entry == StatementEntry.opening) return -1;
      if (b.entry == StatementEntry.opening) return 1;
    }
    final byTime = a.at.compareTo(b.at);
    return byTime != 0 ? byTime : a.number.compareTo(b.number);
  });
  final start = from == null ? null : dayStart(from), end = to == null ? null : dayStart(to, 1);
  var balance = 0, before = 0, debit = 0, credit = 0;
  final lines = <StatementLine>[];
  for (final x in all) {
    if (end != null && x.at >= end) continue;
    balance += x.debit - x.credit;
    if (start != null && (x.at < start || x.entry == StatementEntry.opening)) {
      before = balance;
      continue;
    }
    debit += x.debit;
    credit += x.credit;
    lines.add((
      at: x.at,
      entry: x.entry,
      number: x.number,
      debit: x.debit,
      credit: x.credit,
      balance: balance,
      items: x.items
    ));
  }
  return (before: before, lines: lines, debit: debit, credit: credit, balance: balance);
}
