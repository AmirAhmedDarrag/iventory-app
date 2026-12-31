import 'package:flutter/material.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../rep_controller.dart';
import '../screens.dart';
import 'common.dart';

typedef _CartLine = ({SaleLine line, PricedLine priced});

/// Builds one invoice, or delivers [office], which begins with what the office
/// put on it. Pops the invoice id once saved.
class SaleScreen extends StatefulWidget {
  const SaleScreen(this.controller, this.customer, {super.key, this.office});
  final RepController controller;
  final LocalCustomer customer;
  final OfficeInvoice? office;

  @override
  State<SaleScreen> createState() => _SaleState();
}

class _SaleState extends State<SaleScreen> {
  final _search = TextEditingController();
  final _paid = TextEditingController();
  final _cart = <_CartLine>[];
  List<SaleProduct> _found = [];

  /// Null while the customer pays the whole invoice.
  int? get _partial => _paid.text.trim().isEmpty ? null : parseHundredths(_paid.text);

  @override
  void initState() {
    super.initState();
    _find('');
    _fill();
  }

  Future<void> _fill() async {
    final lines = <_CartLine>[];
    for (final office in widget.office?.lines ?? const <OfficeLine>[]) {
      final line = SaleLine(
          productId: office.productId, unitId: office.unitId, quantity: office.quantity, office: office);
      lines.add((line: line, priced: await widget.controller.field.price(widget.customer.id, line)));
    }
    if (mounted && lines.isNotEmpty) setState(() => _cart.addAll(lines));
  }

  /// The customer takes more or less of a line than the office printed.
  Future<void> _change(int index, int by) async {
    final was = _cart[index];
    final quantity = was.line.quantity + by;
    if (quantity < 1) return;
    final line = SaleLine(
        productId: was.line.productId, unitId: was.line.unitId, quantity: quantity, office: was.line.office);
    final priced = await widget.controller.field.price(widget.customer.id, line);
    if (mounted && index < _cart.length && _cart[index] == was) {
      setState(() => _cart[index] = (line: line, priced: priced));
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _paid.dispose();
    super.dispose();
  }

  Future<void> _find(String text) async {
    final found = await widget.controller.field.products(search: text);
    if (mounted && text == _search.text) setState(() => _found = found);
  }

  Future<void> _add(SaleProduct product, {String? unitId}) async {
    final line = await push<Object>(context, _LineForm(widget.controller, widget.customer.id, product, unitId));
    if (line is _CartLine && mounted) {
      _search.clear();
      setState(() => _cart.add(line));
      await _find('');
    }
  }

  /// A barcode names both the product and the unit.
  Future<void> _scan() async {
    final code = await push<String>(context, const BarcodeScanner());
    if (code == null || !mounted) return;
    _search.text = code;
    await _find(code);
    final product = _found.length == 1 ? _found.single : null;
    final unit = product?.units.where((u) => u.barcode == code).firstOrNull;
    if (product != null && unit != null) {
      await _add(product, unitId: unit.id);
    } else if (_found.isEmpty && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(Strings.of(context).barcodeNotFound)));
      _search.clear();
      await _find('');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final totals = InvoiceTotals(_cart.map((l) => l.priced.amounts));
    final paid = _partial ?? 0;
    return FormScreen(
      title: widget.office == null ? s.newSale : '${s.invoiceWord} ${ltr(widget.office!.number)}',
      subtitle: widget.customer.name,
      place: widget.controller.place,
      unsaved: widget.office == null && _cart.isNotEmpty,
      saveLabel: s.saveInvoice,
      summary: _cart.isEmpty
          ? null
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Expanded(child: Text(s.total, style: context.type.titleMedium)),
                Text(money(totals.total), style: context.type.headlineSmall),
              ]),
              if (paid < totals.total)
                Text('${s.remaining}: ${money(totals.total - paid)}',
                    textAlign: TextAlign.end,
                    style: context.type.bodyMedium!.copyWith(color: context.k.warn.ink)),
            ]),
      onSave: () {
        if (_cart.isEmpty) throw const FieldException(FieldError.required, 'line');
        if (_paid.text.trim().isNotEmpty && _partial == null) {
          throw const FieldException(FieldError.invalid);
        }
        return widget.controller.field
            .sell(
                customerId: widget.customer.id,
                lines: [for (final l in _cart) l.line],
                paid: paid,
                preparedId: widget.office?.id);
      },
      children: (context, setForm) => [
        if (widget.office case final office?) ...[
          NoticeBar(s.deliverInvoiceHint),
          if (office.note != null) Text(office.note!),
        ],
        if (_cart.isNotEmpty) ...[
          Text('${s.cartWord} (${_cart.length})', style: context.type.titleSmall),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              for (final (i, item) in _cart.indexed) ...[
                if (i > 0) const Divider(),
                ListTile(
                  contentPadding: const EdgeInsetsDirectional.only(start: Space.m, end: Space.xs),
                  title: Text(item.priced.product.name),
                  subtitle: Text([
                    '${item.line.quantity} ${item.priced.unit.name} × ${money(item.priced.unitPrice)}',
                    if (item.priced.amounts.discount > 0) '${s.discount} ${money(item.priced.amounts.discount)}',
                  ].join(' · ')),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (item.line.office != null) ...[
                      IconButton(
                          tooltip: s.fewer, onPressed: () => _change(i, -1), icon: const Icon(Icons.remove)),
                      IconButton(tooltip: s.increase, onPressed: () => _change(i, 1), icon: const Icon(Icons.add)),
                    ],
                    Text(money(item.priced.amounts.total), style: context.type.titleSmall),
                    IconButton(
                        tooltip: s.remove,
                        onPressed: () => setState(() => _cart.removeAt(i)),
                        icon: const Icon(Icons.close)),
                  ]),
                ),
              ],
            ]),
          ),
          TextField(
            controller: _paid,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
                labelText: s.paidNow,
                hintText: s.paidNothing,
                helperText: _paid.text.trim().isEmpty ? '${s.paidNothing} · ${s.payAll}: ${money(totals.total)}' : null),
            onChanged: (_) => setState(() {}),
          ),
          if (totals.discount > 0 || totals.tax > 0)
            Column(children: [
              FactRow(s.subtotal, money(totals.subtotal)),
              if (totals.discount > 0) FactRow(s.discount, money(totals.discount)),
              if (totals.tax > 0) FactRow(s.tax, money(totals.tax), last: true),
            ]),
        ],
        Row(children: [
          Expanded(
            child: SearchField(
                label: s.findProduct, clearTooltip: s.clearSearch, controller: _search, onChanged: _find),
          ),
          const SizedBox(width: Space.s),
          IconButton.filled(
              // The theme's icon colour is for icons on paper, not on a filled button.
              style: IconButton.styleFrom(foregroundColor: context.k.onAction),
              tooltip: s.scanCode,
              onPressed: _scan,
              icon: const Icon(Icons.qr_code_scanner)),
        ]),
        if (_found.isEmpty)
          Text(_search.text.isEmpty ? s.noStock : s.noMatches, style: TextStyle(color: context.k.muted)),
        // Enough to pick from; typing narrows it down.
        Column(children: [
          for (final (i, product) in _found.take(_search.text.isEmpty ? 8 : 20).indexed) ...[
            if (i > 0) const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(product.name),
              subtitle: Text('${ltr(product.sku)} · ${s.available} ${product.available}'),
              trailing: Icon(Icons.add_circle_outline, color: context.k.action),
              onTap: () => _add(product),
            ),
          ],
        ]),
      ],
    );
  }
}

class _LineForm extends StatefulWidget {
  const _LineForm(this.controller, this.customerId, this.product, this.unitId);
  final RepController controller;
  final String customerId;
  final SaleProduct product;
  final String? unitId;

  @override
  State<_LineForm> createState() => _LineFormState();
}

class _LineFormState extends State<_LineForm> {
  final _quantity = TextEditingController(text: '1');
  final _discount = TextEditingController();
  final _price = TextEditingController();
  late String _unit = widget.unitId ??
      (widget.product.units.where((u) => u.isDefault).firstOrNull ?? widget.product.units.first).id;
  int? _list;

  /// What the office allows this representative.
  LocalUserData? _terms;

  @override
  void initState() {
    super.initState();
    _quote();
    final db = widget.controller.field.db;
    db.select(db.localUser).getSingleOrNull().then((user) {
      if (mounted) setState(() => _terms = user);
    });
  }

  @override
  void dispose() {
    _quantity.dispose();
    _discount.dispose();
    _price.dispose();
    super.dispose();
  }

  /// Shows what the rules would charge for this unit and quantity.
  Future<void> _quote() async {
    int? amount;
    try {
      amount = (await widget.controller.field
              .priceOf(_unit, customerId: widget.customerId, quantity: parseCount(_quantity) ?? 1))
          .amount;
    } on FieldException {
      amount = null;
    }
    if (mounted) setState(() => _list = amount);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormScreen(
      title: widget.product.name,
      saveLabel: s.addToCart,
      onSave: () async {
        final quantity = parseCount(_quantity);
        final discount = parseMoney(_discount);
        final price = _price.text.trim().isEmpty ? null : parseHundredths(_price.text);
        if (quantity == null || discount == null || (_price.text.trim().isNotEmpty && price == null)) {
          throw const FieldException(FieldError.invalid);
        }
        final line = SaleLine(
            productId: widget.product.id, unitId: _unit, quantity: quantity, discount: discount, price: price);
        return (line: line, priced: await widget.controller.field.price(widget.customerId, line));
      },
      children: (_, _) => [
        FactRow(s.available, '${widget.product.available}'),
        if (widget.product.units.length > 1)
          Segments<String>(
              value: _unit,
              options: {for (final u in widget.product.units) u.id: u.name},
              onChanged: (v) {
                setState(() => _unit = v);
                _quote();
              }),
        Row(children: [
          IconButton.outlined(
              tooltip: s.fewer, onPressed: () => _step(-1), icon: const Icon(Icons.remove)),
          const SizedBox(width: Space.s),
          Expanded(child: input(_quantity, s.quantity, number: true, onChanged: (_) => _quote())),
          const SizedBox(width: Space.s),
          IconButton.outlined(tooltip: s.increase, onPressed: () => _step(1), icon: const Icon(Icons.add)),
        ]),
        if (_list == null)
          NoticeBar(s.errNoPrice, tone: StatusTone.warning)
        else
          FactRow('${s.price} · ${_name(_unit)}', money(_list!), strong: true, last: true),
        input(_discount, s.discount,
            number: true,
            helper: _terms == null ? null : '${s.maxDiscount} ${formatHundredths(_terms!.maxDiscountBp)}'),
        // Shown only to those the office lets change it.
        if (_terms?.mayOverridePrice == 1) input(_price, s.otherPrice, number: true),
      ],
    );
  }

  String _name(String unitId) => widget.product.units.firstWhere((u) => u.id == unitId).name;

  void _step(int by) {
    final next = (parseCount(_quantity) ?? 0) + by;
    if (next < 1) return;
    _quantity.text = '$next';
    _quote();
  }
}
