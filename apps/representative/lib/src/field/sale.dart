import 'package:flutter/material.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../rep_controller.dart';
import '../screens.dart';
import 'common.dart';

typedef _CartLine = ({SaleLine line, PricedLine priced});

/// Builds one invoice. Pops the invoice id once saved.
class SaleScreen extends StatefulWidget {
  const SaleScreen(this.controller, this.customer, {super.key});
  final RepController controller;
  final LocalCustomer customer;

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
    if (product != null && unit != null) await _add(product, unitId: unit.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final totals = InvoiceTotals(_cart.map((l) => l.priced.amounts));
    final paid = _partial ?? totals.total;
    return FormScreen(
      title: '${s.newSale} · ${widget.customer.name}',
      saveLabel: '${s.saveInvoice} · ${money(totals.total)}',
      onSave: () {
        if (_paid.text.trim().isNotEmpty && _partial == null) {
          throw const FieldException(FieldError.invalid);
        }
        return widget.controller.field
            .sell(customerId: widget.customer.id, lines: [for (final l in _cart) l.line], paid: paid);
      },
      children: (context, setForm) => [
        Row(children: [
          Expanded(
            child: TextField(
              controller: _search,
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: s.findProduct),
              onChanged: _find,
            ),
          ),
          const SizedBox(width: Space.s),
          IconButton.filled(tooltip: s.scanCode, onPressed: _scan, icon: const Icon(Icons.qr_code_scanner)),
        ]),
        // Enough to pick from; typing narrows it down.
        for (final product in _found.take(_search.text.isEmpty ? 5 : 20))
          ListTile(
            dense: true,
            title: Text(product.name),
            subtitle: Text('${ltr(product.sku)} · ${s.available} ${product.available}'),
            trailing: const Icon(Icons.add_circle_outline),
            onTap: () => _add(product),
          ),
        const Divider(),
        if (_cart.isEmpty) Text(s.cartEmpty),
        for (final (i, item) in _cart.indexed)
          Card(
            child: ListTile(
              title: Text(item.priced.product.name),
              subtitle: Text('${item.line.quantity} ${item.priced.unit.name} × ${money(item.priced.unitPrice)}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(money(item.priced.amounts.total)),
                IconButton(
                    tooltip: s.remove,
                    onPressed: () => setState(() => _cart.removeAt(i)),
                    icon: const Icon(Icons.close)),
              ]),
            ),
          ),
        if (_cart.isNotEmpty) ...[
          Text('${s.subtotal}: ${money(totals.subtotal)}'),
          if (totals.discount > 0) Text('${s.discount}: ${money(totals.discount)}'),
          if (totals.tax > 0) Text('${s.tax}: ${money(totals.tax)}'),
          Text('${s.total}: ${money(totals.total)}', style: Theme.of(context).textTheme.titleLarge),
          TextField(
            controller: _paid,
            textDirection: TextDirection.ltr,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: s.paidNow, hintText: s.payAll),
            onChanged: (_) => setState(() {}),
          ),
          if (paid < totals.total) Text('${s.remaining}: ${money(totals.total - paid)}'),
        ],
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

  @override
  void initState() {
    super.initState();
    _quote();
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
        dropdown(s.unit, _unit, {for (final u in widget.product.units) u.id: u.name}, (v) {
          _unit = v ?? _unit;
          _quote();
        }),
        input(_quantity, s.quantity, number: true, onChanged: (_) => _quote()),
        Text(_list == null ? s.errNoPrice : '${s.price}: ${money(_list!)}'),
        Text('${s.available}: ${widget.product.available}'),
        input(_discount, s.discount, number: true),
        input(_price, s.price, number: true),
      ],
    );
  }
}
