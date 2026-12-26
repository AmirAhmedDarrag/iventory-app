import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'approvals_screen.dart';
import 'common.dart';
import 'excel_screen.dart';
import 'manage_dialog.dart';
import 'office_invoice.dart';
import 'other_screens.dart';
import 'paper_head.dart';

/// The six kinds of money in and out. The first four are with a customer or a
/// supplier and move their account; the last two are petty cash.
enum MoneyKind {
  customerIn(true),
  customerOut(false),
  supplierIn(true),
  supplierOut(false),
  generalIn(true),
  generalOut(false);

  const MoneyKind(this.incoming);
  final bool incoming;
  bool get general => this == generalIn || this == generalOut;
  bool get supplier => this == supplierIn || this == supplierOut;

  String label(Strings s) => switch (this) {
        customerIn => s.customerIn,
        customerOut => s.customerOut,
        supplierIn => s.supplierIn,
        supplierOut => s.supplierOut,
        generalIn => s.receiptVoucher,
        generalOut => s.paymentVoucher,
      };

  /// How it is kept, for those a [Voucher] keeps.
  VoucherKind? get voucher => switch (this) {
        customerIn || generalOut => null,
        customerOut => VoucherKind.customerOut,
        supplierIn => VoucherKind.supplierIn,
        supplierOut => VoucherKind.supplierOut,
        generalIn => VoucherKind.generalIn,
      };
}

typedef VoucherLine = ({
  String id,
  String number,
  int amount,
  int at,
  String status,
  MoneyKind kind,
  String party,

  /// The customer, the supplier or the item.
  String forId,
  String method,
  String reference,
  String note,

  /// Made here, not sent from a representative's phone.
  bool office,
});

class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceState();
}

class _FinanceState extends ConsumerState<FinanceScreen> {
  var _round = 0;

  /// Which vouchers are listed: petty cash, those with customers and suppliers, or all.
  bool? _general;

  void _reload() => setState(() => _round++);
  Finance get _finance => ref.services.finance;

  Future<void> _money(MoneyKind kind) async {
    if (await moneyForm(context, ref, kind)) _reload();
  }

  Future<void> _sell() async {
    if (await sellFromOffice(context, ref)) _reload();
  }

  Future<void> _entries(String title, String boxId) async {
    final s = Strings.of(context);
    final entries = await _finance.entries(boxId);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 560,
          height: entries.isEmpty ? null : 420,
          child: entries.isEmpty
              ? Text(s.noTransactions)
              : LedgerTable<CashEntry>(
                  rows: entries,
                  totals: [s.boxBalance, '', money(entries.fold(0, (sum, e) => sum + e.amount))],
                  columns: [
                    Col.text(s.auditWhen, (e) => formatTime(context, e.at), width: 180),
                    Col.text(s.number, (e) => code(e.number), width: 170),
                    Col(
                        s.amount,
                        (context, e) => Text(money(e.amount),
                            style: TextStyle(color: e.amount < 0 ? context.k.bad.ink : null)),
                        width: 120,
                        numeric: true),
                  ],
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close))],
      ),
    );
  }

  Future<List<VoucherLine>> _vouchers() async {
    final customers = {for (final c in await ref.services.customers.list(includeArchived: true)) c.customer.id: c.customer.name};
    final suppliers = {
      for (final x in await ref.services.inventory.supplierList(includeArchived: true)) x.supplier.id: x.supplier.name
    };
    final items = {for (final c in await _finance.categories(includeArchived: true)) c.id: c.nameAr};
    return [
      for (final c in await _finance.collections())
        (
          id: c.id,
          number: c.number,
          amount: c.amount,
          at: c.collectedAt,
          status: c.status,
          kind: MoneyKind.customerIn,
          party: customers[c.customerId] ?? '',
          forId: c.customerId,
          method: c.method,
          reference: c.bankReference ?? '',
          note: '',
          office: c.representativeId == null,
        ),
      for (final e in await _finance.expenses())
        (
          id: e.id,
          number: e.number,
          amount: e.amount,
          at: e.spentAt,
          status: e.status,
          kind: MoneyKind.generalOut,
          party: items[e.categoryId] ?? '',
          forId: e.categoryId,
          method: 'cash',
          reference: '',
          note: e.description ?? '',
          office: e.representativeId == null,
        ),
      for (final v in await _finance.vouchers())
        (
          id: v.id,
          number: v.number,
          amount: v.amount,
          at: v.paidAt,
          status: v.status,
          kind: MoneyKind.values.firstWhere((k) => k.voucher?.code == v.kind),
          party: customers[v.customerId] ?? suppliers[v.supplierId] ?? items[v.categoryId] ?? '',
          forId: v.customerId ?? v.supplierId ?? v.categoryId!,
          method: v.method,
          reference: v.bankReference ?? '',
          note: v.description ?? '',
          office: true,
        ),
    ]..sort((a, b) => b.at.compareTo(a.at));
  }

  /// Everything that moves money, one press away: with customers and suppliers
  /// on one line, petty cash on the other.
  Widget _actions(Strings s) {
    Widget group(String title, List<MoneyKind> kinds) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: context.type.labelLarge!.copyWith(color: context.k.muted)),
          const SizedBox(height: Space.s),
          Wrap(spacing: Space.s, runSpacing: Space.s, children: [
            for (final kind in kinds)
              OutlinedButton.icon(
                  onPressed: () => _money(kind),
                  icon: Icon(kind.incoming ? Icons.south_west : Icons.north_east,
                      color: kind.incoming ? context.k.good.ink : context.k.bad.ink),
                  label: Text(kind.label(s))),
          ]),
        ]);
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.m),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Wrap(spacing: Space.xl, runSpacing: Space.m, children: [
          group(s.partiesMoney, const [MoneyKind.customerIn, MoneyKind.customerOut, MoneyKind.supplierIn, MoneyKind.supplierOut]),
          group(s.generalMoney, const [MoneyKind.generalIn, MoneyKind.generalOut]),
        ]),
      ),
    );
  }

  Widget _cash(Strings s) => Loaded<List<CashBox>>(
        key: ValueKey(_round),
        load: _finance.boxes,
        builder: (context, boxes, _) {
          String title(CashBox box) => switch (box.kind) {
                'cashbox' => s.mainBox,
                'bank' => s.bankBox,
                _ => '${s.custodyOf} ${box.representative}',
              };
          return SingleChildScrollView(
            padding: pagePadding,
            child: LedgerTable<CashBox>(
              shrink: true,
              rows: boxes,
              onTap: (box) => _entries(title(box), box.id),
              totals: [s.total, money(boxes.fold(0, (sum, b) => sum + b.balance))],
              columns: [
                Col(
                    s.cashboxes,
                    (context, box) => Row(children: [
                          Icon(
                              switch (box.kind) {
                                'cashbox' => Icons.savings_outlined,
                                'bank' => Icons.account_balance_outlined,
                                _ => Icons.person_outline,
                              },
                              size: IconSize.normal,
                              color: context.k.muted),
                          const SizedBox(width: Space.sm),
                          Flexible(
                              child: Text(title(box), style: const TextStyle(fontWeight: FontWeight.w500))),
                        ]),
                    width: 240,
                    flex: 3),
                Col(s.boxBalance, (context, box) => Text(money(box.balance), style: context.type.titleMedium),
                    width: 160, numeric: true),
              ],
            ),
          );
        },
      );

  Future<void> _edit(VoucherLine v) async {
    if (await moneyForm(context, ref, v.kind, old: v)) _reload();
  }

  Future<void> _cancel(VoucherLine v) async {
    final s = Strings.of(context);
    if (await askReason(
        context,
        s.reverseInvoice,
        (r) => switch (v.kind) {
              MoneyKind.customerIn => _finance.reverseCollection(ref.actor, v.id, r),
              MoneyKind.generalOut => _finance.reverseExpense(ref.actor, v.id, r),
              _ => _finance.reverseVoucher(ref.actor, v.id, r),
            })) {
      _reload();
    }
  }

  Widget _voucherList(Strings s) => Loaded<List<VoucherLine>>(
        key: ValueKey(_round),
        load: _vouchers,
        builder: (context, every, reload) {
          final vouchers = [
            for (final v in every)
              if (_general == null || v.kind.general == _general) v
          ];
          return Padding(
            padding: pagePadding,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                  child: Segments<int>(
                      value: _general == null ? 0 : _general! ? 2 : 1,
                      options: {0: s.allVouchers, 1: s.partiesMoney, 2: s.generalMoney},
                      onChanged: (v) => setState(() => _general = v == 0 ? null : v == 2)),
                ),
                TextButton.icon(
                    onPressed: () async {
                      await manageExpenseCategories(context, ref);
                      _reload();
                    },
                    icon: const Icon(Icons.category_outlined),
                    label: Text(s.generalItems)),
              ]),
              const SizedBox(height: Space.s),
              Expanded(
                child: LedgerTable<VoucherLine>(
                  key: ValueKey(_general),
                  rows: vouchers,
                  empty: EmptyState(icon: Icons.receipt_outlined, message: s.noVouchers),
                  onTap: (v) async {
                    final head = await letterheadOf(ref);
                    if (!context.mounted) return;
                    await showDialog<void>(context: context, builder: (_) => _VoucherPaper(v, head: head));
                  },
                  columns: [
                    Col.text(s.number, (v) => code(v.number), width: 130, sortBy: (v) => v.number),
                    Col(
                        s.licType,
                        (context, v) => Row(children: [
                              Icon(v.kind.incoming ? Icons.south_west : Icons.north_east,
                                  size: IconSize.small,
                                  color: v.kind.incoming ? context.k.good.ink : context.k.bad.ink),
                              const SizedBox(width: 6),
                              Flexible(child: Text(v.kind.label(s))),
                            ]),
                        width: 140),
                    Col.text(s.partyOrItem, (v) => v.party, width: 150, flex: 2, sortBy: (v) => v.party),
                    Col.text(s.date, (v) => formatTime(context, v.at), width: 170, muted: true, sortBy: (v) => v.at),
                    Col.text(s.amount, (v) => money(v.amount), width: 110, numeric: true, sortBy: (v) => v.amount),
                    Col(
                        s.condition,
                        (context, v) => v.status == 'posted'
                            ? Row(mainAxisSize: MainAxisSize.min, children: [
                                if (v.office || v.kind == MoneyKind.generalOut)
                                  IconButton(
                                      tooltip: s.editVoucher,
                                      icon: const Icon(Icons.edit_outlined),
                                      onPressed: () => _edit(v)),
                                TextButton(onPressed: () => _cancel(v), child: Text(s.reverseInvoice)),
                              ])
                            : _status(s, v.status),
                        width: 190,
                        flex: 0,
                        numeric: true),
                  ],
                ),
              ),
            ]),
          );
        },
      );

  Widget _settlements(Strings s) => Loaded<List<({DailySettlement settlement, String representative})>>(
        load: ref.services.settlements.history,
        builder: (context, rows, _) => Padding(
          padding: pagePadding,
          child: LedgerTable<({DailySettlement settlement, String representative})>(
            rows: rows,
            empty: EmptyState(icon: Icons.task_alt, message: s.noSettlements),
            columns: [
              Col.text(s.number, (r) => code(r.settlement.number), width: 150, sortBy: (r) => r.settlement.number),
              Col.text(s.representative, (r) => r.representative, width: 150, flex: 2, sortBy: (r) => r.representative),
              Col.text(s.date,
                  (r) => r.settlement.approvedAt == null ? '' : formatTime(context, r.settlement.approvedAt!),
                  width: 170, muted: true),
              Col.text(s.expectedCash, (r) => money(r.settlement.expectedCash), width: 130, numeric: true),
              Col.text(s.actualCash, (r) => money(r.settlement.actualCash ?? 0), width: 130, numeric: true),
              Col(s.cashDifference, (context, r) {
                final difference = (r.settlement.actualCash ?? 0) - r.settlement.expectedCash;
                return difference == 0
                    ? Text('—', style: TextStyle(color: context.k.muted))
                    : StatusBadge(
                        label: money(difference), tone: difference < 0 ? StatusTone.danger : StatusTone.warning);
              }, width: 130, numeric: true),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TabbedPage(
      title: s.navFinance,
      actions: [
        const ExcelButton({ExcelSheet.sales, ExcelSheet.receipts, ExcelSheet.payments}),
        FilledButton.icon(onPressed: _sell, icon: const Icon(Icons.post_add), label: Text(s.newOfficeSale)),
      ],
      tabs: [
        (s.cashboxes, Column(children: [_actions(s), Expanded(child: _cash(s))])),
        (s.invoices, _Invoices(key: ValueKey(_round))),
        (s.vouchers, Column(children: [_actions(s), Expanded(child: _voucherList(s))])),
        (s.settlements, _settlements(s)),
      ],
    );
  }
}

Widget _status(Strings s, String status) => switch (status) {
      'posted' => StatusBadge(label: s.posted, tone: StatusTone.success),
      'reversed' => StatusBadge(label: s.reversed, tone: StatusTone.neutral),
      _ => StatusBadge(label: s.rejected, tone: StatusTone.danger),
    };

class _Invoices extends ConsumerStatefulWidget {
  const _Invoices({super.key});

  @override
  ConsumerState<_Invoices> createState() => _InvoicesState();
}

class _InvoicesState extends ConsumerState<_Invoices> {
  var _search = '';
  var _round = 0;

  Finance get _finance => ref.services.finance;

  Future<void> _show(InvoiceSummary summary) async {
    final s = Strings.of(context);
    final invoice = summary.invoice;
    final lines = await _finance.invoiceLines(invoice.id);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Wrap(spacing: Space.sm, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text('${s.invoiceWord} ${code(invoice.number)}'),
          _status(s, invoice.status),
        ]),
        content: SizedBox(
          width: 620,
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text([summary.customer, if (summary.representative != null) summary.representative!, formatTime(context, invoice.issuedAt)].join(' · '),
                  style: context.type.bodyMedium!.copyWith(color: context.k.muted)),
              const SizedBox(height: Space.m),
              LedgerTable<InvoiceLine>(shrink: true, rows: lines, columns: [
                Col.text(s.product, (l) => l.product, width: 170, flex: 3),
                Col.text(s.quantity, (l) => '${l.quantity} ${l.unit}', width: 90, numeric: true),
                Col.text(s.price, (l) => money(l.price), width: 90, numeric: true),
                Col.text(s.discountWord, (l) => l.discount == 0 ? '—' : money(l.discount), width: 80, numeric: true),
                Col.text(s.total, (l) => money(l.total), width: 100, numeric: true),
              ]),
              const SizedBox(height: Space.s),
              FactRow(s.subtotal, money(invoice.subtotal)),
              if (invoice.discountTotal != 0) FactRow(s.discountWord, money(-invoice.discountTotal)),
              if (invoice.taxTotal != 0) FactRow(s.tax, money(invoice.taxTotal)),
              FactRow(s.total, money(invoice.total), strong: true, last: true),
            ]),
          ),
        ),
        actions: [
          if (invoice.status == 'posted')
            TextButton(
                onPressed: () async {
                  if (await askReason(
                      dialog, s.reverseInvoice, (r) => invoice.representativeId == null
                          ? ref.services.officeInvoices.undo(ref.actor, invoice.id, r)
                          : _finance.reverseInvoice(ref.actor, invoice.id, r),
                      hint: invoice.representativeId == null ? s.undoOfficeSaleHint : null)) {
                    if (dialog.mounted) Navigator.pop(dialog);
                    if (mounted) setState(() => _round++);
                  }
                },
                child: Text(s.reverseInvoice)),
          if (invoice.status == 'posted' && invoice.representativeId == null)
            TextButton(
                onPressed: () async {
                  if (await editOfficeSale(dialog, ref, invoice.id)) {
                    if (dialog.mounted) Navigator.pop(dialog);
                    if (mounted) setState(() => _round++);
                  }
                },
                child: Text(s.editInvoice)),
          TextButton(onPressed: () => Navigator.pop(dialog), child: Text(s.close)),
          FilledButton.icon(
              onPressed: () => printInvoice(dialog, ref, invoice.id),
              icon: const Icon(Icons.visibility_outlined),
              label: Text(s.viewInvoice)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Padding(
      padding: pagePadding,
      child: Column(children: [
        Row(children: [
          Expanded(
            child: SearchField(
                label: s.searchInvoices,
                clearTooltip: s.clearSearch,
                onChanged: (value) => setState(() => _search = value)),
          ),
          if (ref.may(Permission.settingsManage)) ...[
            const SizedBox(width: Space.s),
            OutlinedButton.icon(
                onPressed: () => editPaperHead(context, ref),
                icon: const Icon(Icons.branding_watermark_outlined),
                label: Text(s.paperHead)),
          ],
        ]),
        const SizedBox(height: Space.m),
        Expanded(
          child: Loaded<List<InvoiceSummary>>(
            key: ValueKey((_search, _round)),
            load: () => _finance.invoiceList(search: _search),
            builder: (context, invoices, _) => LedgerTable<InvoiceSummary>(
              rows: invoices,
              onTap: _show,
              empty: _search.isEmpty
                  ? EmptyState(icon: Icons.receipt_long_outlined, message: s.noInvoices)
                  : EmptyState(icon: Icons.search_off, message: s.noMatches, hint: s.noMatchesHint),
              columns: [
                Col.text(s.number, (v) => code(v.invoice.number), width: 170, sortBy: (v) => v.invoice.number),
                Col.text(s.customerWord, (v) => v.customer, width: 160, flex: 2, sortBy: (v) => v.customer),
                Col.text(s.representative, (v) => v.representative ?? s.soldAtOffice, width: 130, muted: true),
                Col.text(s.date, (v) => formatTime(context, v.invoice.issuedAt),
                    width: 170, muted: true, sortBy: (v) => v.invoice.issuedAt),
                Col.text(s.total, (v) => money(v.invoice.total),
                    width: 110, numeric: true, sortBy: (v) => v.invoice.total),
                Col(s.condition, (_, v) => _status(s, v.invoice.status), width: 110, flex: 0),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

/// Takes or pays money. [old] is the voucher being corrected.
Future<bool> moneyForm(BuildContext context, WidgetRef ref, MoneyKind kind,
    {VoucherLine? old, String? forId}) async {
  final services = ref.services;
  final s = Strings.of(context);
  final Map<String, String> choices;
  var balances = const <String, int>{};
  if (kind.general) {
    choices = {
      for (final c in await services.finance.categories(includeArchived: true))
        if (c.archivedAt == null || c.id == old?.forId) c.id: c.nameAr
    };
  } else if (kind.supplier) {
    final known = await services.inventory.supplierList(includeArchived: true);
    // What they owe, as everywhere else: what is owed to them counts below zero.
    balances = {for (final x in known) x.supplier.id: -x.balance};
    choices = {
      for (final x in await services.inventory.sellers()) x.id: x.other ? '${x.name} · ${s.customerWord}' : x.name,
      for (final x in known)
        if (x.supplier.id == old?.forId) x.supplier.id: x.supplier.name,
    };
  } else {
    final known = await services.customers.list(includeArchived: true);
    balances = {for (final c in known) c.customer.id: c.balance};
    choices = {
      for (final c in known)
        if (c.customer.status != 'archived' || c.customer.id == old?.forId) c.customer.id: c.customer.name
    };
  }
  if (!context.mounted) return false;
  return showForm(context, _MoneyDialog(kind, choices: choices, balances: balances, old: old, forId: forId));
}

class _MoneyDialog extends ConsumerStatefulWidget {
  const _MoneyDialog(this.kind, {required this.choices, required this.balances, this.old, this.forId});

  /// Whom it is with, when that is known already.
  final String? forId;
  final MoneyKind kind;
  final Map<String, String> choices;
  final Map<String, int> balances;
  final VoucherLine? old;

  @override
  ConsumerState<_MoneyDialog> createState() => _MoneyState();
}

class _MoneyState extends ConsumerState<_MoneyDialog> {
  late final _amount =
      TextEditingController(text: widget.old == null ? '' : formatHundredths(widget.old!.amount));
  late final _reference = TextEditingController(text: widget.old?.reference);
  late final _note = TextEditingController(text: widget.old?.note);
  final _newItem = TextEditingController();
  late String? _for = widget.old?.forId ?? widget.forId;
  late var _method = widget.old?.method ?? 'cash';

  @override
  void dispose() {
    for (final c in [_amount, _reference, _note, _newItem]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final finance = ref.services.finance, actor = ref.actor, old = widget.old;
    final sum = amount(_amount) ?? 0;
    if (_newItem.text.trim().isNotEmpty) {
      // Kept, so trying again after a refusal does not create it twice.
      _for = await finance.saveCategory(actor, _newItem.text);
      _newItem.clear();
    }
    final forId = _for;
    if (forId == null) throw const RecordException(RecordError.required);
    switch (widget.kind) {
      case MoneyKind.customerIn:
        old == null
            ? await finance.receive(actor,
                customerId: forId, amount: sum, method: _method, reference: _reference.text)
            : await finance.replaceCollection(actor, old.id,
                customerId: forId, amount: sum, method: _method, reference: _reference.text);
      case MoneyKind.generalOut:
        if (old == null) {
          await finance.pay(actor, categoryId: forId, amount: sum, description: _note.text);
        } else if (sum == old.amount) {
          await finance.editExpense(actor, old.id, categoryId: forId, description: _note.text);
        } else {
          await finance.replaceExpense(actor, old.id, categoryId: forId, amount: sum, description: _note.text);
        }
      case final kind:
        old == null
            ? await finance.voucher(actor, kind.voucher!,
                forId: forId, amount: sum, method: _method, reference: _reference.text, description: _note.text)
            : await finance.replaceVoucher(actor, old.id,
                forId: forId, amount: sum, method: _method, reference: _reference.text, description: _note.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final kind = widget.kind, old = widget.old;
    final balance = widget.balances[_for];
    return FormDialog(
      title: old == null ? kind.label(s) : '${kind.label(s)} ${code(old.number)}',
      onSave: _save,
      children: [
        if (old != null && old.office) Text(s.replaceHint, style: TextStyle(color: context.k.muted)),
        if (widget.choices.isNotEmpty || !kind.general)
          Choice<String>(
              label: kind.general
                  ? s.generalItem
                  : kind.supplier
                      ? s.supplier
                      : s.customerWord,
              value: _for,
              options: widget.choices,
              onChanged: (v) => setState(() => _for = v)),
        if (balance != null) FactRow(s.runningBalance, balanceText(s, balance), last: true),
        if (kind.general) field(_newItem, s.newGeneralItem),
        // What a representative spent can only be described again.
        if (old == null || old.office) field(_amount, s.amountWord, number: true),
        if (!kind.general) ...[
          Choice<String>(
              label: s.method,
              value: _method,
              options: {'cash': s.methodCash, 'bank_transfer': s.methodBank, 'wallet': s.wallet, 'instapay': s.instapay},
              onChanged: (v) => setState(() => _method = v!)),
          if (_method != 'cash') field(_reference, _method == 'wallet' ? s.walletReference : s.bankReference),
        ],
        if (kind != MoneyKind.customerIn) field(_note, s.note),
      ],
    );
  }
}

/// A receipt or payment voucher, to be saved as PDF and printed.
class _VoucherPaper extends StatefulWidget {
  const _VoucherPaper(this.voucher, {required this.head});
  final VoucherLine voucher;

  /// Printed at the top: the voucher is theirs, not ours.
  final Letterhead head;

  @override
  State<_VoucherPaper> createState() => _VoucherPaperState();
}

class _VoucherPaperState extends State<_VoucherPaper> {
  final _paper = GlobalKey();

  Future<void> _whatsapp() async {
    final bytes = await paperPdf(_paper.currentContext!.findRenderObject()! as RenderRepaintBoundary);
    if (mounted) await shareWhatsapp(context, '${widget.voucher.number}.pdf', bytes, text: widget.voucher.number);
  }

  Future<void> _print() async {
    final bytes = await paperPdf(_paper.currentContext!.findRenderObject()! as RenderRepaintBoundary);
    if (mounted) await printFile(context, '${widget.voucher.number}.pdf', bytes);
  }

  Future<void> _save() async {
    final s = Strings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // Captured first: the file dialog covers the window.
    final bytes = await paperPdf(_paper.currentContext!.findRenderObject()! as RenderRepaintBoundary);
    final place = await getSaveLocation(suggestedName: '${widget.voucher.number}.pdf');
    if (place == null) return;
    try {
      await File(place.path).writeAsBytes(bytes, flush: true);
      messenger.showSnackBar(SnackBar(content: Text(s.saved)));
    } on FileSystemException catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      messenger.showSnackBar(SnackBar(content: Text(s.unexpectedError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final v = widget.voucher;
    return AlertDialog(
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Paper(boundary: _paper, children: [
            PaperHeading(
                head: widget.head, title: v.kind.label(s)),
            FactRow(s.voucherNo, code(v.number)),
            FactRow(s.date, formatTime(context, v.at)),
            FactRow(
                switch ((v.kind.general, v.kind.incoming)) {
                  (true, true) => s.receivedForItem,
                  (true, false) => s.paidFor,
                  (false, true) => s.receivedFrom,
                  (false, false) => s.paidTo,
                },
                v.party),
            if (v.reference.isNotEmpty) FactRow(s.method, v.reference),
            if (v.note.isNotEmpty) FactRow(s.note, v.note),
            FactRow(s.amountWord, money(v.amount), strong: true, last: true),
            if (v.status == 'reversed') PaperStamp(s.voucherCancelled),
            const SizedBox(height: 36),
            Text('${s.signature}: ____________________'),
            const SizedBox(height: Space.s),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close)),
        OutlinedButton.icon(onPressed: _whatsapp, icon: const Icon(Icons.chat_outlined), label: Text(s.shareWhatsapp)),
        OutlinedButton.icon(onPressed: _save, icon: const Icon(Icons.save_alt), label: Text(s.savePdf)),
        FilledButton.icon(onPressed: _print, icon: const Icon(Icons.print_outlined), label: Text(s.printInvoice)),
      ],
    );
  }
}
