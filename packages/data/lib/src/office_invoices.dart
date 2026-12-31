import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'catalog.dart';
import 'desktop_database.dart';
import 'distribution.dart';
import 'finance.dart';
import 'inventory.dart';
import 'parties.dart';
import 'records.dart';
import 'settings.dart';
import 'payment.dart';

/// One line of an invoice made out at the office.
class OfficeLineInput {
  const OfficeLineInput({required this.productUnitId, required this.quantity, this.price, this.discount = 0});
  final String productUnitId;

  /// In this unit, not in base units.
  final int quantity;

  /// Set only to charge something else than the price rules give.
  final int? price;
  final int discount;
}

typedef _Priced = ({
  Product product,
  ProductUnit unit,
  String unitName,
  int quantity,
  int listPrice,
  int unitPrice,
  String source,
  LineAmounts amounts,
});

/// Everything a sold invoice says on paper, whoever sold it.
typedef InvoicePaper = ({
  SalesInvoice invoice,
  Customer customer,
  String? address,
  String? representative,
  String? warehouse,
  String? trip,
  int paid,

  /// What the customer owed (> 0) or was owed (< 0) just before this invoice.
  int before,
  List<({SalesInvoiceItem item, String unit})> items,
});

/// A line of a sold invoice, to be corrected.
typedef SoldLine = ({OfficeLineInput line, String productId, String product, String unit, int taxRateBp});

typedef PreparedDetail = ({PreparedInvoice invoice, Customer customer, String? address, List<PreparedInvoiceItem> items});

/// Invoices made out at the office, of two kinds that share their numbers and
/// prices:
///
/// [sell] sells from a warehouse to any customer, and is final at once.
///
/// [save] prepares one for a representative to take along on a trip. Nothing is
/// posted by it: what the customer takes comes back from the phone as an
/// ordinary sale under the same number, and is approved there.
class OfficeInvoices extends Repository {
  OfficeInvoices(super.db, super.audit, {required this.distribution, required this.finance, super.clock});
  final Distribution distribution;
  final Finance finance;
  Inventory get inventory => distribution.inventory;
  Catalog get catalog => inventory.catalog;

  static const prepared = 'prepared', delivered = 'delivered', cancelled = 'cancelled';

  Future<Price?> priceOf(String productUnitId, {required String customerId, required int quantity}) async {
    final rows = await db.customSelect(
        'SELECT kind, NULL AS customer_id, amount, min_qty FROM product_prices '
        'WHERE product_unit_id = ?1 AND valid_from <= ?2 AND (valid_to IS NULL OR valid_to > ?2) '
        "UNION ALL SELECT 'customer', customer_id, amount, 1 FROM customer_prices "
        'WHERE product_unit_id = ?1 AND valid_from <= ?2 AND (valid_to IS NULL OR valid_to > ?2)',
        variables: [Variable(productUnitId), Variable(now)]).get();
    return resolvePrice([
      for (final r in rows)
        (
          kind: r.read<String>('kind'),
          customerId: r.read<String?>('customer_id'),
          amount: r.read<int>('amount'),
          minQuantity: r.read<int>('min_qty'),
        )
    ], customerId: customerId, quantity: quantity);
  }

  /// The customer to invoice. A supplier sold to for the first time becomes one.
  Future<Customer> _customer(Actor actor, String id) async {
    final known = await (db.select(db.customers)..where((c) => c.id.equals(id))).getSingleOrNull();
    if (known == null) await asCustomer(actor, id);
    final customer = await (db.select(db.customers)..where((c) => c.id.equals(id))).getSingle();
    if (customer.status != 'active') throw const RecordException(RecordError.invalid, 'customer');
    return customer;
  }

  /// Applies the price rules and the minimum price. The office is not held to a
  /// representative's discount limit.
  Future<List<_Priced>> _price(String customerId, List<OfficeLineInput> lines) async {
    if (lines.isEmpty) throw const RecordException(RecordError.required, 'lines');
    final priced = <_Priced>[];
    for (final line in lines) {
      Repository.atLeast(line.quantity, 1, 'quantity');
      final row = await (db.select(db.productUnits).join([
        innerJoin(db.products, db.products.id.equalsExp(db.productUnits.productId)),
        innerJoin(db.units, db.units.id.equalsExp(db.productUnits.unitId)),
      ])
            ..where(db.productUnits.id.equals(line.productUnitId)))
          .getSingle();
      final unit = row.readTable(db.productUnits), product = row.readTable(db.products);
      if (product.status != 'active' || unit.archivedAt != null) {
        throw const RecordException(RecordError.invalid, 'product');
      }
      final price = await priceOf(unit.id, customerId: customerId, quantity: line.quantity);
      final unitPrice = line.price ?? price?.amount ?? (throw const RecordException(RecordError.required, 'price'));
      final gross = unitPrice * line.quantity;
      if (unitPrice < 0 ||
          line.discount < 0 ||
          line.discount > gross ||
          gross - line.discount < (price?.minimum ?? 0) * line.quantity) {
        throw const RecordException(RecordError.invalid, 'minimum');
      }
      priced.add((
        product: product,
        unit: unit,
        unitName: row.readTable(db.units).nameAr,
        quantity: line.quantity,
        listPrice: price?.list ?? unitPrice,
        unitPrice: unitPrice,
        source: unitPrice == price?.amount ? price!.source : 'override',
        amounts: LineAmounts.of(
            unitPrice: unitPrice, quantity: line.quantity, discount: line.discount, taxRateBp: product.taxRateBp),
      ));
    }
    return priced;
  }

  // ---------------------------------------------------------------- Sold here

  /// Sells from a warehouse: the goods leave it, the rest of what is not [paid]
  /// goes on the customer's account, and the cash into the main box or, with a
  /// [reference], the bank. [paid] null is the whole of it. [issuedAt] is when
  /// it was sold, if not now.
  Future<String> sell(Actor actor,
          {required String warehouseId,
          required String customerId,
          required List<OfficeLineInput> lines,
          required int? paid,
          String method = 'cash',
          String? reference,
          String? note,
          int? issuedAt}) =>
      change(actor, Permission.salesManage, () async {
        await _customer(actor, customerId);
        if (!paymentMethods.contains(method)) throw const RecordException(RecordError.invalid, 'method');
        if (method != 'cash' && paid != 0) Repository.need(reference, 'reference');
        final id = newId('invoice'), number = await nextNumber('invoice', 'INV');
        final items = <SalesInvoiceItemsCompanion>[];
        final amounts = <LineAmounts>[];
        final priced = await _price(customerId, lines);
        // Moved first: the ledger refuses what the warehouse does not have.
        for (final l in priced) {
          // Whole units from each batch, earliest expiry first.
          var left = l.quantity, discountLeft = l.amounts.discount;
          final batches = await inventory.available(warehouseId, l.product.id);
          for (final batch in batches) {
            final take = (batch.available ~/ l.unit.factor).clamp(0, left);
            if (take == 0) continue;
            left -= take;
            final discount = left == 0 ? discountLeft : l.amounts.discount * take ~/ l.quantity;
            discountLeft -= discount;
            final part = LineAmounts.of(
                unitPrice: l.unitPrice, quantity: take, discount: discount, taxRateBp: l.product.taxRateBp);
            amounts.add(part);
            final base = toBaseQuantity(take, l.unit.factor);
            items.add(SalesInvoiceItemsCompanion.insert(
                id: newId(),
                invoiceId: id,
                lineNo: items.length + 1,
                productId: l.product.id,
                batchId: batch.batchId,
                productNameSnapshot: l.product.nameAr,
                unitId: l.unit.unitId,
                unitFactor: l.unit.factor,
                unitQty: take,
                baseQty: base,
                listPrice: l.listPrice,
                unitPrice: l.unitPrice,
                priceSource: l.source,
                discount: Value(discount),
                taxRateBp: l.product.taxRateBp,
                tax: part.tax,
                lineTotal: part.total));
            await inventory.post(actor,
                type: 'sale_delivery',
                productId: l.product.id,
                batchId: batch.batchId,
                quantity: base,
                from: warehousePlace(warehouseId),
                to: customerPlace(customerId),
                sourceType: 'invoice',
                sourceId: number);
            if (left == 0) break;
          }
          if (left > 0) {
            final pieces = (await inventory.available(warehouseId, l.product.id)).fold<int>(0, (s, b) => s + b.available);
            throw RecordException(RecordError.insufficientStock,
                pieces >= toBaseQuantity(left, l.unit.factor) ? 'whole_units' : null);
          }
        }
        final totals = InvoiceTotals(amounts);
        final received = paid ?? totals.total;
        if (received < 0 || received > totals.total) throw const RecordException(RecordError.invalid, 'paid');
        final credit = totals.total - received;
        await db.into(db.salesInvoices).insert(SalesInvoicesCompanion.insert(
            id: id,
            number: number,
            customerId: customerId,
            warehouseId: Value(warehouseId),
            paymentTerms: credit == 0 ? 'cash' : (received == 0 ? 'credit' : 'partial'),
            status: 'posted',
            deliveryStatus: 'delivered',
            subtotal: totals.subtotal,
            discountTotal: totals.discount,
            taxTotal: totals.tax,
            total: totals.total,
            issuedAt: issuedAt ?? now,
            postedAt: Value(now),
            note: Value(Repository.optional(note))));
        for (final item in items) {
          await db.into(db.salesInvoiceItems).insert(item);
        }
        await finance.customerEntry(actor, customerId, totals.total,
            type: 'invoice', sourceType: 'invoice', sourceId: id);
        await finance.customerEntry(actor, customerId, -received,
            type: 'collection', sourceType: 'invoice', sourceId: id);
        await finance.cash(actor, method == 'cash' ? await finance.mainBox() : await finance.bankBox(), received,
            voucher: 'receipt', number: number, sourceType: 'invoice', sourceId: id);
        await log(actor, 'invoice.sold', 'invoice', id,
            {'total': totals.total, if (Repository.optional(reference) != null) 'reference': Repository.optional(reference)});
        return id;
      });

  /// Receives goods from a supplier and, when something is [paid] at once, pays
  /// them: the whole of it when null. Returns the receipt's number.
  Future<String> buy(Actor actor,
          {required String warehouseId,
          required String supplierId,
          required List<ReceiptLine> lines,
          int? paid = 0,
          String method = 'cash',
          String? reference,
          int? at}) =>
      change(actor, Permission.purchasesManage, () async {
        final number = await inventory.receive(actor,
            warehouseId: warehouseId, supplierId: supplierId, lines: lines, at: at);
        final total = lines.fold<int>(0, (sum, l) => sum + divideRounded(l.quantity * l.unitCost, 10000));
        final amount = paid ?? total;
        if (amount < 0 || amount > total) throw const RecordException(RecordError.invalid, 'paid');
        if (amount > 0) {
          await finance.voucher(actor, VoucherKind.supplierOut,
              forId: supplierId, amount: amount, method: method, reference: reference, description: number, at: at);
        }
        return number;
      });

  /// Corrects an invoice of [sell]: a new one takes its place, on the day of the
  /// old one, whose goods and money go back first. Returns the new one's id.
  Future<String> replace(Actor actor, String invoiceId,
          {required String warehouseId,
          required String customerId,
          required List<OfficeLineInput> lines,
          required int? paid,
          String method = 'cash',
          String? reference,
          String? note}) =>
      change(actor, Permission.salesManage, () async {
        final old = await (db.select(db.salesInvoices)..where((v) => v.id.equals(invoiceId))).getSingle();
        final boxes = {
          for (final t in await (db.select(db.cashTransactions)
                ..where((t) => t.sourceType.equals('invoice') & t.sourceId.equals(invoiceId)))
              .get())
            t.cashboxId
        };
        await _undo(actor, invoiceId, 'تعديل', replaced: true);
        final fresh = await sell(actor,
            warehouseId: warehouseId,
            customerId: customerId,
            lines: lines,
            paid: paid,
            method: method,
            reference: reference,
            note: note,
            issuedAt: old.issuedAt);
        // What the old one had put in may have been spent since.
        for (final box in boxes) {
          if (await finance.balance(box) < 0) throw const RecordException(RecordError.invalid, 'balance');
        }
        return fresh;
      });

  /// The lines of a sold invoice as they were entered, for correcting it. What
  /// was drawn from several batches is one line again. A unit the product has no
  /// longer, or that has another size now, is given in one of the same size, or
  /// in the base unit for the same money.
  Future<List<SoldLine>> soldLines(String invoiceId) async {
    final lines = <SoldLine>[];
    for (final r in await db.customSelect('''
SELECT i.product_id, i.unit_id, i.unit_factor, i.product_name_snapshot AS product, i.unit_price, i.tax_rate_bp,
  sum(i.unit_qty) AS qty, sum(i.discount) AS discount, min(i.line_no) AS place
FROM sales_invoice_items i WHERE i.invoice_id = ?
GROUP BY i.product_id, i.unit_id, i.unit_factor, i.unit_price ORDER BY place''',
        variables: [Variable.withString(invoiceId)]).get()) {
      final units = await catalog.unitsOf(r.read<String>('product_id'));
      final factor = r.read<int>('unit_factor');
      final same = units.where((u) => u.unit.factor == factor);
      final unit =
          same.where((u) => u.kind.id == r.read<String>('unit_id')).firstOrNull ?? same.firstOrNull ?? units.first;
      var quantity = r.read<int>('qty'), price = r.read<int>('unit_price'), discount = r.read<int>('discount');
      if (unit.unit.factor != factor) {
        // Rounded up, and the discount takes the difference: the total stays.
        final net = price * quantity - discount;
        price = (price + factor - 1) ~/ factor;
        quantity *= factor;
        discount = price * quantity - net;
      }
      lines.add((
        line: OfficeLineInput(productUnitId: unit.unit.id, quantity: quantity, price: price, discount: discount),
        productId: r.read<String>('product_id'),
        product: r.read<String>('product'),
        unit: unit.kind.nameAr,
        taxRateBp: r.read<int>('tax_rate_bp'),
      ));
    }
    return lines;
  }

  /// Whether what was paid on it went to the bank and not into the cashbox.
  Future<bool> paidIntoBank(String invoiceId) async => (await (db.select(db.cashTransactions)
            ..where((t) =>
                t.sourceType.equals('invoice') &
                t.sourceId.equals(invoiceId) &
                t.cashboxId.equals(Finance.bankBoxId)))
          .get())
      .isNotEmpty;

  /// Undoes an invoice of [sell] as if it had not been: the goods return to
  /// their warehouse and what was paid leaves the box it went into.
  Future<void> undo(Actor actor, String invoiceId, String reason) => _undo(actor, invoiceId, reason);

  Future<void> _undo(Actor actor, String invoiceId, String reason, {bool replaced = false}) =>
      change(actor, Permission.salesManage, () async {
        final why = Repository.need(reason, 'reason');
        final invoice = await (db.select(db.salesInvoices)..where((v) => v.id.equals(invoiceId))).getSingle();
        if (invoice.status != 'posted' || invoice.representativeId != null) {
          throw const RecordException(RecordError.inUse, 'invoice');
        }
        await finance.notReturned(invoiceId);
        final received = await (db.select(db.cashTransactions)
              ..where((t) => t.sourceType.equals('invoice') & t.sourceId.equals(invoiceId)))
            .get();
        for (final entry in received) {
          if (!replaced && await finance.balance(entry.cashboxId) < entry.amount) {
            throw const RecordException(RecordError.invalid, 'balance');
          }
          await finance.cash(actor, entry.cashboxId, -entry.amount,
              voucher: 'reversal', number: invoice.number, sourceType: 'invoice', sourceId: invoiceId);
        }
        final paid = received.fold(0, (s, e) => s + e.amount);
        await finance.customerEntry(actor, invoice.customerId, paid - invoice.total,
            type: 'reversal', sourceType: 'invoice', sourceId: invoiceId);
        for (final item in await (db.select(db.salesInvoiceItems)..where((i) => i.invoiceId.equals(invoiceId))).get()) {
          await inventory.post(actor,
              type: 'sale_recovery',
              productId: item.productId,
              batchId: item.batchId,
              quantity: item.baseQty,
              from: customerPlace(invoice.customerId),
              to: warehousePlace(invoice.warehouseId!),
              sourceType: 'invoice',
              sourceId: invoice.number);
        }
        await (db.update(db.salesInvoices)..where((v) => v.id.equals(invoiceId)))
            .write(const SalesInvoicesCompanion(status: Value('reversed'), deliveryStatus: Value('recovered')));
        await log(actor, 'invoice.reversed', 'invoice', invoiceId, {'reason': why});
      });

  Future<InvoicePaper> paper(String invoiceId) async {
    final row = await (db.select(db.salesInvoices).join([
      innerJoin(db.customers, db.customers.id.equalsExp(db.salesInvoices.customerId)),
      leftOuterJoin(db.customerAddresses,
          db.customerAddresses.customerId.equalsExp(db.customers.id) & db.customerAddresses.isPrimary.equals(1)),
      leftOuterJoin(db.trips, db.trips.id.equalsExp(db.salesInvoices.tripId)),
      leftOuterJoin(db.warehouses, db.warehouses.id.equalsExp(coalesce([db.salesInvoices.warehouseId, db.trips.warehouseId]))),
      leftOuterJoin(db.representatives, db.representatives.id.equalsExp(db.salesInvoices.representativeId)),
      leftOuterJoin(db.users, db.users.id.equalsExp(db.representatives.userId)),
    ])
          ..where(db.salesInvoices.id.equals(invoiceId)))
        .getSingle();
    final items = await (db.select(db.salesInvoiceItems).join(
            [innerJoin(db.units, db.units.id.equalsExp(db.salesInvoiceItems.unitId))])
          ..where(db.salesInvoiceItems.invoiceId.equals(invoiceId))
          ..orderBy([OrderingTerm.asc(db.salesInvoiceItems.lineNo)]))
        .get();
    final paid = await (db.select(db.customerAccountTransactions)
          ..where((t) =>
              t.sourceType.equals('invoice') & t.sourceId.equals(invoiceId) & t.type.equals('collection')))
        .get();
    final invoice = row.readTable(db.salesInvoices), customerId = invoice.customerId;
    // Entries are only ever added, so what came before this invoice is what has an earlier row.
    final earlier = (await db.customSelect(
            'SELECT ifnull(sum(amount), 0) AS n FROM customer_account_transactions WHERE customer_id = ?1 '
            "AND rowid < ifnull((SELECT min(rowid) FROM customer_account_transactions WHERE source_type = 'invoice' AND source_id = ?2), 9223372036854775807)",
            variables: [Variable<String>(customerId), Variable<String>(invoiceId)]).getSingle())
        .read<int>('n');
    return (
      invoice: invoice,
      before: earlier - await owedForGoods(customerId, before: invoice.postedAt ?? invoice.issuedAt),
      customer: row.readTable(db.customers),
      address: row.readTableOrNull(db.customerAddresses)?.address,
      representative: row.readTableOrNull(db.users)?.displayName,
      warehouse: row.readTableOrNull(db.warehouses)?.name,
      trip: row.readTableOrNull(db.trips)?.number,
      paid: -paid.fold<int>(0, (s, t) => s + t.amount),
      items: [for (final i in items) (item: i.readTable(db.salesInvoiceItems), unit: i.readTable(db.units).nameAr)],
    );
  }

  // ---------------------------------------------------------------- The paper

  Future<void> savePaperHead(Actor actor, PaperHead head) => change(actor, Permission.settingsManage, () async {
        final settings = AppSettings(db);
        final business = Repository.need(head.business, 'business');
        for (final (key, value) in [
          (AppSettings.businessNameKey, business),
          (AppSettings.paperLineKey, head.line.trim()),
          (AppSettings.logoKey, head.logo),
          (AppSettings.paperWarehouseKey, head.warehouse ? '1' : '0'),
        ]) {
          await settings.write(key, value);
        }
        await log(actor, 'paper.changed', 'settings', 'paper', {'business': business});
      });

  // ---------------------------------------------------------------- Prepared for a trip

  /// Makes out an invoice, or changes the one with [id] while it has not been
  /// delivered. With [addToLoad] its goods join the load being prepared.
  Future<String> save(Actor actor,
          {required String tripId,
          required String customerId,
          required List<OfficeLineInput> lines,
          String? note,
          bool addToLoad = true,
          String? id}) =>
      change(actor, Permission.tripsManage, () async {
        final trip = await (db.select(db.trips)..where((t) => t.id.equals(tripId))).getSingle();
        if (!const {TripStatus.planned, TripStatus.loading, TripStatus.inProgress}
            .contains(TripStatus.parse(trip.status))) {
          throw const RecordException(RecordError.inUse, 'trip');
        }
        await _customer(actor, customerId);
        final old = id == null ? null : await _open(id);
        if (old != null && old.tripId != tripId) throw const RecordException(RecordError.invalid, 'trip');

        final invoiceId = id ?? newId('prepared');
        final priced = await _price(customerId, lines);
        final goods = <String, int>{};
        for (final l in priced) {
          goods[l.product.id] = (goods[l.product.id] ?? 0) + toBaseQuantity(l.quantity, l.unit.factor);
        }

        final orderId = await _adjustLoad(actor, tripId, before: old, after: addToLoad ? goods : const {});
        final totals = InvoiceTotals(priced.map((l) => l.amounts));
        final row = PreparedInvoicesCompanion(
            id: Value(invoiceId),
            number: Value(old?.number ?? await nextNumber('invoice', 'INV')),
            tripId: Value(tripId),
            customerId: Value(customerId),
            status: const Value(prepared),
            dispatchOrderId: Value(orderId),
            subtotal: Value(totals.subtotal),
            discountTotal: Value(totals.discount),
            taxTotal: Value(totals.tax),
            total: Value(totals.total),
            note: Value(Repository.optional(note)),
            createdBy: Value(old?.createdBy ?? actor.userId),
            createdAt: Value(old?.createdAt ?? now),
            updatedAt: Value(now));
        if (old == null) {
          await db.into(db.preparedInvoices).insert(row);
        } else {
          await (db.delete(db.preparedInvoiceItems)..where((i) => i.preparedId.equals(invoiceId))).go();
          await (db.update(db.preparedInvoices)..where((v) => v.id.equals(invoiceId))).write(row);
        }
        for (final (i, l) in priced.indexed) {
          await db.into(db.preparedInvoiceItems).insert(PreparedInvoiceItemsCompanion.insert(
              id: newId(),
              preparedId: invoiceId,
              lineNo: i + 1,
              productId: l.product.id,
              productUnitId: l.unit.id,
              productNameSnapshot: l.product.nameAr,
              unitNameSnapshot: l.unitName,
              unitFactor: l.unit.factor,
              unitQty: l.quantity,
              listPrice: l.listPrice,
              unitPrice: l.unitPrice,
              priceSource: l.source,
              discount: l.amounts.discount,
              taxRateBp: l.product.taxRateBp,
              tax: l.amounts.tax,
              lineTotal: l.amounts.total));
        }

        // Whoever gets an invoice is on the round, after those already there.
        await db.customStatement(
            'INSERT OR IGNORE INTO trip_customers (trip_id, customer_id, visit_order) '
            'VALUES (?1, ?2, 1 + (SELECT ifnull(max(visit_order), 0) FROM trip_customers WHERE trip_id = ?1))',
            [tripId, customerId]);
        await log(actor, old == null ? 'invoice.prepared' : 'invoice.prepared_changed', 'prepared_invoice', invoiceId,
            {'total': totals.total});
        return invoiceId;
      });

  /// Its goods come off the load again if they have not left the warehouse;
  /// otherwise they stay with the representative.
  Future<void> cancel(Actor actor, String id) => change(actor, Permission.tripsManage, () async {
        final old = await _open(id);
        final trip = await (db.select(db.trips)..where((t) => t.id.equals(old.tripId))).getSingle();
        if (TripStatus.parse(trip.status) != TripStatus.cancelled) {
          await _adjustLoad(actor, old.tripId, before: old, after: const {});
        }
        await (db.update(db.preparedInvoices)..where((v) => v.id.equals(id)))
            .write(PreparedInvoicesCompanion(status: const Value(cancelled), updatedAt: Value(now)));
        await log(actor, 'invoice.prepared_cancelled', 'prepared_invoice', id);
      });

  Future<PreparedInvoice> _open(String id) async {
    final invoice = await (db.select(db.preparedInvoices)..where((v) => v.id.equals(id))).getSingle();
    if (invoice.status != prepared) throw const RecordException(RecordError.inUse, 'decided');
    return invoice;
  }

  /// Takes what [before] had put on the open load off it and puts [after] on.
  /// Answers the load the goods are on now.
  Future<String?> _adjustLoad(Actor actor, String tripId,
      {PreparedInvoice? before, required Map<String, int> after}) async {
    final order = await distribution.openOrder(tripId);
    final difference = {...after};
    if (before != null && order != null && before.dispatchOrderId == order.id) {
      for (final item in await itemsOf(before.id)) {
        difference[item.productId] = (difference[item.productId] ?? 0) - item.unitQty * item.unitFactor;
      }
    } else if (before?.dispatchOrderId != null) {
      // Those goods left already; only what is asked for beyond them is new.
      for (final item in await itemsOf(before!.id)) {
        final more = (difference[item.productId] ?? 0) - item.unitQty * item.unitFactor;
        difference[item.productId] = more > 0 ? more : 0;
      }
    }
    final requested = {
      if (order != null)
        for (final line in await distribution.lines(order.id)) line.productId: line.requested
    };
    for (final MapEntry(key: product, value: by) in difference.entries) {
      if (by == 0) continue;
      final held = requested[product] ?? 0;
      final next = held + by;
      if (next == held) continue;
      await distribution.requestLoad(actor, tripId: tripId, productId: product, quantity: next < 0 ? 0 : next);
    }
    if (after.isEmpty) return null;
    return (await distribution.openOrder(tripId))?.id ?? before?.dispatchOrderId;
  }

  Future<List<PreparedInvoiceItem>> itemsOf(String id) => (db.select(db.preparedInvoiceItems)
        ..where((i) => i.preparedId.equals(id))
        ..orderBy([(i) => OrderingTerm.asc(i.lineNo)]))
      .get();

  /// In visit order.
  Future<List<PreparedDetail>> ofTrip(String tripId) async {
    final rows = await (db.select(db.preparedInvoices).join([
      innerJoin(db.customers, db.customers.id.equalsExp(db.preparedInvoices.customerId)),
      leftOuterJoin(db.customerAddresses,
          db.customerAddresses.customerId.equalsExp(db.customers.id) & db.customerAddresses.isPrimary.equals(1)),
      leftOuterJoin(db.tripCustomers,
          db.tripCustomers.customerId.equalsExp(db.customers.id) & db.tripCustomers.tripId.equals(tripId)),
    ])
          ..where(db.preparedInvoices.tripId.equals(tripId))
          ..orderBy([
            OrderingTerm.asc(db.tripCustomers.visitOrder),
            OrderingTerm.asc(db.preparedInvoices.number),
          ]))
        .get();
    return [
      for (final row in rows)
        (
          invoice: row.readTable(db.preparedInvoices),
          customer: row.readTable(db.customers),
          address: row.readTableOrNull(db.customerAddresses)?.address,
          items: await itemsOf(row.readTable(db.preparedInvoices).id),
        )
    ];
  }
}
