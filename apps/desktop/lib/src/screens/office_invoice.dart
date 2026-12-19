import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'paper_head.dart';

/// A balance in words: what the customer owes, or what is theirs.
String balanceText(Strings s, int balance) => balance == 0
    ? money(0)
    : balance > 0
        ? '${money(balance)} ${s.onCustomer}'
        : '${money(-balance)} ${s.forCustomer}';

/// The invoices as they are printed, each on its own A4 page. [balances] is
/// what each customer owes before these invoices.
Future<List<int>> officeInvoicesPdf(Strings s, List<PreparedDetail> invoices,
        {required TripSummary trip,
        required Letterhead head,
        required bool arabic,
        Map<String, int> balances = const {},
        void Function(Uint8List png)? onPage}) =>
    invoicesPdf(
      title: s.officeInvoices,
      rightToLeft: arabic,
      onPage: onPage,
      [
        for (final v in invoices)
          InvoiceSheet(
            head: head,
            title: s.invoiceWord,
            number: code(v.invoice.number),
            customer: [
              (s.customerWord, v.customer.name),
              if (v.address != null) (s.address, v.address!),
              if (v.customer.phone != null) (s.phone, code(v.customer.phone!)),
            ],
            details: [
              (s.date, code(trip.trip.scheduledDate)),
              (s.representative, trip.representative),
              (s.tripWord, code(trip.trip.number)),
            ],
            columns: ['#', s.product, s.unit, s.quantity, s.price, s.discountWord, s.tax, s.total],
            rows: [
              for (final i in v.items)
                [
                  '${i.lineNo}',
                  i.productNameSnapshot,
                  i.unitNameSnapshot,
                  '${i.unitQty}',
                  money(i.unitPrice),
                  i.discount == 0 ? '–' : money(i.discount),
                  i.tax == 0 ? '–' : money(i.tax),
                  money(i.lineTotal),
                ]
            ],
            totals: [
              if (v.invoice.discountTotal > 0 || v.invoice.taxTotal > 0) (s.subtotal, money(v.invoice.subtotal)),
              if (v.invoice.discountTotal > 0) (s.discountWord, money(v.invoice.discountTotal)),
              if (v.invoice.taxTotal > 0) (s.tax, money(v.invoice.taxTotal)),
              (s.total, money(v.invoice.total)),
            ],
            customerTitle: s.customerDetails,
            detailsTitle: s.invoiceDetails,
            statementTitle: s.accountStatement,
            statement: [
              (s.previousBalance, balanceText(s, balances[v.customer.id] ?? 0)),
              (s.thisInvoice, money(v.invoice.total)),
              (s.balanceAfter, balanceText(s, (balances[v.customer.id] ?? 0) + v.invoice.total)),
            ],
            blanks: [s.paidWord, s.remainingWord],
            signatures: [s.representativeSignature, s.customerSignature],
            note: v.invoice.note,
          )
      ],
    );

/// A sold invoice as it is printed, by whomever it was sold.
Future<List<int>> soldInvoicePdf(Strings s, InvoicePaper v,
    {required Letterhead head, required bool arabic, void Function(Uint8List png)? onPage}) {
  final invoice = v.invoice;
  return invoicesPdf(title: '${s.invoiceWord} ${invoice.number}', rightToLeft: arabic, onPage: onPage, [
    InvoiceSheet(
      head: head,
      title: switch (invoice.status) {
        'posted' => s.invoiceWord,
        'reversed' => '${s.invoiceWord} — ${s.reversed}',
        _ => '${s.invoiceWord} — ${s.rejected}',
      },
      number: code(invoice.number),
      customer: [
        (s.customerWord, v.customer.name),
        if (v.address != null) (s.address, v.address!),
        if (v.customer.phone != null) (s.phone, code(v.customer.phone!)),
      ],
      details: [
        (
          s.date,
          code(DateTime.fromMillisecondsSinceEpoch(invoice.issuedAt, isUtc: true).toLocal().toString().substring(0, 16))
        ),
        if (v.representative != null) (s.representative, v.representative!),
        if (v.trip != null) (s.tripWord, code(v.trip!)),
      ],
      columns: ['#', s.product, s.unit, s.quantity, s.price, s.discountWord, s.tax, s.total],
      rows: [
        for (final (:item, :unit) in v.items)
          [
            '${item.lineNo}',
            item.productNameSnapshot,
            unit,
            '${item.unitQty}',
            money(item.unitPrice),
            item.discount == 0 ? '–' : money(item.discount),
            item.tax == 0 ? '–' : money(item.tax),
            money(item.lineTotal),
          ]
      ],
      totals: [
        if (invoice.discountTotal > 0 || invoice.taxTotal > 0) (s.subtotal, money(invoice.subtotal)),
        if (invoice.discountTotal > 0) (s.discountWord, money(invoice.discountTotal)),
        if (invoice.taxTotal > 0) (s.tax, money(invoice.taxTotal)),
        (s.total, money(invoice.total)),
      ],
      settled: [(s.paidWord, money(v.paid)), (s.remainingWord, money(invoice.total - v.paid))],
      customerTitle: s.customerDetails,
      detailsTitle: s.invoiceDetails,
      statementTitle: s.accountStatement,
      statement: [
        (s.previousBalance, balanceText(s, v.before)),
        (s.thisInvoice, money(invoice.total)),
        (s.paidWord, money(v.paid)),
        (s.balanceAfter, balanceText(s, v.before + invoice.total - v.paid)),
      ],
      signatures: [v.representative == null ? s.signature : s.representativeSignature, s.customerSignature],
    )
  ]);
}

/// Shows the invoice first, with its buttons: WhatsApp, save, print.
Future<void> printInvoice(BuildContext context, WidgetRef ref, String invoiceId) => attempt(context, () async {
      final s = Strings.of(context);
      final arabic = isArabic(context);
      final paper = await ref.services.officeInvoices.paper(invoiceId);
      final head = await letterheadOf(ref, warehouse: paper.warehouse);
      final pages = <Uint8List>[];
      final bytes = await soldInvoicePdf(s, paper, head: head, arabic: arabic, onPage: pages.add);
      if (!context.mounted) return;
      await showPaperPreview(context,
          name: '${paper.invoice.number}.pdf',
          bytes: bytes,
          pages: pages,
          phone: paper.customer.phone,
          text: '${s.invoiceWord} ${paper.invoice.number}');
    });

/// Sells to any customer from here, then offers the paper.
Future<bool> sellFromOffice(BuildContext context, WidgetRef ref) async {
  String? sold;
  final done = await showForm(context, OfficeInvoiceDialog(sold: (id) => sold = id));
  if (done && context.mounted) await printInvoice(context, ref, sold!);
  return done;
}

/// On a trip's page: what has been made out for its customers.
class OfficeInvoicesPanel extends ConsumerWidget {
  const OfficeInvoicesPanel(
      {super.key,
      required this.summary,
      required this.customers,
      required this.invoices,
      required this.open,
      required this.changed});
  final TripSummary summary;
  final List<Customer> customers;
  final List<PreparedDetail> invoices;

  /// Whether the trip still takes new ones.
  final bool open;
  final Future<void> Function() changed;

  Future<void> _print(BuildContext context, WidgetRef ref, List<PreparedDetail> which) => attempt(context, () async {
        final s = Strings.of(context);
        final arabic = isArabic(context);
        final head = await letterheadOf(ref, warehouse: summary.warehouse);
        final balances = {
          for (final v in which) v.customer.id: await ref.services.finance.customerBalance(v.customer.id)
        };
        final pages = <Uint8List>[];
        final bytes = await officeInvoicesPdf(s, which,
            trip: summary, head: head, arabic: arabic, balances: balances, onPage: pages.add);
        if (!context.mounted) return;
        final one = which.length == 1 ? which.single : null;
        await showPaperPreview(context,
            name: one == null ? '${summary.trip.number}-invoices.pdf' : '${one.invoice.number}.pdf',
            bytes: bytes,
            pages: pages,
            phone: one?.customer.phone,
            text: one == null ? null : '${s.invoiceWord} ${one.invoice.number}');
      });

  Future<void> _edit(BuildContext context, [PreparedDetail? detail]) async {
    if (await showForm(
        context, OfficeInvoiceDialog(tripId: summary.trip.id, onRound: customers, detail: detail))) {
      await changed();
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref, PreparedDetail detail) async {
    final s = Strings.of(context);
    if (!await confirm(context,
        title: '${s.cancelInvoice} ${code(detail.invoice.number)}',
        body: s.cancelInvoiceConfirm,
        action: s.cancelInvoice)) {
      return;
    }
    if (!context.mounted) return;
    await attempt(context, () => ref.services.officeInvoices.cancel(ref.actor, detail.invoice.id));
    await changed();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return Panel(
      title: s.officeInvoices,
      trailing: Wrap(spacing: Space.s, children: [
        if (invoices.length > 1)
          TextButton.icon(
              onPressed: () => _print(context, ref, invoices),
              icon: const Icon(Icons.print_outlined),
              label: Text(s.printAllInvoices)),
        if (open)
          OutlinedButton.icon(
              onPressed: () => _edit(context), icon: const Icon(Icons.post_add), label: Text(s.prepareInvoice)),
      ]),
      padding: EdgeInsets.zero,
      child: invoices.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(Space.m),
              child: Text(s.noOfficeInvoices, style: TextStyle(color: context.k.muted)))
          : LedgerTable<PreparedDetail>(
              shrink: true,
              framed: false,
              rows: invoices,
              columns: [
                Col(
                    s.customerWord,
                    (context, v) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(v.customer.name),
                          Text(code(v.invoice.number), style: context.type.bodySmall),
                        ]),
                    width: 180,
                    flex: 4),
                Col.text(s.total, (v) => money(v.invoice.total), width: 110, numeric: true),
                Col(
                    s.condition,
                    (context, v) => v.invoice.status == OfficeInvoices.delivered
                        ? StatusBadge(label: s.invoiceDelivered, tone: StatusTone.success)
                        : open
                            ? StatusBadge(label: s.invoiceReady, tone: StatusTone.info)
                            : StatusBadge(label: s.invoiceNotDelivered, tone: StatusTone.neutral),
                    width: 110),
                Col(
                    '',
                    (context, v) => Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                              tooltip: s.viewInvoice,
                              icon: const Icon(Icons.visibility_outlined),
                              onPressed: () => _print(context, ref, [v])),
                          if (open && v.invoice.status == OfficeInvoices.prepared) ...[
                            IconButton(
                                tooltip: s.editInvoice,
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _edit(context, v)),
                            IconButton(
                                tooltip: s.cancelInvoice,
                                icon: const Icon(Icons.close),
                                onPressed: () => _cancel(context, ref, v)),
                          ],
                        ]),
                    width: 156,
                    flex: 0,
                    numeric: true),
              ],
            ),
    );
  }
}

typedef _Line = ({OfficeLineInput line, String product, String unit, int price, int taxRateBp, LineAmounts amounts});

/// Makes out an invoice: for one customer of the trip [tripId], or changes
/// [detail]; without a trip it is a sale from here, and [sold] is given its id.
class OfficeInvoiceDialog extends ConsumerStatefulWidget {
  const OfficeInvoiceDialog({super.key, this.tripId, this.onRound = const [], this.detail, this.sold});
  final String? tripId;
  final ValueChanged<String>? sold;

  /// The trip's customers, offered first.
  final List<Customer> onRound;
  final PreparedDetail? detail;

  @override
  ConsumerState<OfficeInvoiceDialog> createState() => _OfficeInvoiceState();
}

class _OfficeInvoiceState extends ConsumerState<OfficeInvoiceDialog> {
  final _quantity = TextEditingController();
  final _price = TextEditingController();
  final _discount = TextEditingController();
  late final _note = TextEditingController(text: widget.detail?.invoice.note);
  final _paid = TextEditingController();
  final _reference = TextEditingController();
  Map<String, String> _warehouses = {};
  String? _warehouse;

  /// What the warehouse can still give of the chosen product, in pieces.
  int? _left;
  var _terms = 'none', _method = 'cash';
  Map<String, String> _customers = {};
  Map<String, Product> _products = {};
  List<ProductUnitDetail> _units = [];
  late String? _customer = widget.detail?.customer.id;
  String? _product, _unit, _lineError;
  int? _usual;
  late var _toLoad = widget.detail == null || widget.detail!.invoice.dispatchOrderId != null;
  late List<_Line> _lines = [
    for (final i in widget.detail?.items ?? const <PreparedInvoiceItem>[])
      (
        line: OfficeLineInput(
            productUnitId: i.productUnitId,
            quantity: i.unitQty,
            price: i.priceSource == 'override' ? i.unitPrice : null,
            discount: i.discount),
        product: i.productNameSnapshot,
        unit: i.unitNameSnapshot,
        price: i.unitPrice,
        taxRateBp: i.taxRateBp,
        amounts: LineAmounts.of(
            unitPrice: i.unitPrice, quantity: i.unitQty, discount: i.discount, taxRateBp: i.taxRateBp),
      )
  ];

  bool get _selling => widget.tripId == null;
  OfficeInvoices get _office => ref.services.officeInvoices;

  @override
  void initState() {
    super.initState();
    _loadChoices();
  }

  @override
  void dispose() {
    for (final c in [_quantity, _price, _discount, _note, _paid, _reference]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadChoices() async {
    final customers = await ref.services.customers.list();
    final products = await ref.services.catalog.products();
    final warehouses = _selling ? await ref.services.inventory.warehouses() : const <Warehouse>[];
    if (!mounted) return;
    setState(() {
      _warehouses = {for (final w in warehouses) w.id: w.name};
      _warehouse = _warehouses.keys.firstOrNull;
      _customers = {
        for (final c in widget.onRound)
          if (c.status == 'active') c.id: c.name,
        for (final c in customers)
          if (c.customer.status == 'active') c.customer.id: c.customer.name,
      };
      _products = {for (final p in products) if (p.status == 'active') p.id: p};
    });
    // Prices may have changed since it was made out.
    if (widget.detail != null) await _selectCustomer(_customer);
  }

  Future<void> _selectProduct(String? id) async {
    final units = id == null ? <ProductUnitDetail>[] : await ref.services.catalog.unitsOf(id);
    if (!mounted) return;
    setState(() {
      _product = id;
      _units = units;
      _unit = units.firstOrNull?.unit.id;
    });
    await _stock();
    await _quote();
  }

  Future<void> _stock() async {
    final (warehouse, product) = (_warehouse, _product);
    final batches = warehouse == null || product == null
        ? null
        : await ref.services.inventory.available(warehouse, product);
    if (mounted && product == _product && warehouse == _warehouse) {
      setState(() => _left = batches?.fold<int>(0, (sum, b) => sum + b.available));
    }
  }

  /// What the price rules give for what is in the fields now.
  Future<void> _quote() async {
    final unit = _unit;
    final usual = unit == null
        ? null
        : await _office.priceOf(unit,
            customerId: _customer ?? '', quantity: int.tryParse(_quantity.text.trim()) ?? 1);
    if (mounted && unit == _unit) setState(() => _usual = usual?.amount);
  }

  /// Another customer may have prices of their own.
  Future<void> _selectCustomer(String? id) async {
    setState(() => _customer = id);
    final priced = <_Line>[];
    for (final l in _lines) {
      final price = l.line.price ??
          (await _office.priceOf(l.line.productUnitId, customerId: id ?? '', quantity: l.line.quantity))?.amount ??
          l.price;
      final gross = price * l.line.quantity;
      priced.add((
        line: l.line,
        product: l.product,
        unit: l.unit,
        price: price,
        taxRateBp: l.taxRateBp,
        amounts: LineAmounts.of(
            unitPrice: price,
            quantity: l.line.quantity,
            discount: l.line.discount > gross ? gross : l.line.discount,
            taxRateBp: l.taxRateBp),
      ));
    }
    if (!mounted || _customer != id) return;
    setState(() => _lines = priced);
    await _quote();
  }

  /// The typed line, or null when nothing has been typed.
  Future<_Line?> _typed() async {
    if (_product == null && _quantity.text.isEmpty) return null;
    final product = _products[_product];
    final unit = _units.where((u) => u.unit.id == _unit).firstOrNull;
    final quantity = whole(_quantity);
    if (product == null || unit == null || quantity == null) throw const RecordException(RecordError.required);
    if (quantity < 1) throw const RecordException(RecordError.invalid, 'quantity');
    final own = amount(_price), discount = amount(_discount) ?? 0;
    final price = own ??
        (await _office.priceOf(unit.unit.id, customerId: _customer ?? '', quantity: quantity))?.amount ??
        (throw const RecordException(RecordError.required, 'price'));
    if (discount > price * quantity) throw const RecordException(RecordError.invalid, 'minimum');
    return (
      line: OfficeLineInput(productUnitId: unit.unit.id, quantity: quantity, price: own, discount: discount),
      product: product.nameAr,
      unit: unit.kind.nameAr,
      price: price,
      taxRateBp: product.taxRateBp,
      amounts: LineAmounts.of(
          unitPrice: price, quantity: quantity, discount: discount, taxRateBp: product.taxRateBp),
    );
  }

  /// What the line still in the fields comes to, when it can be told yet.
  LineAmounts? _pendingAmounts() {
    try {
      final quantity = whole(_quantity) ?? 0, price = amount(_price) ?? _usual, discount = amount(_discount) ?? 0;
      final product = _products[_product];
      if (product == null || price == null || quantity < 1 || discount > price * quantity) return null;
      return LineAmounts.of(
          unitPrice: price, quantity: quantity, discount: discount, taxRateBp: product.taxRateBp);
    } on FormatException {
      return null;
    }
  }

  Future<void> _addLine() async {
    final s = Strings.of(context);
    try {
      final line = await _typed();
      if (line == null || !mounted) return;
      setState(() {
        _lines = [..._lines, line];
        _lineError = _product = _unit = null;
        _usual = _left = null;
        _units = [];
        _quantity.clear();
        _price.clear();
        _discount.clear();
      });
    } catch (e) {
      if (mounted) setState(() => _lineError = recordErrorText(s, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: _selling
          ? s.newOfficeSale
          : widget.detail == null
          ? s.prepareInvoice
          : '${s.editInvoice} ${code(widget.detail!.invoice.number)}',
      width: 680,
      saveLabel: _selling ? s.postInvoice : null,
      onSave: () async {
        if (_customer == null) throw const RecordException(RecordError.required, 'customer');
        // A line still in the fields counts without pressing "add line".
        final pending = await _typed();
        final lines = [for (final l in _lines) l.line, if (pending != null) pending.line];
        if (_selling) {
          if (_warehouse == null) throw const RecordException(RecordError.required, 'warehouse');
          widget.sold!(await _office.sell(ref.actor,
              warehouseId: _warehouse!,
              customerId: _customer!,
              lines: lines,
              method: _method,
              reference: _reference.text,
              paid: switch (_terms) {
                'full' => null,
                'part' => amount(_paid) ?? (throw const RecordException(RecordError.required, 'paid')),
                _ => 0,
              }));
          return;
        }
        await _office.save(ref.actor,
            id: widget.detail?.invoice.id,
            tripId: widget.tripId!,
            customerId: _customer!,
            note: _note.text,
            addToLoad: _toLoad,
            lines: lines);
      },
      children: [
        if (_selling) Text(s.officeSaleHint, style: TextStyle(color: context.k.muted)),
        if (_selling && _warehouses.length > 1)
          Choice<String>(
              label: s.sellFrom,
              value: _warehouse,
              options: _warehouses,
              onChanged: (v) {
                setState(() => _warehouse = v);
                _stock();
              }),
        Choice<String>(
            label: s.customerWord, value: _customer, options: _customers, onChanged: _selectCustomer),
        if (_lines.isNotEmpty)
          Column(children: [
            for (final (i, l) in _lines.indexed)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(l.product),
                subtitle: Text([
                  '${l.line.quantity} ${l.unit} × ${money(l.price)}',
                  if (l.line.discount > 0) '${s.discountWord} ${money(l.line.discount)}',
                ].join(' · ')),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(money(l.amounts.total), style: context.type.titleSmall),
                  IconButton(
                      tooltip: s.remove,
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(() => _lines = [..._lines]..removeAt(i))),
                ]),
              ),
            const Divider(),
          ]),
        Choice<String>(
            key: ValueKey('product-${_lines.length}'),
            label: s.product,
            value: _product,
            options: {for (final p in _products.values) p.id: '${p.nameAr} (${p.sku})'},
            onChanged: _selectProduct),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: Choice<String>(
                  label: s.unit,
                  value: _unit,
                  options: {for (final u in _units) u.unit.id: u.kind.nameAr},
                  onChanged: (v) {
                    setState(() => _unit = v);
                    _quote();
                  })),
          const SizedBox(width: Space.s),
          Expanded(
              child: TextField(
                  controller: _quantity,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                      labelText: s.quantity,
                      helperText: switch ((_left, _units.where((u) => u.unit.id == _unit).firstOrNull)) {
                        (final left?, final unit?) => '${s.available} ${left ~/ unit.unit.factor}',
                        _ => null,
                      }),
                  onChanged: (_) => _quote())),
          const SizedBox(width: Space.s),
          Expanded(
              child: field(_price, s.price,
                  number: true, helper: _usual == null ? null : '${s.priceByRules} ${money(_usual!)}')),
          const SizedBox(width: Space.s),
          Expanded(child: field(_discount, s.discount, number: true)),
        ]),
        ErrorText(_lineError),
        Row(children: [
          OutlinedButton.icon(onPressed: _addLine, icon: const Icon(Icons.add), label: Text(s.addLine)),
          const Spacer(),
          Text(s.total, style: context.type.titleMedium),
          const SizedBox(width: Space.m),
          ListenableBuilder(
              listenable: Listenable.merge([_quantity, _price, _discount]),
              builder: (context, _) => Text(
                  money(InvoiceTotals([..._lines.map((l) => l.amounts), if (_pendingAmounts() != null) _pendingAmounts()!]).total),
                  style: context.type.titleLarge)),
        ]),
        if (_selling) ...[
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                child: Choice<String>(
                    label: s.payment,
                    value: _terms,
                    options: {'none': s.paidNothing, 'part': s.paidPart, 'full': s.paidInFull},
                    onChanged: (v) => setState(() => _terms = v!))),
            if (_terms == 'part') ...[
              const SizedBox(width: Space.s),
              Expanded(child: field(_paid, s.paidWord, number: true)),
            ],
            if (_terms != 'none') ...[
              const SizedBox(width: Space.s),
              Expanded(
                  child: Choice<String>(
                      label: s.method,
                      value: _method,
                      options: {'cash': s.methodCash, 'bank_transfer': s.methodBank, 'wallet': s.wallet, 'instapay': s.instapay},
                      onChanged: (v) => setState(() => _method = v!))),
            ],
          ]),
          if (_terms != 'none' && _method != 'cash') field(_reference, _method == 'wallet' ? s.walletReference : s.bankReference),
        ] else ...[
          field(_note, s.note),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.addGoodsToLoad),
            subtitle: Text(s.addGoodsToLoadHint),
            value: _toLoad,
            onChanged: (v) => setState(() => _toLoad = v)),
        ],
      ],
    );
  }
}
