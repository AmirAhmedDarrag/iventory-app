/// Cashboxes, customer accounts and vouchers. Both ledgers are append-only.
library;

import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'desktop_database.dart';
import 'records.dart';
import 'parties.dart';
import 'payment.dart';

typedef CashBox = ({String id, String kind, String? name, String? representative, int balance});

typedef CashEntry = ({int amount, String type, String number, int at});

typedef InvoiceSummary = ({SalesInvoice invoice, String customer, String? representative});

/// [quantity] and [price] are in [unit], amounts in piasters.
typedef InvoiceLine = ({String product, String unit, int quantity, int price, int discount, int total});

/// What a [Voucher] is for. A customer's payment is a [Collection] and money
/// spent is an [Expense]; both existed before and representatives send them too.
enum VoucherKind {
  customerOut('customer_out'),
  supplierIn('supplier_in', incoming: true),
  supplierOut('supplier_out'),
  generalIn('general_in', incoming: true),

  /// A note moves the account and no money. One from the customer is charged to
  /// them, and one to the customer is in their favour.
  noteFrom('note_from'),
  noteTo('note_to');

  const VoucherKind(this.code, {this.incoming = false});
  final String code;
  final bool incoming;
  bool get note => this == noteFrom || this == noteTo;
  bool get customer => this == customerOut || note;
  bool get supplier => this == supplierIn || this == supplierOut;

  static VoucherKind parse(String code) => values.firstWhere((k) => k.code == code);
}

class Finance extends Repository {
  Finance(super.db, super.audit, {super.clock});

  static const mainBoxId = 'cash-main';
  static const bankBoxId = 'cash-bank';

  Future<int> _sum(String sql, [List<Object> args = const []]) async {
    final row = await db.customSelect(sql, variables: [for (final a in args) Variable(a)]).getSingle();
    return row.read<int?>('n') ?? 0;
  }

  // ---------------------------------------------------------------- Posting
  // Used inside another repository's transaction, which checked the permission.

  /// Written only when it is not there, so that looking at the money changes
  /// nothing: a phone's copy may only be read.
  Future<String> _box(String id, String kind, String name, [String? representativeId]) async {
    final old = await (db.select(db.cashboxes)..where((c) => c.id.equals(id))).getSingleOrNull();
    if (old != null) return id;
    await db.into(db.cashboxes).insert(
        CashboxesCompanion.insert(id: id, name: name, kind: kind, representativeId: Value(representativeId)),
        mode: InsertMode.insertOrIgnore);
    return id;
  }

  Future<String> mainBox() => _box(mainBoxId, 'cashbox', 'الخزنة');
  Future<String> bankBox() => _box(bankBoxId, 'bank', 'البنك');

  /// The money a representative holds and has to hand over.
  Future<String> custodyBox(String representativeId) =>
      _box('custody-$representativeId', 'representative_custody', '', representativeId);

  Future<int> balance(String boxId) =>
      _sum('SELECT sum(amount) AS n FROM cash_transactions WHERE cashbox_id = ?', [boxId]);

  /// The whole account of a customer: what they owe, less than zero when it is
  /// owed to them.
  Future<int> customerBalance(String customerId) async =>
      await _sum('SELECT sum(amount) AS n FROM customer_account_transactions WHERE customer_id = ?', [customerId]) -
      await owedForGoods(customerId);

  /// [amount] > 0 puts money into the box. Zero writes nothing.
  Future<void> cash(Actor actor, String boxId, int amount,
      {required String voucher,
      required String number,
      required String sourceType,
      required String sourceId}) async {
    if (amount == 0) return;
    await db.into(db.cashTransactions).insert(CashTransactionsCompanion.insert(
        id: newId(),
        cashboxId: boxId,
        amount: amount,
        voucherType: voucher,
        voucherNo: number,
        sourceType: sourceType,
        sourceId: sourceId,
        postedAt: now,
        postedBy: actor.userId));
  }

  /// [amount] > 0 increases what the customer owes. Zero writes nothing.
  Future<void> customerEntry(Actor actor, String customerId, int amount,
      {required String type, required String sourceType, required String sourceId}) async {
    if (amount == 0) return;
    await db.into(db.customerAccountTransactions).insert(CustomerAccountTransactionsCompanion.insert(
        id: newId(),
        customerId: customerId,
        amount: amount,
        type: type,
        sourceType: sourceType,
        sourceId: sourceId,
        postedAt: now,
        postedBy: actor.userId));
  }

  // ---------------------------------------------------------------- Office

  Future<List<CashBox>> boxes() async {
    await db.transaction(() async {
      await mainBox();
      await bankBox();
    });
    final rows = await db.customSelect(
        'SELECT c.id, c.kind, c.name, u.display_name AS rep, '
        'ifnull((SELECT sum(amount) FROM cash_transactions t WHERE t.cashbox_id = c.id), 0) AS balance '
        'FROM cashboxes c LEFT JOIN representatives r ON r.id = c.representative_id '
        "LEFT JOIN users u ON u.id = r.user_id ORDER BY c.kind = 'representative_custody', c.kind DESC, rep").get();
    return [
      for (final r in rows)
        (
          id: r.read<String>('id'),
          kind: r.read<String>('kind'),
          name: r.read<String>('name'),
          representative: r.read<String?>('rep'),
          balance: r.read<int>('balance'),
        )
    ];
  }

  Future<List<CashEntry>> entries(String boxId) async => [
        for (final t in await (db.select(db.cashTransactions)
              ..where((t) => t.cashboxId.equals(boxId))
              ..orderBy([(t) => OrderingTerm.desc(t.postedAt), (t) => OrderingTerm.desc(t.id)]))
            .get())
          (amount: t.amount, type: t.voucherType, number: t.voucherNo, at: t.postedAt)
      ];

  /// A receipt voucher: a customer pays at the office or into the bank.
  Future<String> receive(Actor actor,
          {required String customerId, required int amount, String method = 'cash', String? reference, int? at}) =>
      change(actor, Permission.financeManage, () async {
        Repository.atLeast(amount, 1, 'amount');
        final bank = Repository.optional(reference);
        if (!paymentMethods.contains(method)) throw const RecordException(RecordError.invalid, 'method');
        if (method != 'cash' && bank == null) {
          throw const RecordException(RecordError.required, 'reference');
        }
        final id = newId('collection'), number = await nextNumber('receipt', 'RCV');
        await db.into(db.collections).insert(CollectionsCompanion.insert(
            id: id,
            number: number,
            customerId: customerId,
            amount: amount,
            method: method,
            bankReference: Value(bank),
            status: 'posted',
            collectedAt: at ?? now,
            postedAt: Value(now)));
        await customerEntry(actor, customerId, -amount, type: 'collection', sourceType: 'collection', sourceId: id);
        await cash(actor, method == 'cash' ? await mainBox() : await bankBox(), amount,
            voucher: 'receipt', number: number, sourceType: 'collection', sourceId: id);
        await log(actor, 'finance.receipt', 'collection', id, {'amount': amount});
        return number;
      });

  /// Corrects a receipt voucher made at the office: a new one takes its place,
  /// on the day of the old one, which is reversed. Returns the new number.
  Future<String> replaceCollection(Actor actor, String id,
          {required String customerId, required int amount, String method = 'cash', String? reference}) =>
      change(actor, Permission.financeManage, () async {
        final old = await (db.select(db.collections)..where((c) => c.id.equals(id))).getSingle();
        if (old.status != 'posted' || old.representativeId != null) {
          throw const RecordException(RecordError.inUse, 'collection');
        }
        // First in, then out: the box need not hold both.
        final number = await receive(actor,
            customerId: customerId, amount: amount, method: method, reference: reference, at: old.collectedAt);
        await reverseCollection(actor, id, '→ $number');
        return number;
      });

  Future<List<ExpenseCategory>> categories({bool includeArchived = false}) => (db.select(db.expenseCategories)
        ..where((c) => includeArchived ? const Constant(true) : c.archivedAt.isNull())
        ..orderBy([(c) => OrderingTerm.asc(c.nameAr)]))
      .get();

  /// Deletes a category nothing was paid for; otherwise archives it.
  Future<Removal> removeCategory(Actor actor, String id) => change(actor, Permission.financeManage, () async {
        final gone = !await phonesOut() &&
            await deleteUnused(() async {
              await (db.delete(db.expenseCategories)..where((c) => c.id.equals(id))).go();
            });
        if (!gone) {
          await _categoryArchived(actor, id, true);
          return Removal.archived;
        }
        await log(actor, 'finance.category_deleted', 'expense_category', id);
        return Removal.deleted;
      });

  Future<void> restoreCategory(Actor actor, String id) =>
      change(actor, Permission.financeManage, () => _categoryArchived(actor, id, false));

  Future<void> _categoryArchived(Actor actor, String id, bool archived) async {
    await (db.update(db.expenseCategories)..where((c) => c.id.equals(id)))
        .write(ExpenseCategoriesCompanion(archivedAt: Value(archived ? now : null), updatedAt: Value(now)));
    await log(actor, archived ? 'finance.category_archived' : 'finance.category_restored', 'expense_category', id);
  }

  Future<String> saveCategory(Actor actor, String name, {String? id}) =>
      change(actor, Permission.financeManage, () async {
        final old = id;
        if (old != null) {
          await (db.update(db.expenseCategories)..where((c) => c.id.equals(old))).write(
              ExpenseCategoriesCompanion(nameAr: Value(Repository.need(name, 'name')), updatedAt: Value(now)));
          await log(actor, 'finance.category_updated', 'expense_category', old);
          return old;
        }
        final fresh = newId('item');
        await db.into(db.expenseCategories).insert(ExpenseCategoriesCompanion.insert(
            id: fresh, nameAr: Repository.need(name, 'name'), updatedAt: now));
        await log(actor, 'finance.category', 'expense_category', fresh);
        return fresh;
      });

  /// Changes what an expense was for. The amount and the cash it moved stay as
  /// they were; [replaceExpense] changes those.
  Future<void> editExpense(Actor actor, String id, {required String categoryId, String? description}) =>
      change(actor, Permission.financeManage, () async {
        final expense = await (db.select(db.expenses)..where((e) => e.id.equals(id))).getSingle();
        if (expense.status == 'reversed') throw const RecordException(RecordError.inUse, 'expense');
        await (db.update(db.expenses)..where((e) => e.id.equals(id))).write(ExpensesCompanion(
            categoryId: Value(categoryId), description: Value(Repository.optional(description))));
        await log(actor, 'expense.updated', 'expense', id);
      });

  /// Corrects the amount of an expense paid at the office: a new voucher takes
  /// its place, on the day of the old one, which is reversed.
  Future<String> replaceExpense(Actor actor, String id,
          {required String categoryId, required int amount, String? description}) =>
      change(actor, Permission.financeManage, () async {
        final old = await (db.select(db.expenses)..where((e) => e.id.equals(id))).getSingle();
        if (old.status != 'posted' || old.representativeId != null) {
          throw const RecordException(RecordError.inUse, 'expense');
        }
        // Its money is back in the box before the right amount is paid.
        await reverseExpense(actor, id, '→ ${formatHundredths(amount)}');
        return pay(actor, categoryId: categoryId, amount: amount, description: description, at: old.spentAt);
      });

  /// A payment voucher for an office expense. The box cannot go below zero.
  Future<String> pay(Actor actor,
          {required String categoryId, required int amount, String? description, int? at}) =>
      change(actor, Permission.financeManage, () async {
        Repository.atLeast(amount, 1, 'amount');
        final box = await mainBox();
        if (await balance(box) < amount) throw const RecordException(RecordError.invalid, 'balance');
        final id = newId('expense'), number = await nextNumber('payment', 'PAY');
        await db.into(db.expenses).insert(ExpensesCompanion.insert(
            id: id,
            number: number,
            categoryId: categoryId,
            amount: amount,
            description: Value(Repository.optional(description)),
            status: 'posted',
            spentAt: at ?? now,
            postedAt: Value(now)));
        await cash(actor, box, -amount, voucher: 'payment', number: number, sourceType: 'expense', sourceId: id);
        await log(actor, 'finance.payment', 'expense', id, {'amount': amount});
        return number;
      });

  // ---------------------------------------------------------------- Vouchers

  Future<List<Voucher>> vouchers({int limit = 200}) => (db.select(db.vouchers)
        ..orderBy([(v) => OrderingTerm.desc(v.paidAt)])
        ..limit(limit))
      .get();

  /// Money paid to a customer, taken or paid for goods bought from them, or
  /// received for something of its own; or a note, which has no [method]. [forId]
  /// is the customer or the category, by [kind]. No box can go below zero.
  /// Returns the number.
  Future<String> voucher(Actor actor, VoucherKind kind,
          {required String forId,
          required int amount,
          String method = 'cash',
          String? reference,
          String? description,
          int? at}) =>
      change(actor, Permission.financeManage, () async {
        Repository.atLeast(amount, 1, 'amount');
        final bank = Repository.optional(reference);
        if (!kind.note) {
          if (!paymentMethods.contains(method)) throw const RecordException(RecordError.invalid, 'method');
          if (method != 'cash' && bank == null) throw const RecordException(RecordError.required, 'reference');
        }
        final box = kind.note ? null : method == 'cash' ? await mainBox() : await bankBox();
        if (box != null && !kind.incoming && await balance(box) < amount) {
          throw const RecordException(RecordError.invalid, 'balance');
        }
        if (kind.supplier) await asSupplier(actor, forId);
        if (kind.customer) await asCustomer(actor, forId);
        final id = newId('voucher');
        final number = kind.note
            ? await nextNumber('note', 'NOT')
            : kind.incoming
                ? await nextNumber('receipt', 'RCV')
                : await nextNumber('payment', 'PAY');
        await db.into(db.vouchers).insert(VouchersCompanion.insert(
            id: id,
            number: number,
            kind: kind.code,
            customerId: Value(kind.customer ? forId : null),
            supplierId: Value(kind.supplier ? forId : null),
            categoryId: Value(kind == VoucherKind.generalIn ? forId : null),
            amount: amount,
            method: kind.note ? 'none' : method,
            bankReference: Value(kind.note || method == 'cash' ? null : bank),
            description: Value(Repository.optional(description)),
            status: 'posted',
            paidAt: at ?? now,
            postedAt: now));
        if (kind.customer) {
          await customerEntry(actor, forId, kind == VoucherKind.noteTo ? -amount : amount,
              type: 'adjustment', sourceType: 'voucher', sourceId: id);
        }
        if (box != null) {
          await cash(actor, box, kind.incoming ? amount : -amount,
              voucher: kind.incoming ? 'receipt' : 'payment', number: number, sourceType: 'voucher', sourceId: id);
        }
        await log(actor, 'voucher.${kind.code}', 'voucher', id, {'amount': amount});
        return number;
      });

  Future<void> reverseVoucher(Actor actor, String id, String reason) =>
      change(actor, Permission.financeManage, () async {
        final why = Repository.need(reason, 'reason');
        final old = await (db.select(db.vouchers)..where((v) => v.id.equals(id))).getSingle();
        if (old.status != 'posted') throw const RecordException(RecordError.inUse, 'voucher');
        final kind = VoucherKind.parse(old.kind);
        if (old.customerId case final customer?) {
          await customerEntry(actor, customer, kind == VoucherKind.noteTo ? old.amount : -old.amount,
              type: 'reversal', sourceType: 'voucher', sourceId: id);
        }
        if (!kind.note) await _reverseCash(actor, 'voucher', id);
        await (db.update(db.vouchers)..where((v) => v.id.equals(id)))
            .write(const VouchersCompanion(status: Value('reversed')));
        await log(actor, 'voucher.reversed', 'voucher', id, {'reason': why});
      });

  /// Corrects a voucher: a new one of the same kind takes its place, on the day
  /// of the old one, which is reversed. Returns the new number.
  Future<String> replaceVoucher(Actor actor, String id,
          {required String forId,
          required int amount,
          String method = 'cash',
          String? reference,
          String? description}) =>
      change(actor, Permission.financeManage, () async {
        final old = await (db.select(db.vouchers)..where((v) => v.id.equals(id))).getSingle();
        final kind = VoucherKind.parse(old.kind);
        Future<String> fresh() => voucher(actor, kind,
            forId: forId,
            amount: amount,
            method: method,
            reference: reference,
            description: description,
            at: old.paidAt);
        // Whichever puts money into the box goes first.
        if (!kind.incoming) {
          await reverseVoucher(actor, id, '→ ${formatHundredths(amount)}');
          return fresh();
        }
        if (old.status != 'posted') throw const RecordException(RecordError.inUse, 'voucher');
        final number = await fresh();
        await reverseVoucher(actor, id, '→ $number');
        return number;
      });

  Future<List<Collection>> collections({int limit = 200}) => (db.select(db.collections)
        ..orderBy([(c) => OrderingTerm.desc(c.collectedAt)])
        ..limit(limit))
      .get();

  Future<List<Expense>> expenses({int limit = 200}) => (db.select(db.expenses)
        ..orderBy([(e) => OrderingTerm.desc(e.spentAt)])
        ..limit(limit))
      .get();

  /// Writes the opposite of the cash entry a document made. Cash a
  /// representative has already handed over comes out of the main cashbox.
  Future<void> _reverseCash(Actor actor, String sourceType, String sourceId) async {
    final entry = await (db.select(db.cashTransactions)
          ..where((t) => t.sourceType.equals(sourceType) & t.sourceId.equals(sourceId)))
        .getSingle();
    var box = entry.cashboxId;
    if (entry.amount > 0 && await balance(box) < entry.amount) {
      box = await mainBox();
      if (await balance(box) < entry.amount) throw const RecordException(RecordError.invalid, 'balance');
    }
    await cash(actor, box, -entry.amount,
        voucher: 'reversal', number: entry.voucherNo, sourceType: sourceType, sourceId: sourceId);
  }

  Future<void> reverseCollection(Actor actor, String id, String reason) =>
      change(actor, Permission.financeManage, () async {
        final why = Repository.need(reason, 'reason');
        final collection = await (db.select(db.collections)..where((c) => c.id.equals(id))).getSingle();
        if (collection.status != 'posted') throw const RecordException(RecordError.inUse, 'collection');
        await customerEntry(actor, collection.customerId, collection.amount,
            type: 'reversal', sourceType: 'collection', sourceId: id);
        await _reverseCash(actor, 'collection', id);
        await (db.update(db.collections)..where((c) => c.id.equals(id)))
            .write(const CollectionsCompanion(status: Value('reversed')));
        await log(actor, 'collection.reversed', 'collection', id, {'reason': why});
      });

  Future<void> reverseExpense(Actor actor, String id, String reason) =>
      change(actor, Permission.financeManage, () async {
        final why = Repository.need(reason, 'reason');
        final expense = await (db.select(db.expenses)..where((e) => e.id.equals(id))).getSingle();
        if (expense.status != 'posted') throw const RecordException(RecordError.inUse, 'expense');
        await _reverseCash(actor, 'expense', id);
        await (db.update(db.expenses)..where((e) => e.id.equals(id)))
            .write(const ExpensesCompanion(status: Value('reversed')));
        await log(actor, 'expense.reversed', 'expense', id, {'reason': why});
      });

  Future<List<SalesInvoice>> invoices({int limit = 200}) => (db.select(db.salesInvoices)
        ..orderBy([(v) => OrderingTerm.desc(v.issuedAt)])
        ..limit(limit))
      .get();

  /// Newest first, found by number, customer or representative.
  Future<List<InvoiceSummary>> invoiceList({String search = '', int limit = 300}) async {
    final rows = await db.customSelect('''
SELECT v.id, k.name AS customer, u.display_name AS rep
FROM sales_invoices v JOIN customers k ON k.id = v.customer_id
LEFT JOIN representatives r ON r.id = v.representative_id LEFT JOIN users u ON u.id = r.user_id
WHERE v.number LIKE ?1 OR k.name LIKE ?1 OR ifnull(u.display_name, '') LIKE ?1
ORDER BY v.issued_at DESC LIMIT ?2''',
        variables: [Variable.withString('%${search.trim()}%'), Variable.withInt(limit)]).get();
    final byId = {
      for (final v in await (db.select(db.salesInvoices)
            ..where((v) => v.id.isIn([for (final r in rows) r.read<String>('id')])))
          .get())
        v.id: v
    };
    return [
      for (final r in rows)
        (
          invoice: byId[r.read<String>('id')]!,
          customer: r.read<String>('customer'),
          representative: r.read<String?>('rep')
        )
    ];
  }

  Future<List<InvoiceLine>> invoiceLines(String invoiceId) async => [
        for (final r in await db.customSelect('''
SELECT i.product_name_snapshot AS product, n.name_ar AS unit, i.unit_qty, i.unit_price, i.discount, i.line_total
FROM sales_invoice_items i JOIN units n ON n.id = i.unit_id WHERE i.invoice_id = ? ORDER BY i.line_no''', variables: [Variable.withString(invoiceId)]).get())
          (
            product: r.read<String>('product'),
            unit: r.read<String>('unit'),
            quantity: r.read<int>('unit_qty'),
            price: r.read<int>('unit_price'),
            discount: r.read<int>('discount'),
            total: r.read<int>('line_total'),
          )
      ];

  /// Cancels a posted invoice by writing the opposite entries: the customer's
  /// account and what was paid. The goods are not moved: taking them back is a return.
  /// Refuses to undo an invoice that goods were returned against at the office:
  /// the customer would be credited for them twice.
  Future<void> notReturned(String invoiceId) async {
    final back = await (db.select(db.returns)
          ..where((r) => r.invoiceId.equals(invoiceId) & r.status.equals('posted') & r.representativeId.isNull()))
        .get();
    if (back.isNotEmpty) throw const RecordException(RecordError.inUse, 'returned');
  }

  Future<void> reverseInvoice(Actor actor, String invoiceId, String reason) =>
      change(actor, Permission.salesManage, () async {
        final why = Repository.need(reason, 'reason');
        final invoice =
            await (db.select(db.salesInvoices)..where((v) => v.id.equals(invoiceId))).getSingle();
        if (invoice.status != 'posted') throw const RecordException(RecordError.inUse, 'invoice');
        // One made out at the office is undone with its goods and its cash, by [OfficeInvoices].
        if (invoice.representativeId == null) throw const RecordException(RecordError.inUse, 'office');
        await notReturned(invoiceId);
        // What the customer paid on it comes back out of the cash it went into.
        final paid = await (db.select(db.cashTransactions)
              ..where((t) => t.sourceType.equals('invoice') & t.sourceId.equals(invoiceId) & t.amount.isBiggerThanValue(0)))
            .get();
        for (final entry in paid) {
          var box = entry.cashboxId;
          if (await balance(box) < entry.amount) box = await mainBox();
          if (await balance(box) < entry.amount) throw const RecordException(RecordError.invalid, 'balance');
          await cash(actor, box, -entry.amount,
              voucher: 'reversal', number: invoice.number, sourceType: 'invoice', sourceId: invoiceId);
        }
        final back = paid.fold(0, (sum, e) => sum + e.amount);
        await customerEntry(actor, invoice.customerId, back - invoice.total,
            type: 'reversal', sourceType: 'invoice', sourceId: invoiceId);
        await (db.update(db.salesInvoices)..where((v) => v.id.equals(invoiceId)))
            .write(const SalesInvoicesCompanion(status: Value('reversed')));
        await log(actor, 'invoice.reversed', 'invoice', invoiceId, {'reason': why});
      });
}
