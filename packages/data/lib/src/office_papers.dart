import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'catalog.dart';
import 'desktop_database.dart';
import 'finance.dart';
import 'inventory.dart';
import 'office_invoices.dart';
import 'parties.dart';
import 'payment.dart';
import 'records.dart';
import 'running_entry.dart';
import 'statements.dart';

/// The four papers entered at the office.
enum PaperKind {
  sale,
  saleReturn,
  purchase,
  purchaseReturn;

  /// With a supplier, not a customer.
  bool get buying => this == purchase || this == purchaseReturn;
  bool get returning => this == saleReturn || this == purchaseReturn;

  /// The paper a return is made against.
  PaperKind get original => buying ? purchase : sale;
  PaperKind get back => buying ? purchaseReturn : saleReturn;
  Permission get views => buying ? Permission.purchasesView : Permission.salesView;
  Permission get manages => buying ? Permission.purchasesManage : Permission.salesManage;
}

/// The state goods come back in, or go back to the supplier in.
const returnConditions = [Bucket.sellable, Bucket.damaged, Bucket.expired];

/// One line of a purchase or of a return, as it is typed.
class PaperLineInput {
  const PaperLineInput(
      {required this.productUnitId,
      required this.quantity,
      required this.price,
      this.discount = 0,
      this.condition = Bucket.sellable,
      this.batchNo,
      this.expiryDate,
      this.unitCost});
  final String productUnitId;

  /// In this unit, not in base units.
  final int quantity;
  final int price;

  /// Off the whole line.
  final int discount;
  final Bucket condition;

  /// For a purchase of a product that expires.
  final String? batchNo, expiryDate;

  /// What a base unit cost, in 1/10000 piaster, for a line of an old receipt that
  /// was not touched and keeps its exact cost.
  final int? unitCost;
}

/// One line of a paper as it was entered. [unitCost] is set for a purchase.
typedef PaperLine = ({
  String productId,
  String sku,
  String product,
  String unitId,
  String unit,
  int factor,
  int quantity,
  int price,
  int discount,
  int tax,
  int total,
  Bucket condition,
  String? batchNo,
  String? expiryDate,
  int? unitCost,
});

/// Everything one paper says. [id] is the number of a purchase or its return,
/// which have no other. [before] is what the party owed (> 0) or was owed (< 0)
/// just before it.
typedef PaperDetail = ({
  PaperKind kind,
  String id,
  String number,
  String status,
  String partyId,
  String party,
  String? phone,
  String? address,
  String? warehouseId,
  String? warehouse,
  String? representative,
  String? trip,
  int at,
  String? note,

  /// The invoice or the receipt a return was made against.
  String? against,
  String? againstNumber,
  int paid,
  bool bank,
  int before,
  List<PaperLine> lines,
});

extension PaperSums on PaperDetail {
  int get subtotal => lines.fold(0, (sum, l) => sum + l.price * l.quantity);
  int get discount => lines.fold(0, (sum, l) => sum + l.discount);
  int get tax => lines.fold(0, (sum, l) => sum + l.tax);
  int get total => lines.fold(0, (sum, l) => sum + l.total);
  bool get posted => status == 'posted';

  /// One brought by a representative's phone is corrected with its approval.
  bool get office => representative == null;
}

/// A paper in a list.
typedef PaperSummary = ({String id, String number, String party, String by, int at, int total, String status});

/// [price] is for one [unit] of [factor] base ones, [discount] off [quantity] of them.
typedef LastDeal = ({String unit, int factor, int price, int quantity, int discount, int at});

typedef _Entered = ({Product product, ProductUnit unit, PaperLineInput line, int base, LineAmounts amounts});
typedef _Batch = ({String id, int left, int? cost});

/// [line] in a unit that [product] has today: the same one, one of the same
/// size, or the base unit for the same money.
({String productUnitId, int quantity, int price, int discount}) lineToday(InvoiceProduct product, PaperLine line) {
  final same = product.units.where((u) => u.unit.factor == line.factor);
  final unit = same.where((u) => u.kind.id == line.unitId).firstOrNull ?? same.firstOrNull;
  if (unit != null) {
    return (productUnitId: unit.unit.id, quantity: line.quantity, price: line.price, discount: line.discount);
  }
  // Rounded up, and the discount takes the difference: the total stays.
  final quantity = line.quantity * line.factor, price = (line.price + line.factor - 1) ~/ line.factor;
  final net = line.price * line.quantity - line.discount;
  return (
    productUnitId: product.units.first.unit.id,
    quantity: quantity,
    price: price,
    discount: price * quantity - net
  );
}

/// Purchases, and returns both ways, entered at the office; and all four papers
/// read back to be seen, printed or corrected.
extension OfficePapers on OfficeInvoices {
  // ---------------------------------------------------------------- From a customer

  /// Takes goods back from a customer into a warehouse: they are credited, and
  /// what is [paid] back to them, the whole of it when null, leaves the cashbox
  /// or the bank. [invoiceId] names the sale they were bought on: no more than
  /// was sold on it comes back, at the cost it left at. Returns the id.
  Future<String> takeReturn(Actor actor,
          {required String warehouseId,
          required String customerId,
          required List<PaperLineInput> lines,
          int? paid = 0,
          String method = 'cash',
          String? reference,
          String? invoiceId,
          String? note,
          int? at}) =>
      _takeReturn(actor,
          warehouseId: warehouseId,
          customerId: customerId,
          lines: lines,
          paid: paid,
          method: method,
          reference: reference,
          invoiceId: invoiceId,
          note: note,
          at: at);

  Future<String> _takeReturn(Actor actor,
          {required String warehouseId,
          required String customerId,
          required List<PaperLineInput> lines,
          required int? paid,
          required String method,
          String? reference,
          String? invoiceId,
          String? note,
          int? at,
          String? replacing}) =>
      change(actor, Permission.salesManage, () async {
        final entered = await _enter(lines, taxed: true);
        _checkMethod(method, paid, reference);
        await asCustomer(actor, customerId);
        final sold = invoiceId == null ? null : await _soldOn(invoiceId, customerId, replacing);
        final total = entered.fold<int>(0, (sum, l) => sum + l.amounts.total);
        final refund = paid ?? total;
        if (refund < 0 || refund > total) throw const RecordException(RecordError.invalid, 'paid');
        final id = newId('return'), number = await nextNumber('return', 'RET');
        await db.into(db.returns).insert(ReturnsCompanion.insert(
            id: id,
            number: number,
            customerId: customerId,
            invoiceId: Value(invoiceId),
            status: 'posted',
            creditTotal: total,
            returnedAt: at ?? now,
            postedAt: Value(now),
            warehouseId: Value(warehouseId),
            note: Value(Repository.optional(note))));
        for (final (i, l) in entered.indexed) {
          final batches = sold == null
              ? [(id: await _batchOf(customerId, l.product.id), left: l.base, cost: null)]
              : sold[l.product.id] ?? const <_Batch>[];
          final taken = _draw(l.base, batches);
          if (taken == null) throw const RecordException(RecordError.invalid, 'returned');
          sold?[l.product.id] = taken.rest;
          var credit = l.amounts.total, discount = l.amounts.discount, left = l.base;
          for (final part in taken.parts) {
            left -= part.quantity;
            final share = left == 0 ? credit : l.amounts.total * part.quantity ~/ l.base;
            final off = left == 0 ? discount : l.amounts.discount * part.quantity ~/ l.base;
            credit -= share;
            discount -= off;
            await db.into(db.returnItems).insert(ReturnItemsCompanion.insert(
                id: newId(),
                returnId: id,
                productId: l.product.id,
                batchId: part.id,
                baseQty: part.quantity,
                credit: share,
                reason: Repository.optional(note) ?? '',
                declaredCondition: l.line.condition.name,
                approvedCondition: Value(l.line.condition.name),
                lineNo: Value(i + 1),
                unitId: Value(l.unit.unitId),
                unitFactor: Value(l.unit.factor),
                unitPrice: Value(l.line.price),
                discount: Value(off)));
            await inventory.post(actor,
                type: 'customer_return',
                productId: l.product.id,
                batchId: part.id,
                quantity: part.quantity,
                from: customerPlace(customerId),
                to: warehousePlace(warehouseId, l.line.condition),
                sourceType: 'return',
                sourceId: id,
                unitCost: part.cost,
                at: at);
          }
        }
        await finance.customerEntry(actor, customerId, -total,
            type: 'return_credit', sourceType: 'return', sourceId: id);
        await finance.customerEntry(actor, customerId, refund,
            type: 'collection', sourceType: 'return', sourceId: id);
        final box = method == 'cash' ? await finance.mainBox() : await finance.bankBox();
        // A phone knows the boxes only when its user may see them.
        final known = RunningEntry.current?.series == null || actor.may(Permission.financeManage);
        if (known && refund > 0 && await finance.balance(box) < refund) throw const RecordException(RecordError.invalid, 'balance');
        await finance.cash(actor, box, -refund,
            voucher: 'payment', number: number, sourceType: 'return', sourceId: id);
        await log(actor, 'return.taken', 'return', id,
            {'total': total, if (Repository.optional(reference) != null) 'reference': Repository.optional(reference)});
        return id;
      });

  /// Corrects a return: a new one takes its place, on the day of the old one.
  /// Returns the new one's id.
  Future<String> replaceReturn(Actor actor, String id,
          {required String warehouseId,
          required String customerId,
          required List<PaperLineInput> lines,
          int? paid = 0,
          String method = 'cash',
          String? reference,
          String? invoiceId,
          String? note}) =>
      change(actor, Permission.salesManage, () async {
        final old = await _openReturn(id);
        // The refund comes back before the new one is paid; the goods stay until
        // the new ones are in, because some may have been sold again since.
        await _returnMoney(actor, old);
        final fresh = await _takeReturn(actor,
            warehouseId: warehouseId,
            customerId: customerId,
            lines: lines,
            paid: paid,
            method: method,
            reference: reference,
            invoiceId: invoiceId,
            note: note,
            at: old.returnedAt,
            replacing: id);
        await _returnGoods(actor, old);
        await log(actor, 'return.reversed', 'return', id, {'reason': 'تعديل'});
        return fresh;
      });

  /// Undoes a return as if it had not been: the goods go back to the customer
  /// and what was paid to them back into the box. Refused when the goods have
  /// left the warehouse since.
  Future<void> undoReturn(Actor actor, String id, String reason) => change(actor, Permission.salesManage, () async {
        final why = Repository.need(reason, 'reason');
        final old = await _openReturn(id);
        await _returnMoney(actor, old);
        await _returnGoods(actor, old);
        await log(actor, 'return.reversed', 'return', id, {'reason': why});
      });

  Future<Return> _openReturn(String id) async {
    final old = await (db.select(db.returns)..where((r) => r.id.equals(id))).getSingle();
    if (old.status != 'posted' || old.representativeId != null) {
      throw const RecordException(RecordError.inUse, 'return');
    }
    return old;
  }

  Future<void> _returnMoney(Actor actor, Return old) async {
    var refunded = 0;
    for (final entry in await (db.select(db.cashTransactions)
          ..where((t) => t.sourceType.equals('return') & t.sourceId.equals(old.id)))
        .get()) {
      refunded -= entry.amount;
      await finance.cash(actor, entry.cashboxId, -entry.amount,
          voucher: 'reversal', number: old.number, sourceType: 'return', sourceId: old.id);
    }
    await finance.customerEntry(actor, old.customerId, old.creditTotal - refunded,
        type: 'reversal', sourceType: 'return', sourceId: old.id);
    await (db.update(db.returns)..where((r) => r.id.equals(old.id)))
        .write(const ReturnsCompanion(status: Value('reversed')));
  }

  Future<void> _returnGoods(Actor actor, Return old) => _putBack(actor, 'return', old.id);

  /// Moves everything a paper moved the other way, at the same cost.
  Future<void> _putBack(Actor actor, String sourceType, String sourceId) async {
    final accounts = {for (final a in await db.select(db.stockAccounts).get()) a.id: a};
    StockPlace place(String id) {
      final a = accounts[id]!;
      return (
        kind: a.kind,
        bucket: a.bucket == 'external' ? null : Bucket.values.byName(a.bucket),
        warehouseId: a.warehouseId,
        representativeId: a.representativeId,
        customerId: a.customerId,
        supplierId: a.supplierId
      );
    }

    for (final m in await (db.select(db.inventoryMovements)
          ..where((m) => m.sourceType.equals(sourceType) & m.sourceId.equals(sourceId)))
        .get()) {
      await inventory.post(actor,
          type: 'reversal',
          productId: m.productId,
          batchId: m.batchId,
          quantity: m.qty,
          from: place(m.toAccountId),
          to: place(m.fromAccountId),
          sourceType: sourceType,
          sourceId: sourceId,
          unitCost: m.unitCostU);
    }
  }

  /// What may still come back of an invoice, by product and batch. A return
  /// being replaced does not count.
  Future<Map<String, List<_Batch>>> _soldOn(String invoiceId, String? customerId, [String? replacing]) async {
    final invoice = await (db.select(db.salesInvoices)..where((v) => v.id.equals(invoiceId))).getSingle();
    if (invoice.status != 'posted' || customerId != null && invoice.customerId != customerId) {
      throw const RecordException(RecordError.invalid, 'against');
    }
    return _left(await db.customSelect('''
SELECT i.product_id, i.batch_id, sum(i.base_qty) AS qty,
  (SELECT m.unit_cost_u FROM inventory_movements m WHERE m.type = 'sale_delivery' AND m.source_id IN (v.number, v.op_id)
     AND m.product_id = i.product_id AND m.batch_id = i.batch_id LIMIT 1) AS cost
FROM sales_invoice_items i JOIN sales_invoices v ON v.id = i.invoice_id
WHERE v.id = ? GROUP BY i.product_id, i.batch_id ORDER BY min(i.line_no)''',
        variables: [Variable.withString(invoiceId)]).get(), await db.customSelect('''
SELECT x.product_id, x.batch_id, sum(x.base_qty) AS qty FROM return_items x JOIN returns r ON r.id = x.return_id
WHERE r.invoice_id = ?1 AND r.status IN ('posted','pending_review') AND r.id <> ?2 GROUP BY x.product_id, x.batch_id''',
        variables: [Variable.withString(invoiceId), Variable.withString(replacing ?? '')]).get());
  }

  static Map<String, List<_Batch>> _left(List<QueryRow> came, List<QueryRow> went) {
    final batches = <String, List<_Batch>>{};
    for (final r in came) {
      (batches[r.read<String>('product_id')] ??= []).add(
          (id: r.read<String>('batch_id'), left: r.read<int>('qty'), cost: r.read<int?>('cost')));
    }
    for (final r in went) {
      final list = batches[r.read<String>('product_id')];
      if (list == null) continue;
      var gone = r.read<int>('qty');
      // Out of its own batch first; what a phone gave another one counts too.
      final own = r.read<String>('batch_id');
      for (final same in [true, false]) {
        for (final (i, b) in list.indexed) {
          if ((b.id == own) != same) continue;
          final take = b.left < gone ? b.left : gone;
          gone -= take;
          list[i] = (id: b.id, left: b.left - take, cost: b.cost);
        }
      }
    }
    return batches;
  }

  /// [quantity] out of [from] in their order, and what it leaves; null when
  /// there is not as much.
  static ({List<({String id, int quantity, int? cost})> parts, List<_Batch> rest})? _draw(
      int quantity, List<_Batch> from) {
    var left = quantity;
    final parts = <({String id, int quantity, int? cost})>[], rest = <_Batch>[];
    for (final b in from) {
      final take = b.left < left ? b.left : left;
      left -= take;
      if (take > 0) parts.add((id: b.id, quantity: take, cost: b.cost));
      rest.add((id: b.id, left: b.left - take, cost: b.cost));
    }
    return left > 0 ? null : (parts: parts, rest: rest);
  }

  /// The batch goods without an invoice belong to: what this customer took last,
  /// or what came last.
  Future<String> _batchOf(String customerId, String productId) async {
    final row = await db.customSelect('''
SELECT id FROM (
  SELECT i.batch_id AS id, 0 AS place, v.issued_at AS at FROM sales_invoice_items i JOIN sales_invoices v ON v.id = i.invoice_id
  WHERE v.customer_id = ?1 AND i.product_id = ?2 AND v.status = 'posted'
  UNION ALL SELECT id, 1, created_at FROM batches WHERE product_id = ?2)
ORDER BY place, at DESC LIMIT 1''',
        variables: [Variable.withString(customerId), Variable.withString(productId)]).getSingleOrNull();
    return row?.read<String>('id') ?? await catalog.batch(productId);
  }

  // ---------------------------------------------------------------- With a supplier

  /// Receives goods and keeps what the supplier's invoice said: units, prices
  /// and discounts. What is [paid] at once, the whole of it when null, is paid by
  /// a voucher. Returns the number.
  Future<String> purchase(Actor actor,
          {required String warehouseId,
          required String supplierId,
          required List<PaperLineInput> lines,
          int? paid = 0,
          String method = 'cash',
          String? reference,
          String? note,
          int? at}) =>
      change(actor, Permission.purchasesManage, () async {
        final entered = await _enter(lines);
        final goods = [
          for (final l in entered)
            ReceiptLine(
                productId: l.product.id,
                quantity: l.base,
                unitCost: l.line.unitCost ?? divideRounded(l.amounts.total * 10000, l.base),
                batchNo: l.line.batchNo,
                expiryDate: l.line.expiryDate)
        ];
        final number = await buy(actor,
            warehouseId: warehouseId,
            supplierId: supplierId,
            lines: goods,
            paid: paid,
            method: method,
            reference: reference,
            at: at);
        await _write('purchase', number,
            warehouseId: warehouseId,
            supplierId: supplierId,
            entered: entered,
            // What the ledger says it cost, so no two pages disagree.
            totals: [for (final g in goods) divideRounded(g.quantity * g.unitCost, 10000)],
            note: note,
            at: at);
        return number;
      });

  /// Corrects a purchase as [Inventory.replaceReceipt] does. What was paid on it
  /// stays paid. Returns the new number.
  Future<String> replacePurchase(Actor actor, String number,
          {required String warehouseId,
          required String supplierId,
          required List<PaperLineInput> lines,
          String? note}) =>
      change(actor, Permission.purchasesManage, () async {
        final old = await inventory.receipt(number);
        // First in, then out: what was sold meanwhile comes from the new one.
        final fresh = await purchase(actor,
            warehouseId: warehouseId, supplierId: supplierId, lines: lines, note: note, at: old.at);
        await inventory.cancelReceipt(actor, number, '→ $fresh');
        await _movePayment(old.supplierId, supplierId, number, fresh);
        return fresh;
      });

  /// Returns goods to a supplier: they owe their price, or pay some of it at
  /// once. [receipt] is the number of the purchase they came on: no more than it
  /// brought goes back. Returns the number.
  Future<String> sendBack(Actor actor,
          {required String warehouseId,
          required String supplierId,
          required List<PaperLineInput> lines,
          int? paid = 0,
          String method = 'cash',
          String? reference,
          String? receipt,
          String? note,
          int? at}) =>
      change(actor, Permission.purchasesManage, () async {
        final entered = await _enter(lines);
        _checkMethod(method, paid, reference);
        await asSupplier(actor, supplierId);
        final came = receipt == null ? null : await _receivedOn(receipt, supplierId);
        final total = entered.fold<int>(0, (sum, l) => sum + l.amounts.total);
        final refund = paid ?? total;
        if (refund < 0 || refund > total) throw const RecordException(RecordError.invalid, 'paid');
        final number = await nextNumber('purchase_return', 'PRT');
        await _write('return', number,
            warehouseId: warehouseId,
            supplierId: supplierId,
            entered: entered,
            totals: [for (final l in entered) l.amounts.total],
            against: receipt,
            note: note,
            at: at);
        for (final l in entered) {
          var left = l.base;
          final from = came?[l.product.id];
          if (came != null) {
            final drawn = _draw(l.base, from ?? const []);
            if (drawn == null) throw const RecordException(RecordError.invalid, 'returned');
          }
          for (final held in await inventory.available(warehouseId, l.product.id, l.line.condition)) {
            if (left == 0) break;
            final at0 = from?.indexWhere((b) => b.id == held.batchId) ?? 0;
            if (at0 < 0) continue;
            var take = held.available < left ? held.available : left;
            if (from != null) {
              final b = from[at0];
              if (b.left < take) take = b.left;
              from[at0] = (id: b.id, left: b.left - take, cost: b.cost);
            }
            if (take == 0) continue;
            left -= take;
            // The ledger's word for goods leaving the way they came.
            await inventory.post(actor,
                type: 'reversal',
                productId: l.product.id,
                batchId: held.batchId,
                quantity: take,
                from: warehousePlace(warehouseId, l.line.condition),
                to: supplierPlace(supplierId),
                sourceType: 'purchase_return',
                sourceId: number,
                at: at);
          }
          if (left > 0) throw const RecordException(RecordError.insufficientStock);
        }
        if (refund > 0) {
          await finance.voucher(actor, VoucherKind.supplierIn,
              forId: supplierId, amount: refund, method: method, reference: reference, description: number, at: at);
        }
        await log(actor, 'purchase_return.sent', 'purchase_return', number, {'total': total});
        return number;
      });

  /// Corrects goods returned to a supplier, on the day of the old paper. What
  /// they paid back stays. Returns the new number.
  Future<String> replaceSentBack(Actor actor, String number,
          {required String warehouseId,
          required String supplierId,
          required List<PaperLineInput> lines,
          String? receipt,
          String? note}) =>
      change(actor, Permission.purchasesManage, () async {
        final old = await (db.select(db.purchasePapers)..where((p) => p.number.equals(number))).getSingle();
        await undoSentBack(actor, number, 'تعديل');
        final fresh = await sendBack(actor,
            warehouseId: warehouseId,
            supplierId: supplierId,
            lines: lines,
            receipt: receipt,
            note: note,
            at: old.issuedAt);
        await _movePayment(old.supplierId, supplierId, number, fresh);
        return fresh;
      });

  /// Takes the goods into the warehouse again as if they had not gone back.
  Future<void> undoSentBack(Actor actor, String number, String reason) =>
      change(actor, Permission.purchasesManage, () async {
        final why = Repository.need(reason, 'reason');
        final old = await (db.select(db.purchasePapers)..where((p) => p.number.equals(number))).getSingle();
        if (old.kind != 'return' || old.status != 'posted') throw const RecordException(RecordError.inUse, 'return');
        await _putBack(actor, 'purchase_return', number);
        await (db.update(db.purchasePapers)..where((p) => p.number.equals(number)))
            .write(const PurchasePapersCompanion(status: Value('reversed')));
        await log(actor, 'purchase_return.reversed', 'purchase_return', number, {'reason': why});
      });

  Future<Map<String, List<_Batch>>> _receivedOn(String receipt, String? supplierId) async {
    final paper = await inventory.receipt(receipt);
    final undone = await (db.select(db.inventoryMovements)
          ..where((m) => m.sourceType.equals('receipt') & m.sourceId.equals(receipt) & m.type.equals('reversal'))
          ..limit(1))
        .get();
    if (undone.isNotEmpty || supplierId != null && paper.supplierId != supplierId) {
      throw const RecordException(RecordError.invalid, 'against');
    }
    return _left(await db.customSelect('''
SELECT product_id, batch_id, sum(qty) AS qty, NULL AS cost FROM inventory_movements
WHERE source_type = 'receipt' AND type = 'receive' AND source_id = ? GROUP BY product_id, batch_id ORDER BY min(rowid)''',
        variables: [Variable.withString(receipt)]).get(), await db.customSelect('''
SELECT m.product_id, m.batch_id, sum(m.qty) AS qty FROM inventory_movements m
JOIN purchase_papers b ON b.number = m.source_id
WHERE m.source_type = 'purchase_return' AND b.against = ? AND b.status = 'posted' GROUP BY m.product_id, m.batch_id''',
        variables: [Variable.withString(receipt)]).get());
  }

  /// The voucher that paid a paper names it; it now names the one in its place.
  Future<void> _movePayment(String was, String supplierId, String number, String fresh) async {
    if (was != supplierId) return;
    await (db.update(db.vouchers)
          ..where((v) => v.supplierId.equals(supplierId) & v.description.equals(number) & v.status.equals('posted')))
        .write(VouchersCompanion(description: Value(fresh)));
  }

  Future<void> _write(String kind, String number,
      {required String warehouseId,
      required String supplierId,
      required List<_Entered> entered,
      required List<int> totals,
      String? against,
      String? note,
      int? at}) async {
    await db.into(db.purchasePapers).insert(PurchasePapersCompanion.insert(
        number: number,
        kind: kind,
        supplierId: supplierId,
        warehouseId: warehouseId,
        against: Value(against),
        status: 'posted',
        total: totals.fold(0, (sum, t) => sum + t),
        note: Value(Repository.optional(note)),
        issuedAt: at ?? now,
        postedAt: now));
    for (final (i, l) in entered.indexed) {
      await db.into(db.purchasePaperItems).insert(PurchasePaperItemsCompanion.insert(
          id: newId(),
          number: number,
          lineNo: i + 1,
          productId: l.product.id,
          unitId: l.unit.unitId,
          unitFactor: l.unit.factor,
          unitQty: l.line.quantity,
          price: l.line.price,
          discount: l.line.discount,
          total: totals[i],
          condition: l.line.condition.name,
          batchNo: Value(Repository.optional(l.line.batchNo)),
          expiryDate: Value(Repository.optional(l.line.expiryDate))));
    }
  }

  // ---------------------------------------------------------------- Lines

  Future<List<_Entered>> _enter(List<PaperLineInput> lines, {bool taxed = false}) async {
    if (lines.isEmpty) throw const RecordException(RecordError.required, 'lines');
    final entered = <_Entered>[];
    for (final line in lines) {
      Repository.atLeast(line.quantity, 1, 'quantity');
      Repository.atLeast(line.price, 0, 'price');
      if (line.discount < 0 || line.discount > line.price * line.quantity) {
        throw const RecordException(RecordError.invalid, 'discount');
      }
      if (!returnConditions.contains(line.condition)) throw const RecordException(RecordError.invalid, 'condition');
      final row = await (db.select(db.productUnits)
              .join([innerJoin(db.products, db.products.id.equalsExp(db.productUnits.productId))])
            ..where(db.productUnits.id.equals(line.productUnitId)))
          .getSingle();
      final unit = row.readTable(db.productUnits), product = row.readTable(db.products);
      entered.add((
        product: product,
        unit: unit,
        line: line,
        base: toBaseQuantity(line.quantity, unit.factor),
        amounts: LineAmounts.of(
            unitPrice: line.price,
            quantity: line.quantity,
            discount: line.discount,
            taxRateBp: taxed ? product.taxRateBp : 0),
      ));
    }
    return entered;
  }

  static void _checkMethod(String method, int? paid, String? reference) {
    if (!paymentMethods.contains(method)) throw const RecordException(RecordError.invalid, 'method');
    if (method != 'cash' && paid != 0) Repository.need(reference, 'reference');
  }

  // ---------------------------------------------------------------- Read back

  /// Papers of one kind by number or by whom they are with, newest first.
  Future<List<PaperSummary>> papers(PaperKind kind, {String search = '', int limit = 200}) async => [
        for (final r in await db.customSelect(switch (kind) {
          PaperKind.sale => '''
SELECT v.id, v.number, k.name AS party, ifnull(u.display_name, '') AS by, v.issued_at AS at, v.total, v.status
FROM sales_invoices v JOIN customers k ON k.id = v.customer_id
LEFT JOIN representatives r ON r.id = v.representative_id LEFT JOIN users u ON u.id = r.user_id
WHERE v.number LIKE ?1 OR k.name LIKE ?1 OR ifnull(u.display_name, '') LIKE ?1
ORDER BY v.issued_at DESC, v.number DESC LIMIT ?2''',
          PaperKind.saleReturn => '''
SELECT x.id, x.number, k.name AS party, ifnull(u.display_name, '') AS by, x.returned_at AS at, x.credit_total AS total, x.status
FROM returns x JOIN customers k ON k.id = x.customer_id
LEFT JOIN representatives r ON r.id = x.representative_id LEFT JOIN users u ON u.id = r.user_id
WHERE x.number LIKE ?1 OR k.name LIKE ?1 OR ifnull(u.display_name, '') LIKE ?1
ORDER BY x.returned_at DESC, x.number DESC LIMIT ?2''',
          PaperKind.purchase => '''
SELECT m.source_id AS id, m.source_id AS number, s.name AS party, '' AS by, min(m.occurred_at) AS at,
  sum(CAST(round(m.qty * ifnull(m.unit_cost_u, 0) / 10000.0) AS INTEGER)) AS total,
  CASE WHEN EXISTS (SELECT 1 FROM inventory_movements x WHERE x.type = 'reversal' AND x.source_type = 'receipt'
    AND x.source_id = m.source_id) THEN 'reversed' ELSE 'posted' END AS status
FROM inventory_movements m JOIN stock_accounts f ON f.id = m.from_account_id JOIN suppliers s ON s.id = f.supplier_id
WHERE m.type = 'receive' AND m.source_type = 'receipt' AND (m.source_id LIKE ?1 OR s.name LIKE ?1)
GROUP BY m.source_id ORDER BY at DESC, number DESC LIMIT ?2''',
          PaperKind.purchaseReturn => '''
SELECT b.number AS id, b.number, s.name AS party, '' AS by, b.issued_at AS at, b.total, b.status
FROM purchase_papers b JOIN suppliers s ON s.id = b.supplier_id
WHERE b.kind = 'return' AND (b.number LIKE ?1 OR s.name LIKE ?1)
ORDER BY b.issued_at DESC, b.number DESC LIMIT ?2''',
        }, variables: [Variable.withString('%${search.trim()}%'), Variable.withInt(limit)]).get())
          (
            id: r.read<String>('id'),
            number: r.read<String>('number'),
            party: r.read<String>('party'),
            by: r.read<String>('by'),
            at: r.read<int>('at'),
            total: r.read<int>('total'),
            status: r.read<String>('status'),
          )
      ];

  Future<PaperDetail> open(PaperKind kind, String id) => switch (kind) {
        PaperKind.sale => _openSale(id),
        PaperKind.saleReturn => _openSaleReturn(id),
        _ => _openWithSupplier(kind, id),
      };

  Future<PaperDetail> _openSale(String id) async {
    final p = await paper(id);
    final lines = await db.customSelect('''
SELECT i.product_id, p.sku, i.product_name_snapshot AS product, i.unit_id, n.name_ar AS unit, i.unit_factor AS factor,
  sum(i.unit_qty) AS qty, i.unit_price AS price, sum(i.discount) AS discount, sum(i.tax) AS tax, sum(i.line_total) AS total,
  'sellable' AS condition, NULL AS batch_no, NULL AS expiry_date
FROM sales_invoice_items i JOIN products p ON p.id = i.product_id JOIN units n ON n.id = i.unit_id
WHERE i.invoice_id = ? GROUP BY i.product_id, i.unit_id, i.unit_factor, i.unit_price ORDER BY min(i.line_no)''',
        variables: [Variable.withString(id)]).get();
    return (
      kind: PaperKind.sale,
      id: id,
      number: p.invoice.number,
      status: p.invoice.status,
      partyId: p.customer.id,
      party: p.customer.name,
      phone: p.customer.phone,
      address: p.address,
      warehouseId: p.invoice.warehouseId,
      warehouse: p.warehouse,
      representative: p.representative,
      trip: p.trip,
      at: p.invoice.issuedAt,
      note: p.invoice.note,
      against: null,
      againstNumber: null,
      paid: p.paid,
      bank: await paidIntoBank(id),
      before: p.before,
      lines: [for (final r in lines) _line(r)],
    );
  }

  Future<PaperDetail> _openSaleReturn(String id) async {
    final row = await db.customSelect('''
SELECT x.*, k.name AS party, k.phone, a.address, w.name AS warehouse, u.display_name AS rep, t.number AS trip,
  v.number AS against_number,
  ifnull((SELECT sum(amount) FROM customer_account_transactions c
    WHERE c.source_type = 'return' AND c.source_id = x.id AND c.type = 'collection'), 0) AS paid,
  EXISTS (SELECT 1 FROM cash_transactions c WHERE c.source_type = 'return' AND c.source_id = x.id
    AND c.cashbox_id = '${Finance.bankBoxId}') AS bank,
  ifnull((SELECT sum(amount) FROM customer_account_transactions c WHERE c.customer_id = x.customer_id AND c.rowid <
    ifnull((SELECT min(rowid) FROM customer_account_transactions f WHERE f.source_type = 'return' AND f.source_id = x.id),
      9223372036854775807)), 0) AS before
FROM returns x JOIN customers k ON k.id = x.customer_id
LEFT JOIN customer_addresses a ON a.customer_id = k.id AND a.is_primary = 1
LEFT JOIN trips t ON t.id = x.trip_id LEFT JOIN warehouses w ON w.id = ifnull(x.warehouse_id, t.warehouse_id)
LEFT JOIN representatives r ON r.id = x.representative_id LEFT JOIN users u ON u.id = r.user_id
LEFT JOIN sales_invoices v ON v.id = x.invoice_id WHERE x.id = ?''', variables: [Variable.withString(id)]).getSingle();
    // One from a phone was entered in base units, at a credit for each line.
    final lines = await db.customSelect('''
SELECT x.product_id, p.sku, p.name_ar AS product, n.id AS unit_id, n.name_ar AS unit, ifnull(x.unit_factor, 1) AS factor,
  sum(x.base_qty) / ifnull(x.unit_factor, 1) AS qty,
  ifnull(x.unit_price, CAST(round(x.credit * 1.0 / x.base_qty) AS INTEGER)) AS price, sum(ifnull(x.discount, 0)) AS discount,
  CASE WHEN x.unit_price IS NULL THEN 0
    ELSE sum(x.credit) - (x.unit_price * (sum(x.base_qty) / x.unit_factor) - sum(x.discount)) END AS tax,
  sum(x.credit) AS total, ifnull(x.approved_condition, x.declared_condition) AS condition, NULL AS batch_no, NULL AS expiry_date
FROM return_items x JOIN products p ON p.id = x.product_id JOIN units n ON n.id = ifnull(x.unit_id, p.base_unit_id)
WHERE x.return_id = ? GROUP BY ifnull(x.line_no, x.id) ORDER BY min(x.rowid)''',
        variables: [Variable.withString(id)]).get();
    return (
      kind: PaperKind.saleReturn,
      id: id,
      number: row.read<String>('number'),
      status: row.read<String>('status'),
      partyId: row.read<String>('customer_id'),
      party: row.read<String>('party'),
      phone: row.read<String?>('phone'),
      address: row.read<String?>('address'),
      warehouseId: row.read<String?>('warehouse_id'),
      warehouse: row.read<String?>('warehouse'),
      representative: row.read<String?>('rep'),
      trip: row.read<String?>('trip'),
      at: row.read<int>('returned_at'),
      note: row.read<String?>('note'),
      against: row.read<String?>('invoice_id'),
      againstNumber: row.read<String?>('against_number'),
      paid: row.read<int>('paid'),
      bank: row.read<int>('bank') == 1,
      before: row.read<int>('before') -
          await owedForGoods(row.read<String>('customer_id'), before: row.read<int?>('posted_at') ?? row.read<int>('returned_at')),
      lines: [for (final r in lines) _line(r)],
    );
  }

  Future<PaperDetail> _openWithSupplier(PaperKind kind, String number) async {
    final paper = await (db.select(db.purchasePapers)..where((p) => p.number.equals(number))).getSingleOrNull();
    final receipt = kind == PaperKind.purchase ? await inventory.receipt(number) : null;
    if (paper == null && receipt == null) throw const RecordException(RecordError.notFound, 'receipt');
    final supplierId = paper?.supplierId ?? receipt!.supplierId;
    final warehouseId = paper?.warehouseId ?? receipt!.warehouseId;
    final supplier = await (db.select(db.suppliers)..where((x) => x.id.equals(supplierId))).getSingle();
    final undone = paper != null
        ? paper.status == 'reversed'
        : (await (db.select(db.inventoryMovements)
                  ..where((m) => m.sourceType.equals('receipt') & m.sourceId.equals(number) & m.type.equals('reversal'))
                  ..limit(1))
                .get())
            .isNotEmpty;
    final paid = await (db.select(db.vouchers)
          ..where((v) => v.supplierId.equals(supplierId) & v.description.equals(number) & v.status.equals('posted')))
        .get();
    // The whole account up to this paper, without what was paid on it at the same moment.
    final own = {for (final v in paid) v.number};
    var before = 0;
    for (final l in (await finance.customerStatement(supplierId)).lines) {
      if (l.number == number || l.at > (paper?.issuedAt ?? receipt!.at)) break;
      if (!own.contains(l.number)) before += l.debit - l.credit;
    }
    final warehouse = await (db.select(db.warehouses)..where((w) => w.id.equals(warehouseId))).getSingle();
    return (
      kind: kind,
      id: number,
      number: number,
      status: undone ? 'reversed' : 'posted',
      partyId: supplierId,
      party: supplier.name,
      phone: supplier.phone,
      address: null,
      warehouseId: warehouseId,
      warehouse: warehouse.name,
      representative: null,
      trip: null,
      at: paper?.issuedAt ?? receipt!.at,
      note: paper?.note,
      against: paper?.against,
      againstNumber: paper?.against,
      paid: paid.fold<int>(0, (sum, v) => sum + v.amount),
      bank: paid.any((v) => v.method != 'cash'),
      before: before,
      lines: paper == null
          ? [for (final l in receipt!.lines) await _received(l.line)]
          : [
              for (final r in await db.customSelect('''
SELECT i.product_id, p.sku, p.name_ar AS product, i.unit_id, n.name_ar AS unit, i.unit_factor AS factor, i.unit_qty AS qty,
  i.price, i.discount, 0 AS tax, i.total, i.condition, i.batch_no, i.expiry_date
FROM purchase_paper_items i JOIN products p ON p.id = i.product_id JOIN units n ON n.id = i.unit_id
WHERE i.number = ? ORDER BY i.line_no''', variables: [Variable.withString(number)]).get())
                _line(r)
            ],
    );
  }

  /// A line of a receipt without a paper, in the unit it reads best in: the base
  /// one, or a larger one when only that gives the cost back to the piaster.
  Future<PaperLine> _received(ReceiptLine line) async {
    final units = await catalog.unitsOf(line.productId);
    final product = await (db.select(db.products)..where((p) => p.id.equals(line.productId))).getSingle();
    var unit = units.first, cost = divideRounded(line.unitCost, 10000);
    if (cost * 10000 != line.unitCost) {
      for (final u in units.skip(1)) {
        final factor = u.unit.factor, whole = divideRounded(line.unitCost * factor, 10000);
        if (line.quantity % factor == 0 && divideRounded(whole * 10000, factor) == line.unitCost) {
          (unit, cost) = (u, whole);
          break;
        }
      }
    }
    return (
      productId: line.productId,
      sku: product.sku,
      product: product.nameAr,
      unitId: unit.kind.id,
      unit: unit.kind.nameAr,
      factor: unit.unit.factor,
      quantity: line.quantity ~/ unit.unit.factor,
      price: cost,
      discount: 0,
      tax: 0,
      total: divideRounded(line.quantity * line.unitCost, 10000),
      condition: Bucket.sellable,
      batchNo: line.batchNo,
      expiryDate: line.expiryDate,
      unitCost: line.unitCost,
    );
  }

  static PaperLine _line(QueryRow r) => (
        productId: r.read<String>('product_id'),
        sku: r.read<String>('sku'),
        product: r.read<String>('product'),
        unitId: r.read<String>('unit_id'),
        unit: r.read<String>('unit'),
        factor: r.read<int>('factor'),
        quantity: r.read<int>('qty'),
        price: r.read<int>('price'),
        discount: r.read<int>('discount'),
        tax: r.read<int>('tax'),
        total: r.read<int>('total'),
        condition: Bucket.values.byName(r.read<String>('condition')),
        batchNo: r.read<String?>('batch_no'),
        expiryDate: r.read<String?>('expiry_date'),
        unitCost: null,
      );

  /// The lines of a sale or a purchase that may still be returned, each with
  /// what is left of it and its share of the discount.
  Future<List<PaperLine>> returnable(PaperDetail paper) async {
    final left = {
      for (final MapEntry(:key, :value) in (paper.kind == PaperKind.sale
              ? await _soldOn(paper.id, null)
              : await _receivedOn(paper.id, null))
          .entries)
        key: value.fold<int>(0, (sum, b) => sum + b.left)
    };
    final lines = <PaperLine>[];
    for (final l in paper.lines) {
      final whole = l.quantity * l.factor, rest = left[l.productId] ?? 0;
      final take = rest < whole ? rest : whole;
      if (take == 0) continue;
      left[l.productId] = rest - take;
      final split = take % l.factor != 0;
      final units = split ? await catalog.unitsOf(l.productId) : null;
      lines.add((
        productId: l.productId,
        sku: l.sku,
        product: l.product,
        unitId: units?.first.kind.id ?? l.unitId,
        unit: units?.first.kind.nameAr ?? l.unit,
        factor: split ? 1 : l.factor,
        quantity: split ? take : take ~/ l.factor,
        price: split ? divideRounded(l.price, l.factor) : l.price,
        discount: l.discount * take ~/ whole,
        tax: 0,
        total: l.total * take ~/ whole,
        condition: Bucket.sellable,
        batchNo: l.batchNo,
        expiryDate: l.expiryDate,
        unitCost: null,
      ));
    }
    return lines;
  }

  /// The price a product was last sold to this customer at, or bought from this
  /// supplier at, and what was taken off that line.
  Future<LastDeal?> lastDeal(
      {required bool buying, required String partyId, required String productId}) async {
    final row = await db.customSelect(
        buying
            ? '''
SELECT n.name_ar AS unit, i.unit_factor AS factor, i.price, i.unit_qty AS qty, i.discount, b.issued_at AS at
FROM purchase_paper_items i JOIN purchase_papers b ON b.number = i.number JOIN units n ON n.id = i.unit_id
WHERE b.kind = 'purchase' AND b.status = 'posted' AND b.supplier_id = ?1 AND i.product_id = ?2
UNION ALL
SELECT n.name_ar, 1, CAST(round(g.cost_u / 10000.0) AS INTEGER), g.qty, 0, g.at
FROM ($supplierGoodsSql) g JOIN products p ON p.id = g.product_id JOIN units n ON n.id = p.base_unit_id
WHERE g.supplier_id = ?1 AND g.product_id = ?2 AND g.number NOT IN (SELECT number FROM purchase_papers)
ORDER BY at DESC LIMIT 1'''
            : '''
SELECT n.name_ar AS unit, i.unit_factor AS factor, i.unit_price AS price, i.unit_qty AS qty, i.discount, v.issued_at AS at
FROM sales_invoice_items i JOIN sales_invoices v ON v.id = i.invoice_id JOIN units n ON n.id = i.unit_id
WHERE v.status = 'posted' AND v.customer_id = ?1 AND i.product_id = ?2 ORDER BY v.issued_at DESC LIMIT 1''',
        variables: [Variable.withString(partyId), Variable.withString(productId)]).getSingleOrNull();
    return row == null
        ? null
        : (
            unit: row.read<String>('unit'),
            factor: row.read<int>('factor'),
            price: row.read<int>('price'),
            quantity: row.read<int>('qty'),
            discount: row.read<int>('discount'),
            at: row.read<int>('at')
          );
  }
}
