import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../rep_controller.dart';
import 'common.dart';

/// Base class for the small forms: text controllers that are disposed together.
abstract class _FieldForm<T extends StatefulWidget> extends State<T> {
  final _controllers = <TextEditingController>[];
  TextEditingController text([String? value]) {
    final c = TextEditingController(text: value);
    _controllers.add(c);
    return c;
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }
}

class CustomerForm extends StatefulWidget {
  const CustomerForm(this.controller, {super.key});
  final RepController controller;
  @override
  State<CustomerForm> createState() => _CustomerFormState();
}

class _CustomerFormState extends _FieldForm<CustomerForm> {
  late final _name = text(), _phone = text(), _address = text();

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormScreen(
      title: s.newCustomer,
      place: widget.controller.place,
      onSave: () => widget.controller.field
          .requestCustomer(name: _name.text, phone: _phone.text, address: _address.text),
      children: (_, _) => [
        NoticeBar(s.newCustomerHint),
        input(_name, s.name, autofocus: true),
        input(_phone, s.phone, phone: true),
        input(_address, s.address),
      ],
    );
  }
}

class CollectForm extends StatefulWidget {
  const CollectForm(this.controller, this.customer, {super.key});
  final RepController controller;
  final FieldCustomer customer;
  @override
  State<CollectForm> createState() => _CollectFormState();
}

class _CollectFormState extends _FieldForm<CollectForm> {
  late final _amount = text(), _reference = text();
  var _method = 'cash';

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final balance = widget.customer.balance;
    return FormScreen(
      title: s.collect,
      place: widget.controller.place,
      subtitle: widget.customer.customer.name,
      onSave: () => widget.controller.field.collect(
          customerId: widget.customer.customer.id,
          amount: parseMoney(_amount) ?? 0,
          method: _method,
          reference: _reference.text),
      children: (_, setState) => [
        FactRow(balance < 0 ? s.customerCredit : s.balance, money(balance.abs()), strong: true, last: true),
        input(_amount, s.amount, number: true, autofocus: true),
        if (balance > 0)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
                onPressed: () => _amount.text = formatHundredths(balance), child: Text(s.collectAll)),
          ),
        dropdown(context, s.method, _method, {'cash': s.cash, 'bank_transfer': s.bankTransfer, 'wallet': s.wallet, 'instapay': s.instapay},
            (v) => setState(() => _method = v ?? _method)),
        if (_method != 'cash') input(_reference, _method == 'wallet' ? s.walletReference : s.bankReference),
      ],
    );
  }
}

class ExpenseForm extends StatefulWidget {
  const ExpenseForm(this.controller, {super.key});
  final RepController controller;
  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends _FieldForm<ExpenseForm> {
  late final _amount = text(), _description = text();
  final _photos = <String>[];
  Map<String, String> _categories = {};
  String? _category;

  @override
  void initState() {
    super.initState();
    widget.controller.field.expenseCategories().then((rows) {
      if (mounted) setState(() => _categories = {for (final c in rows) c.id: c.nameAr});
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormScreen(
      title: s.newExpense,
      place: widget.controller.place,
      onSave: () async {
        if (_category == null) throw const FieldException(FieldError.required);
        return widget.controller.field.addExpense(
            categoryId: _category!,
            amount: parseMoney(_amount) ?? 0,
            description: _description.text,
            photos: _photos);
      },
      children: (_, setForm) => [
        dropdown(context, s.category, _category, _categories, (v) => _category = v),
        input(_amount, s.amount, number: true),
        input(_description, s.description),
        PhotoPicker(_photos, onChanged: () => setForm(() {})),
      ],
    );
  }
}

class CheckOutForm extends StatefulWidget {
  const CheckOutForm(this.controller, this.visitId, {super.key});
  final RepController controller;
  final String visitId;
  @override
  State<CheckOutForm> createState() => _CheckOutState();
}

class _CheckOutState extends _FieldForm<CheckOutForm> {
  late final _reason = text(), _note = text();
  final _photos = <String>[];
  var _outcome = 'sale';

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormScreen(
      title: s.checkOut,
      place: widget.controller.place,
      onSave: () => widget.controller.field.checkOut(widget.visitId,
          outcome: _outcome, reason: _reason.text, note: _note.text, photos: _photos),
      children: (_, setForm) => [
        dropdown(context,
            s.outcome,
            _outcome,
            {
              'sale': s.outcomeSale,
              'no_sale': s.outcomeNoSale,
              'closed': s.outcomeClosed,
              'not_visited': s.outcomeNotVisited,
            },
            (v) => setForm(() => _outcome = v ?? _outcome)),
        if (_outcome != 'sale') input(_reason, s.reason),
        input(_note, s.note),
        PhotoPicker(_photos, onChanged: () => setForm(() {})),
      ],
    );
  }
}

class ReturnForm extends StatefulWidget {
  const ReturnForm(this.controller, this.customerId, {super.key});
  final RepController controller;
  final String customerId;
  @override
  State<ReturnForm> createState() => _ReturnFormState();
}

class _ReturnFormState extends _FieldForm<ReturnForm> {
  late final _quantity = text(), _reason = text();
  final _photos = <String>[];
  final _lines = <ReturnLine>[];
  Map<String, String> _invoices = {};
  Map<String, String> _all = {};
  Map<String, String> _products = {};
  String _invoice = '';
  String? _product;
  var _condition = 'sellable';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final field = widget.controller.field;
    final activity = await field.activity(customerId: widget.customerId);
    final products = await field.products(inStockOnly: false);
    if (!mounted) return;
    setState(() {
      _invoices = {
        for (final a in activity)
          if (a.kind == 'invoice') a.id: '${ltr(a.number)} · ${money(a.amount)}'
      };
      _products = _all = {for (final p in products) p.id: p.name};
    });
  }

  Future<void> _choose(String id) async {
    final sale = id.isEmpty ? null : await widget.controller.field.invoice(id);
    if (!mounted) return;
    setState(() {
      _invoice = id;
      _product = null;
      _lines.clear();
      _products = sale == null
          ? _all
          : {for (final item in sale.items) item.productId: item.productNameSnapshot};
    });
  }

  /// Quantities are in pieces: that is how goods come back.
  ReturnLine? get _current {
    final quantity = parseCount(_quantity);
    if (_product == null || quantity == null || quantity < 1) return null;
    return (productId: _product!, quantity: quantity, reason: _reason.text, condition: _condition);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormScreen(
      title: s.returnGoods,
      place: widget.controller.place,
      unsaved: _lines.isNotEmpty,
      onSave: () {
        // A line typed but not added still counts.
        final lines = [..._lines, ?_current];
        // Something typed that does not make a line must not be lost silently.
        if (_current == null && (lines.isEmpty || _quantity.text.trim().isNotEmpty)) {
          throw const FieldException(FieldError.required, 'line');
        }
        return widget.controller.field.takeReturn(
            customerId: widget.customerId,
            invoiceId: _invoice.isEmpty ? null : _invoice,
            lines: lines,
            photos: _photos);
      },
      children: (_, setForm) => [
        dropdown(context, s.fromInvoice, _invoice, {'': s.withoutInvoice, ..._invoices}, (v) => _choose(v ?? '')),
        for (final (i, line) in _lines.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_all[line.productId] ?? ''),
            subtitle: Text(line.reason),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('${line.quantity}'),
              IconButton(
                  tooltip: s.remove,
                  onPressed: () => setForm(() => _lines.removeAt(i)),
                  icon: const Icon(Icons.close)),
            ]),
          ),
        dropdown(context, s.product, _product, _products, (v) => _product = v),
        input(_quantity, s.quantityBase, number: true),
        dropdown(context,
            s.goodsCondition,
            _condition,
            {'sellable': s.conditionGood, 'damaged': s.bucketDamaged, 'expired': s.bucketExpired},
            (v) => _condition = v ?? _condition),
        input(_reason, s.reason),
        OutlinedButton.icon(
            onPressed: () {
              final line = _current;
              if (line == null || line.reason.trim().isEmpty) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                      SnackBar(content: Text(line == null ? s.incompleteLine : '${s.reason}: ${s.errRequired}')));
                return;
              }
              setForm(() {
                _lines.add(line);
                _product = null;
                _quantity.clear();
              });
            },
            icon: const Icon(Icons.add),
            label: Text(s.addReturnLine)),
        PhotoPicker(_photos, onChanged: () => setForm(() {})),
      ],
    );
  }
}

class ConfirmLoadForm extends StatefulWidget {
  const ConfirmLoadForm(this.controller, this.load, {super.key});
  final RepController controller;
  final LocalDispatchOrder load;
  @override
  State<ConfirmLoadForm> createState() => _ConfirmLoadState();
}

class _ConfirmLoadState extends _FieldForm<ConfirmLoadForm> {
  late final _note = text();

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final items = (jsonDecode(widget.load.itemsJson) as List).cast<Map<String, Object?>>();
    return FormScreen(
      title: s.confirmLoad,
      place: widget.controller.place,
      subtitle: ltr(widget.load.number),
      saveLabel: s.confirm,
      onSave: () => widget.controller.field.confirmLoad(widget.load.id, note: _note.text),
      children: (_, _) => [
        for (final item in items)
          FactRow(item['name']! as String, '${item['quantity']}'),
        input(_note, s.differenceNote),
      ],
    );
  }
}

/// The count the representative takes at the end of a trip.
class SettlementForm extends StatefulWidget {
  const SettlementForm(this.controller, {super.key});
  final RepController controller;
  @override
  State<SettlementForm> createState() => _SettlementFormState();
}

class _SettlementFormState extends _FieldForm<SettlementForm> {
  late final _cash = text(), _note = text();
  final _counts = <String, TextEditingController>{};
  late final Future<(List<CustodyLine>, int)> _data = () async {
    final field = widget.controller.field;
    return (await field.custody(), await field.cashHeld());
  }();

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FutureBuilder<(List<CustodyLine>, int)>(
      future: _data,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null) return const Scaffold(body: Waiting());
        final (lines, expected) = data;
        return FormScreen(
          title: s.sendSettlement,
          place: widget.controller.place,
          saveLabel: s.confirm,
          onSave: () {
            // An empty field is a question not answered, not a zero.
            final cash = parseHundredths(_cash.text);
            if (cash == null) throw const FieldException(FieldError.required, 'cash');
            return widget.controller.field.submitSettlement(
                actualCash: cash,
                counted: {
                  for (final line in lines)
                    if (parseCount(_counts[line.batchId]!) case final int counted) line.batchId: counted
                },
                note: _note.text);
          },
          children: (_, _) => [
            Text(s.fillCounts, style: TextStyle(color: context.k.muted)),
            for (final line in lines)
              input(_counts.putIfAbsent(line.batchId, text),
                  '${line.name}${line.batchNo == '-' ? '' : ' (${line.batchNo})'}', number: true),
            const Divider(),
            FactRow(s.byYourPhone, money(expected), last: true),
            input(_cash, s.cashToHandOver, number: true),
            input(_note, s.note),
          ],
        );
      },
    );
  }
}

class ReplyForm extends StatefulWidget {
  const ReplyForm(this.controller, this.activity, {super.key});
  final RepController controller;
  final Activity activity;
  @override
  State<ReplyForm> createState() => _ReplyFormState();
}

class _ReplyFormState extends _FieldForm<ReplyForm> {
  late final _text = text();

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormScreen(
      title: s.replyWord,
      saveLabel: s.confirm,
      onSave: () => widget.controller.field.replyClarification(widget.activity.opId, _text.text),
      children: (_, _) => [
        NoticeBar('${s.officeAsks}: ${widget.activity.reason ?? ''}', tone: StatusTone.warning),
        input(_text, s.yourReply, autofocus: true),
      ],
    );
  }
}
