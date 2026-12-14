/// The Approval Center. The submitted operation is never changed; a decision
/// writes its own records beside it.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'desktop_database.dart';
import 'finance.dart';
import 'inbox.dart';
import 'inventory.dart';
import 'records.dart';

/// Things the approver should look at. Nothing is changed because of them.
enum Warning {
  priceDiffers,
  discountAboveLimit,
  creditLimitExceeded,
  creditNotAllowed,
  totalsDoNotAdd,
  noAttachment,
  attachmentsMissing,
  moreThanOwed,

  /// Not what the office had prepared for this customer.
  differsFromPrepared,
  conflict,
}

typedef ApprovalItem = ({
  IncomingOperation incoming,
  String? customer,
  Map<String, String> productNames,
  List<Warning> warnings,
  String? trip,

  /// Numbers of the invoice and of other waiting operations of this customer.
  List<String> related,

  /// What was asked, answered and noted, oldest first.
  List<({String action, String reason})> history,
});

typedef ExceptionInvoice = ({SalesInvoice invoice, String customer, String representative});

enum ExceptionResolution { recover, chargeRepresentative, writeOff }

/// Writes who decided what, and moves the operation to [state]. The caller has
/// checked the permission and holds the transaction.
Future<void> recordDecision(
    Repository by, Actor actor, SyncOperation op, String state, String action,
    [String? reason]) async {
  final db = by.db;
  final request =
      await (db.select(db.approvalRequests)..where((r) => r.opId.equals(op.opId))).getSingleOrNull();
  final requestId = request?.id ?? by.newId();
  final status = switch (state) {
    'approved' || 'rejected' || 'clarification' || 'flagged' => state,
    _ => 'open',
  };
  final decided = state == 'approved' || state == 'rejected';
  await db.into(db.approvalRequests).insertOnConflictUpdate(ApprovalRequestsCompanion.insert(
      id: requestId,
      opId: Value(op.opId),
      subjectType: op.type,
      subjectId: op.opId,
      status: status,
      createdAt: request?.createdAt ?? by.now,
      decidedAt: Value(decided ? by.now : null)));
  await db.into(db.approvalActions).insert(ApprovalActionsCompanion.insert(
      id: by.newId(),
      requestId: requestId,
      action: action,
      reason: Value(reason),
      userId: actor.userId,
      actedAt: by.now));
  await (db.update(db.syncOperations)..where((o) => o.opId.equals(op.opId)))
      .write(SyncOperationsCompanion(state: Value(state), stateChangedAt: Value(by.now)));
  await by.log(actor, 'approval.$action', 'operation', op.opId, reason == null ? null : {'reason': reason});
}

class Approvals extends Repository {
  Approvals(super.db, super.audit,
      {required this.inbox, required this.inventory, required this.finance, super.clock});

  final Inbox inbox;
  final Inventory inventory;
  final Finance finance;

  static const needsDecision = {
    'sales_invoice',
    'collection',
    'customer_return',
    'expense',
    'customer_request',
    'settlement'
  };
  static const _open = {'received', 'under_review', 'clarification', 'flagged', 'conflict'};

  Future<List<ApprovalItem>> queue() async {
    final items = <ApprovalItem>[];
    final names = {for (final p in await db.select(db.products).get()) p.id: p.nameAr};
    final customers = {for (final c in await db.select(db.customers).get()) c.id: c.name};
    final trips = {for (final x in await db.select(db.trips).get()) x.id: x.number};
    String? customerOf(IncomingOperation op) =>
        (op.payload['customerId'] ?? op.payload['customer_id']) as String?;
    final all = await inbox.incoming(limit: 1000);
    final waiting = [
      for (final op in all)
        if (needsDecision.contains(op.operation.type) && _open.contains(op.operation.state)) op
    ];
    for (final op in waiting) {
      final customerId = customerOf(op);
      final invoice = op.payload['invoice_ref'];
      items.add((
        incoming: op,
        customer: customers[customerId],
        productNames: names,
        warnings: await _warnings(op, customerId),
        trip: trips[op.operation.tripId],
        related: [
          for (final other in all)
            if (other != op &&
                other.payload['number'] is String &&
                ((invoice != null && other.payload['id'] == invoice) ||
                    other.payload['invoice_ref'] != null && other.payload['invoice_ref'] == op.payload['id'] ||
                    customerId != null && customerOf(other) == customerId && waiting.contains(other)))
              other.payload['number']! as String
        ],
        history: await _history(op.operation.opId),
      ));
    }
    return items.reversed.toList();
  }

  Future<List<({String action, String reason})>> _history(String opId) async => [
        for (final row in await db.customSelect(
            'SELECT a."action" AS action, a.reason FROM approval_actions a '
            'JOIN approval_requests r ON r.id = a.request_id '
            'WHERE r.op_id = ? AND a.reason IS NOT NULL ORDER BY a.acted_at, a.id',
            variables: [Variable.withString(opId)]).get())
          (action: row.read<String>('action'), reason: row.read<String>('reason'))
      ];

  Future<List<Warning>> _warnings(IncomingOperation op, String? customerId) async {
    final found = <Warning>{};
    if (op.operation.state == 'conflict') found.add(Warning.conflict);
    if (op.attachmentsComplete < op.attachments) found.add(Warning.attachmentsMissing);
    final payload = op.payload;
    final rep = await (db.select(db.representatives)
          ..where((r) => r.id.equals(op.operation.representativeId)))
        .getSingle();
    switch (op.operation.type) {
      case 'sales_invoice':
        final invoice = _Invoice.tryRead(payload);
        if (invoice == null) return [...found, Warning.totalsDoNotAdd];
        final office = await _preparedFor(op.operation.opId);
        if (office != null && !_asPrepared(invoice, office)) found.add(Warning.differsFromPrepared);
        for (final item in invoice.items) {
          // The office set this price and discount itself.
          if (office != null &&
              office.any((o) =>
                  o.productId == item.productId &&
                  o.unitFactor == item.factor &&
                  o.unitPrice == item.unitPrice &&
                  // Splitting across batches rounds each part by less than one.
                  (item.discount - 1) * o.unitQty <= o.discount * item.quantity)) {
            continue;
          }
          if (item.discount * 10000 > item.unitPrice * item.quantity * rep.maxDiscountBp) {
            found.add(Warning.discountAboveLimit);
          }
          final current = await (db.select(db.productPrices)
                ..where((p) =>
                    p.productUnitId.isInQuery(db.selectOnly(db.productUnits)
                      ..addColumns([db.productUnits.id])
                      ..where(db.productUnits.productId.equals(item.productId) &
                          db.productUnits.unitId.equals(item.unitId))) &
                    p.kind.equals('sale') &
                    p.validTo.isNull()))
              .get();
          if (current.isNotEmpty && !current.any((p) => p.amount == item.unitPrice)) {
            found.add(Warning.priceDiffers);
          }
        }
        final credit = invoice.total - invoice.paid;
        if (credit > 0) {
          final customer =
              await (db.select(db.customers)..where((c) => c.id.equals(customerId!))).getSingleOrNull();
          if (rep.maySellOnCredit != 1) found.add(Warning.creditNotAllowed);
          if (customer != null && await finance.customerBalance(customer.id) + credit > customer.creditLimit) {
            found.add(Warning.creditLimitExceeded);
          }
        }
      case 'collection':
        if (customerId != null) {
          if ((payload['amount'] as int? ?? 0) > await finance.customerBalance(customerId)) {
            found.add(Warning.moreThanOwed);
          }
        }
      case 'expense':
        if (op.attachments == 0) found.add(Warning.noAttachment);
    }
    return found.toList();
  }

  Future<List<PreparedInvoiceItem>?> _preparedFor(String opId) async {
    final items = await (db.select(db.preparedInvoiceItems).join([
      innerJoin(db.preparedInvoices, db.preparedInvoices.id.equalsExp(db.preparedInvoiceItems.preparedId),
          useColumns: false)
    ])
          ..where(db.preparedInvoices.opId.equals(opId)))
        .get();
    return items.isEmpty ? null : [for (final row in items) row.readTable(db.preparedInvoiceItems)];
  }

  static bool _asPrepared(_Invoice invoice, List<PreparedInvoiceItem> office) {
    final pieces = <(String, int), int>{};
    for (final item in office) {
      final key = (item.productId, item.unitFactor);
      pieces[key] = (pieces[key] ?? 0) + item.unitQty;
    }
    for (final item in invoice.items) {
      final key = (item.productId, item.factor);
      pieces[key] = (pieces[key] ?? 0) - item.quantity;
    }
    return pieces.values.every((left) => left == 0);
  }

  // ---------------------------------------------------------------- Decisions

  Future<SyncOperation> _operation(String opId) async {
    final op = await (db.select(db.syncOperations)..where((o) => o.opId.equals(opId))).getSingle();
    if (!needsDecision.contains(op.type) || !_open.contains(op.state)) {
      throw const RecordException(RecordError.inUse, 'decided');
    }
    return op;
  }

  /// Posts the money and, for returns, puts the goods where the inspection
  /// says. [conditions] maps a returned line id to its approved condition.
  Future<void> approve(Actor actor, String opId, {Map<String, String> conditions = const {}}) =>
      change(actor, Permission.approvalsDecide, () async {
        final op = await _operation(opId);
        // Flagged and unexplained items go back to review first.
        if (op.state != 'received' && op.state != 'under_review') {
          throw RecordException(RecordError.inUse, op.state);
        }
        final payload = jsonDecode(op.payload) as Map<String, Object?>;
        switch (op.type) {
          case 'sales_invoice':
            await _postInvoice(actor, op, payload);
          case 'collection':
            await _postCollection(actor, op, payload);
          case 'customer_return':
            await _postReturn(actor, op, payload, conditions);
          case 'expense':
            await _postExpense(actor, op, payload);
          case 'customer_request':
            await _setCustomer(payload, 'active');
          case 'settlement':
            // Decided by settling the trip, where the goods and cash are counted.
            throw const RecordException(RecordError.inUse, 'use_settlement');
        }
        await recordDecision(this, actor, op, 'approved', 'approve');
      });

  Future<void> reject(Actor actor, String opId, String reason) =>
      change(actor, Permission.approvalsDecide, () async {
        final why = Repository.need(reason, 'reason');
        final op = await _operation(opId);
        final payload = jsonDecode(op.payload) as Map<String, Object?>;
        if (op.type == 'customer_request') await _setCustomer(payload, 'blocked');
        // The goods of a rejected invoice are still with the customer: it stays
        // on the exceptions list until somebody accounts for them.
        final invoice = op.type == 'sales_invoice' ? _Invoice.tryRead(payload) : null;
        if (invoice != null && op.state != 'conflict') {
          await _insertInvoice(op, invoice, status: 'rejected', delivery: 'exception');
        }
        await recordDecision(this, actor, op, 'rejected', 'reject', why);
      });

  /// Sets an operation aside to ask the representative, or to investigate.
  Future<void> hold(Actor actor, String opId, {required bool flag, String? reason}) =>
      change(actor, Permission.approvalsDecide, () async {
        final op = await _operation(opId);
        if (op.state == 'conflict') throw const RecordException(RecordError.inUse, 'conflict');
        await recordDecision(this, actor, op, flag ? 'flagged' : 'clarification', flag ? 'flag' : 'request_clarification',
            Repository.need(reason, 'reason'));
      });

  Future<void> release(Actor actor, String opId) => change(actor, Permission.approvalsDecide, () async {
        final op = await _operation(opId);
        if (op.state != 'flagged' && op.state != 'clarification') {
          throw RecordException(RecordError.inUse, op.state);
        }
        await recordDecision(this, actor, op, 'under_review', op.state == 'flagged' ? 'unflag' : 'clarify');
      });

  /// Returns what still prevents it, or null once the goods are recorded.
  Future<String?> retryConflict(Actor actor, String opId) => change(actor, Permission.approvalsDecide, () async {
        final problem = await inbox.reapply(opId);
        if (problem == null) await log(actor, 'approval.conflict_resolved', 'operation', opId);
        return problem;
      });

  Future<void> _setCustomer(Map<String, Object?> payload, String status) async {
    final id = payload['id'] as String?;
    if (id == null) return;
    await (db.update(db.customers)..where((c) => c.id.equals(id) & c.status.equals('pending_approval')))
        .write(CustomersCompanion(status: Value(status), updatedAt: Value(now)));
  }

  // ---------------------------------------------------------------- Posting

  static const _invalid = RecordException(RecordError.invalid, 'payload');

  Future<String> _warehouseOfRep(String representativeId) async {
    final rep =
        await (db.select(db.representatives)..where((r) => r.id.equals(representativeId))).getSingle();
    return rep.warehouseId ??
        (await (db.select(db.warehouses)..limit(1)).getSingle()).id;
  }

  Future<void> _insertInvoice(SyncOperation op, _Invoice invoice,
      {required String status, required String delivery}) async {
    // A number printed at the office could come back from two phones of the same
    // person. Both deliveries happened, so the second is told apart.
    final taken =
        await (db.select(db.salesInvoices)..where((v) => v.number.equals(invoice.number))).getSingleOrNull();
    await db.into(db.salesInvoices).insert(SalesInvoicesCompanion.insert(
        id: invoice.id,
        number: taken == null ? invoice.number : '${invoice.number}/${op.deviceSeq}',
        opId: Value(op.opId),
        customerId: invoice.customerId,
        representativeId: Value(op.representativeId),
        warehouseId: Value(await _warehouseOfRep(op.representativeId)),
        tripId: Value(op.tripId),
        paymentTerms: invoice.terms,
        status: status,
        deliveryStatus: delivery,
        subtotal: invoice.items.fold(0, (s, i) => s + i.unitPrice * i.quantity),
        discountTotal: invoice.items.fold(0, (s, i) => s + i.discount),
        taxTotal: invoice.items.fold(0, (s, i) => s + i.tax),
        total: invoice.total,
        issuedAt: invoice.issuedAt,
        postedAt: Value(status == 'posted' ? now : null)));
    for (final (index, item) in invoice.items.indexed) {
      await db.into(db.salesInvoiceItems).insert(SalesInvoiceItemsCompanion.insert(
          id: item.id,
          invoiceId: invoice.id,
          lineNo: index + 1,
          productId: item.productId,
          batchId: item.batchId,
          productNameSnapshot: item.name,
          unitId: item.unitId,
          unitFactor: item.factor,
          unitQty: item.quantity,
          baseQty: item.quantity * item.factor,
          listPrice: item.listPrice,
          unitPrice: item.unitPrice,
          priceSource: item.priceSource,
          discount: Value(item.discount),
          taxRateBp: item.taxRateBp,
          tax: item.tax,
          lineTotal: item.total));
    }
  }

  Future<void> _postInvoice(Actor actor, SyncOperation op, Map<String, Object?> payload) async {
    final invoice = _Invoice.tryRead(payload) ?? (throw _invalid);
    await _insertInvoice(op, invoice, status: 'posted', delivery: 'delivered');
    await finance.customerEntry(actor, invoice.customerId, invoice.total,
        type: 'invoice', sourceType: 'invoice', sourceId: invoice.id);
    // Cash handed over with the invoice is now with the representative.
    await finance.customerEntry(actor, invoice.customerId, -invoice.paid,
        type: 'collection', sourceType: 'invoice', sourceId: invoice.id);
    await finance.cash(actor, await finance.custodyBox(op.representativeId), invoice.paid,
        voucher: 'receipt', number: invoice.number, sourceType: 'invoice', sourceId: invoice.id);
  }

  Future<void> _postCollection(Actor actor, SyncOperation op, Map<String, Object?> payload) async {
    if (payload
        case {
          'id': final String id,
          'number': final String number,
          'customer_id': final String customerId,
          'amount': final int amount,
          'method': final String method,
          'collected_at': final int at
        } when amount > 0 && (method == 'cash' || method == 'bank_transfer')) {
      await db.into(db.collections).insert(CollectionsCompanion.insert(
          id: id,
          number: number,
          opId: Value(op.opId),
          customerId: customerId,
          representativeId: Value(op.representativeId),
          amount: amount,
          method: method,
          bankReference: Value(payload['bank_reference'] as String?),
          status: 'posted',
          collectedAt: at,
          postedAt: Value(now)));
      await finance.customerEntry(actor, customerId, -amount,
          type: 'collection', sourceType: 'collection', sourceId: id);
      // A transfer goes to the bank, not into the representative's pocket.
      final box = method == 'cash' ? await finance.custodyBox(op.representativeId) : await finance.bankBox();
      await finance.cash(actor, box, amount,
          voucher: 'receipt', number: number, sourceType: 'collection', sourceId: id);
    } else {
      throw _invalid;
    }
  }

  Future<void> _postExpense(Actor actor, SyncOperation op, Map<String, Object?> payload) async {
    if (payload
        case {
          'id': final String id,
          'number': final String number,
          'category_id': final String category,
          'amount': final int amount,
          'spent_at': final int at
        } when amount > 0) {
      await db.into(db.expenses).insert(ExpensesCompanion.insert(
          id: id,
          number: number,
          opId: Value(op.opId),
          categoryId: category,
          representativeId: Value(op.representativeId),
          amount: amount,
          description: Value(payload['description'] as String?),
          status: 'posted',
          spentAt: at,
          postedAt: Value(now)));
      await finance.cash(actor, await finance.custodyBox(op.representativeId), -amount,
          voucher: 'payment', number: number, sourceType: 'expense', sourceId: id);
    } else {
      throw _invalid;
    }
  }

  Future<void> _postReturn(
      Actor actor, SyncOperation op, Map<String, Object?> payload, Map<String, String> conditions) async {
    final items = payload['items'];
    if (payload
        case {
          'id': final String id,
          'number': final String number,
          'customer_id': final String customerId,
          'credit_total': final int total,
          'returned_at': final int at
        } when total >= 0 && items is List<Object?>) {
      final invoiceRef = payload['invoice_ref'] as String?;
      final invoice = invoiceRef == null
          ? null
          : await (db.select(db.salesInvoices)..where((v) => v.id.equals(invoiceRef))).getSingleOrNull();
      // The invoice it returns against is decided first.
      if (invoiceRef != null && invoice == null) {
        throw const RecordException(RecordError.inUse, 'invoice_first');
      }
      await db.into(db.returns).insert(ReturnsCompanion.insert(
          id: id,
          number: number,
          opId: Value(op.opId),
          customerId: customerId,
          invoiceId: Value(invoice?.id),
          representativeId: Value(op.representativeId),
          tripId: Value(op.tripId),
          status: 'posted',
          creditTotal: total,
          returnedAt: at,
          postedAt: Value(now)));
      var credited = 0;
      for (final item in items) {
        if (item
            case {
              'id': final String itemId,
              'product_id': final String product,
              'batch_id': final String batch,
              'base_qty': final int quantity,
              'credit': final int credit,
              'reason': final String reason,
              'declared_condition': final String declared
            }) {
          final condition = conditions[itemId] ?? declared;
          final bucket = switch (condition) {
            'sellable' => Bucket.sellable,
            'damaged' => Bucket.damaged,
            'expired' => Bucket.expired,
            _ => throw _invalid,
          };
          credited += credit;
          await db.into(db.returnItems).insert(ReturnItemsCompanion.insert(
              id: itemId,
              returnId: id,
              productId: product,
              batchId: batch,
              baseQty: quantity,
              credit: credit,
              reason: reason,
              declaredCondition: declared,
              approvedCondition: Value(condition)));
          await inventory.post(actor,
              type: 'reclassify',
              productId: product,
              batchId: batch,
              quantity: quantity,
              from: representativePlace(op.representativeId, Bucket.quarantine),
              to: representativePlace(op.representativeId, bucket),
              sourceType: 'return',
              sourceId: id);
        } else {
          throw _invalid;
        }
      }
      if (credited != total) throw _invalid;
      await finance.customerEntry(actor, customerId, -total,
          type: 'return_credit', sourceType: 'return', sourceId: id);
    } else {
      throw _invalid;
    }
  }

  // ---------------------------------------------------------------- Exceptions

  Future<List<ExceptionInvoice>> exceptions() async {
    final rows = await db.customSelect(
        'SELECT v.id, c.name AS customer, u.display_name AS rep FROM sales_invoices v '
        'JOIN customers c ON c.id = v.customer_id JOIN representatives r ON r.id = v.representative_id '
        "JOIN users u ON u.id = r.user_id WHERE v.delivery_status = 'exception' ORDER BY v.issued_at").get();
    return [
      for (final row in rows)
        (
          invoice: await (db.select(db.salesInvoices)..where((v) => v.id.equals(row.read<String>('id'))))
              .getSingle(),
          customer: row.read<String>('customer'),
          representative: row.read<String>('rep'),
        )
    ];
  }

  /// Accounts for goods delivered on a rejected invoice.
  Future<void> resolveException(
          Actor actor, String invoiceId, ExceptionResolution how, String reason) =>
      change(actor, Permission.approvalsDecide, () async {
        final why = Repository.need(reason, 'reason');
        final invoice =
            await (db.select(db.salesInvoices)..where((v) => v.id.equals(invoiceId))).getSingle();
        if (invoice.deliveryStatus != 'exception') throw const RecordException(RecordError.inUse, 'invoice');
        final rep = invoice.representativeId!;
        if (how == ExceptionResolution.recover) {
          for (final item in await (db.select(db.salesInvoiceItems)
                ..where((i) => i.invoiceId.equals(invoiceId)))
              .get()) {
            await inventory.post(actor,
                type: 'sale_recovery',
                productId: item.productId,
                batchId: item.batchId,
                quantity: item.baseQty,
                from: customerPlace(invoice.customerId),
                to: representativePlace(rep),
                sourceType: 'invoice',
                sourceId: invoiceId);
          }
        }
        if (how == ExceptionResolution.chargeRepresentative) {
          await finance.cash(actor, await finance.custodyBox(rep), invoice.total,
              voucher: 'shortage', number: invoice.number, sourceType: 'exception', sourceId: invoiceId);
        }
        await (db.update(db.salesInvoices)..where((v) => v.id.equals(invoiceId))).write(
            SalesInvoicesCompanion(
                deliveryStatus:
                    Value(how == ExceptionResolution.recover ? 'recovered' : 'delivered')));
        await db.into(db.operationRevisions).insert(OperationRevisionsCompanion.insert(
            id: newId(),
            originalOpId: invoice.opId!,
            correctionType: how.name,
            correctionId: invoiceId,
            reason: why,
            userId: actor.userId,
            createdAt: now));
        await log(actor, 'approval.exception_${how.name}', 'invoice', invoiceId, {'reason': why});
      });
}

typedef _Item = ({
  String id,
  String productId,
  String batchId,
  String name,
  String unitId,
  int factor,
  int quantity,
  int listPrice,
  int unitPrice,
  String priceSource,
  int discount,
  int taxRateBp,
  int tax,
  int total,
});

/// A submitted invoice whose lines and totals agree with each other.
class _Invoice {
  _Invoice(this.id, this.number, this.customerId, this.terms, this.total, this.paid, this.issuedAt, this.items);
  final String id, number, customerId, terms;
  final int total, paid, issuedAt;
  final List<_Item> items;

  static _Invoice? tryRead(Map<String, Object?> payload) {
    final lines = payload['items'];
    if (payload
        case {
          'id': final String id,
          'number': final String number,
          'customerId': final String customerId,
          'paymentTerms': final String terms,
          'total': final int total,
          'paid': final int paid,
          'issuedAt': final int issuedAt
        } when lines is List<Object?> && lines.isNotEmpty && paid >= 0 && paid <= total) {
      final items = <_Item>[];
      for (final line in lines) {
        if (line
            case {
              'id': final String itemId,
              'product_id': final String product,
              'batch_id': final String batch,
              'product_name_snapshot': final String name,
              'unit_id': final String unit,
              'unit_factor': final int factor,
              'unit_qty': final int quantity,
              'base_qty': final int base,
              'list_price': final int list,
              'unit_price': final int price,
              'price_source': final String source,
              'discount': final int discount,
              'tax_rate_bp': final int rate,
              'tax': final int tax,
              'line_total': final int lineTotal
            }
            when factor > 0 &&
                quantity > 0 &&
                base == quantity * factor &&
                price >= 0 &&
                rate >= 0 &&
                discount >= 0 &&
                discount <= price * quantity &&
                const {'list', 'customer', 'quantity', 'promotion', 'override'}.contains(source)) {
          final expected =
              LineAmounts.of(unitPrice: price, quantity: quantity, discount: discount, taxRateBp: rate);
          if (expected.tax != tax || expected.total != lineTotal) return null;
          items.add((
            id: itemId,
            productId: product,
            batchId: batch,
            name: name,
            unitId: unit,
            factor: factor,
            quantity: quantity,
            listPrice: list,
            unitPrice: price,
            priceSource: source,
            discount: discount,
            taxRateBp: rate,
            tax: tax,
            total: lineTotal,
          ));
        } else {
          return null;
        }
      }
      if (items.fold(0, (s, i) => s + i.total) != total) return null;
      return _Invoice(id, number, customerId, terms, total, paid, issuedAt, items);
    }
    return null;
  }
}
