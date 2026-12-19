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
import 'office_invoice.dart';
import 'other_screens.dart';
import 'paper_head.dart';

typedef _Voucher = ({
  String id,
  String number,
  int amount,
  int at,
  String status,
  bool expense,
  String party,
  String note,
  String categoryId,
});

class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceState();
}

class _FinanceState extends ConsumerState<FinanceScreen> {
  var _round = 0;

  void _reload() => setState(() => _round++);
  Finance get _finance => ref.services.finance;

  Future<void> _receipt() async {
    final customers = await ref.services.customers.list();
    if (!mounted) return;
    final dialog = _ReceiptDialog(customers: {for (final c in customers) c.customer.id: c.customer.name});
    if (await showForm(context, dialog)) _reload();
  }

  Future<void> _payment() async {
    final categories = await _finance.categories();
    if (!mounted) return;
    final dialog = _PaymentDialog(categories: {for (final c in categories) c.id: c.nameAr});
    if (await showForm(context, dialog)) _reload();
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

  Future<List<_Voucher>> _vouchers() async {
    final customers = {for (final c in await ref.services.customers.list(includeArchived: true)) c.customer.id: c.customer.name};
    final categories = {for (final c in await _finance.categories()) c.id: c.nameAr};
    return [
      for (final c in await _finance.collections())
        (
          id: c.id,
          number: c.number,
          amount: c.amount,
          at: c.collectedAt,
          status: c.status,
          expense: false,
          party: customers[c.customerId] ?? '',
          note: c.bankReference ?? '',
          categoryId: '',
        ),
      for (final e in await _finance.expenses())
        (
          id: e.id,
          number: e.number,
          amount: e.amount,
          at: e.spentAt,
          status: e.status,
          expense: true,
          party: categories[e.categoryId] ?? '',
          note: e.description ?? '',
          categoryId: e.categoryId,
        ),
    ]..sort((a, b) => b.at.compareTo(a.at));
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

  Future<void> _editExpense(_Voucher v) async {
    final s = Strings.of(context);
    final categories = {for (final c in await _finance.categories()) c.id: c.nameAr};
    if (!mounted) return;
    final description = TextEditingController(text: v.note);
    var category = categories.containsKey(v.categoryId) ? v.categoryId : null;
    final done = await showForm(
        context,
        StatefulBuilder(
            builder: (context, setState) => FormDialog(
                  title: '${s.editExpense} ${code(v.number)}',
                  onSave: () async {
                    if (category == null) throw const RecordException(RecordError.required, 'category');
                    await _finance.editExpense(ref.actor, v.id, categoryId: category!, description: description.text);
                  },
                  children: [
                    Choice<String>(
                        label: s.category,
                        value: category,
                        options: categories,
                        onChanged: (c) => setState(() => category = c)),
                    field(description, s.description),
                  ],
                )));
    description.dispose();
    if (done) _reload();
  }

  Widget _voucherList(Strings s) => Loaded<List<_Voucher>>(
        key: ValueKey(_round),
        load: _vouchers,
        builder: (context, vouchers, reload) => Padding(
          padding: pagePadding,
          child: LedgerTable<_Voucher>(
            rows: vouchers,
            empty: EmptyState(icon: Icons.receipt_outlined, message: s.noVouchers),
            onTap: (v) async {
              final head = await letterheadOf(ref);
              if (!context.mounted) return;
              await showDialog<void>(
                  context: context, builder: (_) => _VoucherPaper(v, head: head));
            },
            columns: [
              Col.text(s.number, (v) => code(v.number), width: 150, sortBy: (v) => v.number),
              Col(
                  s.licType,
                  (context, v) => Row(children: [
                        Icon(v.expense ? Icons.north_east : Icons.south_west,
                            size: IconSize.small,
                            color: v.expense ? context.k.bad.ink : context.k.good.ink),
                        const SizedBox(width: 6),
                        Flexible(child: Text(v.expense ? s.paymentVoucher : s.receiptVoucher)),
                      ]),
                  width: 130),
              Col.text(s.customerOrExpense, (v) => v.party, width: 150, flex: 2, sortBy: (v) => v.party),
              Col.text(s.date, (v) => formatTime(context, v.at), width: 170, muted: true, sortBy: (v) => v.at),
              Col.text(s.amount, (v) => money(v.amount), width: 110, numeric: true, sortBy: (v) => v.amount),
              Col(
                  s.condition,
                  (context, v) => v.status == 'posted'
                      ? Row(mainAxisSize: MainAxisSize.min, children: [
                          if (v.expense)
                            IconButton(
                                tooltip: s.editExpense,
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _editExpense(v)),
                          TextButton(
                          onPressed: () async {
                            if (await askReason(
                                context,
                                s.reverseInvoice,
                                (r) => v.expense
                                    ? _finance.reverseExpense(ref.actor, v.id, r)
                                    : _finance.reverseCollection(ref.actor, v.id, r))) {
                              _reload();
                            }
                          },
                          child: Text(s.reverseInvoice)),
                        ])
                      : _status(s, v.status),
                  width: 190,
                  flex: 0,
                  numeric: true),
            ],
          ),
        ),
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
        OutlinedButton.icon(
            onPressed: _payment, icon: const Icon(Icons.north_east), label: Text(s.paymentVoucher)),
        OutlinedButton.icon(
            onPressed: _receipt, icon: const Icon(Icons.south_west), label: Text(s.receiptVoucher)),
        FilledButton.icon(onPressed: _sell, icon: const Icon(Icons.post_add), label: Text(s.newOfficeSale)),
      ],
      tabs: [
        (s.cashboxes, _cash(s)),
        (s.invoices, _Invoices(key: ValueKey(_round))),
        (s.vouchers, _voucherList(s)),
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

class _ReceiptDialog extends ConsumerStatefulWidget {
  const _ReceiptDialog({required this.customers});
  final Map<String, String> customers;

  @override
  ConsumerState<_ReceiptDialog> createState() => _ReceiptState();
}

class _ReceiptState extends ConsumerState<_ReceiptDialog> {
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  String? _customer;
  var _method = 'cash';

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: s.receiptVoucher,
      onSave: () async {
        final customer = _customer;
        if (customer == null) throw const RecordException(RecordError.required);
        await ref.services.finance.receive(ref.actor,
            customerId: customer, amount: amount(_amount) ?? 0, method: _method, reference: _reference.text);
      },
      children: [
        Choice<String>(
            label: s.customerWord,
            value: _customer,
            options: widget.customers,
            onChanged: (v) => setState(() => _customer = v)),
        field(_amount, s.amountWord, number: true),
        Choice<String>(
            label: s.method,
            value: _method,
            options: {'cash': s.methodCash, 'bank_transfer': s.methodBank, 'wallet': s.wallet, 'instapay': s.instapay},
            onChanged: (v) => setState(() => _method = v!)),
        if (_method != 'cash') field(_reference, _method == 'wallet' ? s.walletReference : s.bankReference),
      ],
    );
  }
}

class _PaymentDialog extends ConsumerStatefulWidget {
  const _PaymentDialog({required this.categories});
  final Map<String, String> categories;

  @override
  ConsumerState<_PaymentDialog> createState() => _PaymentState();
}

class _PaymentState extends ConsumerState<_PaymentDialog> {
  final _amount = TextEditingController();
  final _description = TextEditingController();
  final _newCategory = TextEditingController();
  String? _category;

  @override
  void dispose() {
    for (final c in [_amount, _description, _newCategory]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: s.paymentVoucher,
      onSave: () async {
        final finance = ref.services.finance;
        final value = amount(_amount) ?? 0;
        if (_newCategory.text.trim().isNotEmpty) {
          // Kept, so trying again after a refusal does not create it twice.
          _category = await finance.saveCategory(ref.actor, _newCategory.text);
          _newCategory.clear();
        }
        final category = _category;
        if (category == null) throw const RecordException(RecordError.required);
        await finance.pay(ref.actor, categoryId: category, amount: value, description: _description.text);
      },
      children: [
        if (widget.categories.isNotEmpty)
          Choice<String>(
              label: s.category,
              value: _category,
              options: widget.categories,
              onChanged: (v) => setState(() => _category = v)),
        field(_newCategory, s.newCategory),
        field(_amount, s.amountWord, number: true),
        field(_description, s.note),
      ],
    );
  }
}

/// A receipt or payment voucher, to be saved as PDF and printed.
class _VoucherPaper extends StatefulWidget {
  const _VoucherPaper(this.voucher, {required this.head});
  final _Voucher voucher;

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
                head: widget.head, title: v.expense ? s.paymentVoucher : s.receiptVoucher),
            FactRow(s.voucherNo, code(v.number)),
            FactRow(s.date, formatTime(context, v.at)),
            FactRow(v.expense ? s.paidFor : s.receivedFrom, v.party),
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
