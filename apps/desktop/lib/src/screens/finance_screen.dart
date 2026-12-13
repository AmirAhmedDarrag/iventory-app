import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'approvals_screen.dart';
import 'common.dart';
import 'other_screens.dart';

typedef _Voucher = ({
  String id,
  String number,
  int amount,
  int at,
  String status,
  bool expense,
  String party,
  String note,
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

  Future<void> _entries(String title, String boxId) async {
    final s = Strings.of(context);
    final entries = await _finance.entries(boxId);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 420,
          child: entries.isEmpty
              ? Text(s.noTransactions)
              : ListView(shrinkWrap: true, children: [
                  for (final e in entries)
                    ListTile(
                      dense: true,
                      title: Text('\u2066${e.number}\u2069'),
                      subtitle: Text(formatTime(context, e.at)),
                      trailing: Text(money(e.amount)),
                    ),
                ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close))],
      ),
    );
  }

  Future<List<_Voucher>> _vouchers() async {
    final customers = {for (final c in await ref.services.customers.list()) c.customer.id: c.customer.name};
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
        ),
    ]..sort((a, b) => b.at.compareTo(a.at));
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return DefaultTabController(
      length: 4,
      child: Column(children: [
        TabBar(tabs: [Tab(text: s.cashboxes), Tab(text: s.invoices), Tab(text: s.vouchers), Tab(text: s.settlements)]),
        Expanded(
          child: TabBarView(children: [
            Loaded<List<CashBox>>(
              key: ValueKey(_round),
              load: _finance.boxes,
              builder: (context, boxes, _) => ListView(padding: const EdgeInsets.all(Space.l), children: [
                Wrap(spacing: Space.m, children: [
                  FilledButton.icon(
                      onPressed: _receipt, icon: const Icon(Icons.south_west), label: Text(s.receiptVoucher)),
                  OutlinedButton.icon(
                      onPressed: _payment, icon: const Icon(Icons.north_east), label: Text(s.paymentVoucher)),
                ]),
                const SizedBox(height: Space.m),
                for (final box in boxes)
                  Builder(builder: (context) {
                    final title = switch (box.kind) {
                      'cashbox' => s.mainBox,
                      'bank' => s.bankBox,
                      _ => '${s.custodyOf} ${box.representative}',
                    };
                    return Card(
                      child: ListTile(
                        title: Text(title),
                        trailing: Text(money(box.balance), style: Theme.of(context).textTheme.titleMedium),
                        onTap: () => _entries(title, box.id),
                      ),
                    );
                  }),
              ]),
            ),
            Loaded<List<SalesInvoice>>(
              load: _finance.invoices,
              builder: (context, invoices, reload) => invoices.isEmpty
                  ? EmptyState(icon: Icons.receipt_long_outlined, message: s.noInvoices)
                  : ListView(padding: const EdgeInsets.all(Space.l), children: [
                      for (final invoice in invoices)
                        ListTile(
                          title: Text('\u2066${invoice.number}\u2069 · ${money(invoice.total)}'),
                          subtitle: Text([
                            formatTime(context, invoice.issuedAt),
                            switch (invoice.status) {
                              'posted' => s.posted,
                              'reversed' => s.reversed,
                              _ => s.rejected,
                            },
                          ].join(' · ')),
                          trailing: invoice.status != 'posted'
                              ? null
                              : TextButton(
                                  onPressed: () async {
                                    if (await askReason(context, s.reverseInvoice,
                                        (r) => _finance.reverseInvoice(ref.actor, invoice.id, r))) {
                                      reload();
                                    }
                                  },
                                  child: Text(s.reverseInvoice)),
                        ),
                    ]),
            ),
            Loaded<List<_Voucher>>(
              load: _vouchers,
              builder: (context, vouchers, reload) => vouchers.isEmpty
                  ? EmptyState(icon: Icons.receipt_outlined, message: s.noVouchers)
                  : ListView(padding: const EdgeInsets.all(Space.l), children: [
                      for (final v in vouchers)
                        ListTile(
                          title: Text('\u2066${v.number}\u2069 · ${money(v.amount)}'),
                          subtitle: Text([
                            v.expense ? s.paymentVoucher : s.receiptVoucher,
                            formatTime(context, v.at),
                            v.status == 'reversed' ? s.reversed : s.posted,
                          ].join(' · ')),
                          onTap: () => showDialog<void>(context: context, builder: (_) => _VoucherPaper(v)),
                          trailing: v.status != 'posted'
                              ? null
                              : TextButton(
                                  onPressed: () async {
                                    if (await askReason(
                                        context,
                                        s.reverseInvoice,
                                        (r) => v.expense
                                            ? _finance.reverseExpense(ref.actor, v.id, r)
                                            : _finance.reverseCollection(ref.actor, v.id, r))) {
                                      reload();
                                    }
                                  },
                                  child: Text(s.reverseInvoice)),
                        ),
                    ]),
            ),
            Loaded<List<({DailySettlement settlement, String representative})>>(
              load: ref.services.settlements.history,
              builder: (context, rows, _) => rows.isEmpty
                  ? EmptyState(icon: Icons.task_alt, message: s.noSettlements)
                  : ListView(padding: const EdgeInsets.all(Space.l), children: [
                      for (final row in rows)
                        ListTile(
                          title: Text('\u2066${row.settlement.number}\u2069 · ${row.representative}'),
                          subtitle: Text([
                            if (row.settlement.approvedAt != null)
                              formatTime(context, row.settlement.approvedAt!),
                            '${s.expectedCash} ${money(row.settlement.expectedCash)}',
                            '${s.actualCash} ${money(row.settlement.actualCash ?? 0)}',
                          ].join(' · ')),
                        ),
                    ]),
            ),
          ]),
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
            label: '',
            value: _method,
            options: {'cash': s.methodCash, 'bank_transfer': s.methodBank},
            onChanged: (v) => setState(() => _method = v!)),
        if (_method == 'bank_transfer') field(_reference, s.bankReference),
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
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: s.paymentVoucher,
      onSave: () async {
        final finance = ref.services.finance;
        final value = amount(_amount) ?? 0;
        final category = _newCategory.text.trim().isNotEmpty
            ? await finance.saveCategory(ref.actor, _newCategory.text)
            : _category;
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
  const _VoucherPaper(this.voucher);
  final _Voucher voucher;

  @override
  State<_VoucherPaper> createState() => _VoucherPaperState();
}

class _VoucherPaperState extends State<_VoucherPaper> {
  final _paper = GlobalKey();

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
            Center(child: Text(s.appName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20))),
            Center(child: Text(v.expense ? s.paymentVoucher : s.receiptVoucher)),
            const Divider(),
            Text('${s.voucherNo}: \u2066${v.number}\u2069'),
            Text(formatTime(context, v.at)),
            Text('${v.expense ? s.paidFor : s.receivedFrom}: ${v.party}'),
            if (v.note.isNotEmpty) Text(v.note),
            Text('${s.amountWord}: ${money(v.amount)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            if (v.status == 'reversed')
              Text(s.voucherCancelled, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 32),
            Text('${s.signature}: ____________'),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close)),
        FilledButton(onPressed: _save, child: Text(s.savePdf)),
      ],
    );
  }
}
