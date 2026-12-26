import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'customers_screen.dart' show customerForm;
import 'office_invoice.dart' show balanceText;
import 'products_screen.dart' show productForm;
import 'stock_screen.dart' show supplierForm;

/// Whom an invoice may be made out to. [balance] is what they owe; for a
/// supplier what is owed to them counts below zero.
typedef _Party = ({String id, String name, String detail, List<String> codes, int balance});

/// One product on the invoice, as it stands in its fields.
class _Row {
  _Row(this.product, this.unitId0, {int quantity = 1, this.price0, int discount = 0, this.own = false})
      : quantity = TextEditingController(text: '$quantity'),
        price = TextEditingController(text: price0 == null ? '' : formatHundredths(price0)),
        discount = TextEditingController(text: discount == 0 ? '' : formatHundredths(discount)) {
    // The whole number is replaced by typing, without deleting it first.
    for (final (node, text) in [(quantityFocus, this.quantity), (priceFocus, price), (discountFocus, this.discount)]) {
      node.addListener(() {
        if (node.hasFocus) text.selection = TextSelection(baseOffset: 0, extentOffset: text.text.length);
      });
    }
  }

  InvoiceProduct product;
  final String unitId0;
  late String unitId = unitId0;
  final TextEditingController quantity, price, discount;
  final batch = TextEditingController();
  final quantityFocus = FocusNode(), priceFocus = FocusNode(), discountFocus = FocusNode();
  String? expiry;

  /// The price was typed, and no longer follows the price rules.
  bool own;

  /// What the field held at first; a received line that is not touched keeps its exact cost.
  final int? price0;
  ReceiptLine? original;

  /// What one base unit cost, in 1/10000 piaster.
  int? cost;

  ProductUnitDetail get unit =>
      product.units.where((u) => u.unit.id == unitId).firstOrNull ?? product.units.first;
  String get id => product.product.id;
  bool get expires => product.product.tracksExpiry == 1;

  void dispose() {
    for (final c in [quantity, price, discount, batch]) {
      c.dispose();
    }
    for (final f in [quantityFocus, priceFocus, discountFocus]) {
      f.dispose();
    }
  }
}

enum _Kind { sale, prepared, purchase }

/// An invoice on a page of its own, over the whole window: whom it is for, then
/// one product after another found by typing, then what it comes to.
///
/// Answers the id of the sale, or the number of the receipt; null when left.
class InvoicePage extends ConsumerStatefulWidget {
  /// A sale from a warehouse, or the correction of [replaced].
  const InvoicePage.sale({super.key, this.replaced, this.replacedLines = const [], this.paidIntoBank = false})
      : _kind = _Kind.sale,
        tripId = null,
        onRound = const [],
        detail = null,
        warehouseId = null,
        number = null,
        receipt = null;

  /// One made out for a customer of the trip [tripId], or the change of [detail].
  const InvoicePage.prepared({super.key, required String this.tripId, this.onRound = const [], this.detail})
      : _kind = _Kind.prepared,
        replaced = null,
        replacedLines = const [],
        paidIntoBank = false,
        warehouseId = null,
        number = null,
        receipt = null;

  /// Goods from a supplier, or the correction of the [receipt] with this [number].
  const InvoicePage.purchase({super.key, this.warehouseId, this.number, this.receipt})
      : _kind = _Kind.purchase,
        tripId = null,
        onRound = const [],
        detail = null,
        replaced = null,
        replacedLines = const [],
        paidIntoBank = false;

  final _Kind _kind;
  final InvoicePaper? replaced;
  final List<SoldLine> replacedLines;
  final bool paidIntoBank;
  final String? tripId;

  /// The trip's customers, offered first.
  final List<Customer> onRound;
  final PreparedDetail? detail;
  final String? warehouseId, number;
  final ReceiptDetail? receipt;

  /// Over everything, the navigation too: what was typed cannot be lost by
  /// pressing another page.
  Future<String?> open(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).push<String>(MaterialPageRoute(builder: (_) => this));

  @override
  ConsumerState<InvoicePage> createState() => _InvoicePageState();
}

class _InvoicePageState extends ConsumerState<InvoicePage> {
  final _partyFocus = FocusNode(), _productFocus = FocusNode();
  final _scroll = ScrollController();
  late final _note = TextEditingController(text: widget.detail?.invoice.note);
  late final _paid =
      TextEditingController(text: widget.replaced == null ? '' : formatHundredths(widget.replaced!.paid));
  final _reference = TextEditingController();
  final _rows = <_Row>[];
  List<InvoiceProduct> _products = const [];
  List<_Party> _parties = const [];
  Map<String, String> _warehouses = const {};
  Map<String, int> _available = const {};
  String? _party, _warehouse, _error;
  var _ready = false, _busy = false, _touched = false;
  late var _terms = switch (widget.replaced) {
    null => 'none',
    final v when v.paid == 0 => 'none',
    final v => v.paid == v.invoice.total ? 'full' : 'part',
  };
  late var _method = widget.paidIntoBank ? 'bank_transfer' : 'cash';
  late var _toLoad = widget.detail == null || widget.detail!.invoice.dispatchOrderId != null;

  bool get _buying => widget._kind == _Kind.purchase;
  bool get _selling => widget._kind == _Kind.sale;

  /// Paid here: on every sale, and on a new purchase by whoever keeps the cash.
  bool get _pays => _selling || _buying && widget.number == null && ref.may(Permission.financeManage);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_note, _paid, _reference]) {
      c.dispose();
    }
    for (final row in _rows) {
      row.dispose();
    }
    _partyFocus.dispose();
    _productFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- Choices

  Future<List<_Party>> _loadParties() async {
    final services = ref.services;
    final s = Strings.of(context);
    if (_buying) {
      final known = {for (final x in await services.inventory.supplierList()) x.supplier.id: x};
      final old = widget.receipt;
      final was = old == null
          ? 0
          : old.lines.fold<int>(0, (sum, l) => sum + divideRounded(l.line.quantity * l.line.unitCost, 10000));
      return [
        for (final x in await services.inventory.sellers())
          (
            id: x.id,
            name: x.name,
            detail: [if (x.other) s.customerWord, code(known[x.id]?.supplier.phone ?? '')].join('  '),
            codes: [known[x.id]?.supplier.phone ?? ''],
            // As it was before the receipt being corrected.
            balance: -(known[x.id]?.balance ?? 0) + (x.id == old?.supplierId ? was : 0),
          )
      ];
    }
    final known = {for (final c in await services.customers.list()) c.customer.id: c};
    final old = widget.replaced;
    final first = {for (final c in widget.onRound) c.id};
    final all = [
      for (final x in await services.customers.buyers())
        (
          id: x.id,
          name: x.name,
          detail: [
            if (x.other) s.supplier,
            code(known[x.id]?.customer.code ?? ''),
            code(known[x.id]?.customer.phone ?? ''),
          ].join('  '),
          codes: [known[x.id]?.customer.code ?? '', known[x.id]?.customer.phone ?? ''],
          balance: (known[x.id]?.balance ?? 0) -
              (old != null && x.id == old.customer.id ? old.invoice.total - old.paid : 0),
        )
    ];
    return [...all.where((p) => first.contains(p.id)), ...all.where((p) => !first.contains(p.id))];
  }

  Future<void> _load() async {
    final services = ref.services;
    final warehouses = widget._kind == _Kind.prepared ? const <Warehouse>[] : await services.inventory.warehouses();
    final products = await services.catalog.forInvoices();
    if (!mounted) return;
    final parties = await _loadParties();
    if (!mounted) return;
    final from = widget.replaced?.invoice.warehouseId ?? widget.receipt?.warehouseId ?? widget.warehouseId;
    final byId = {for (final p in products) p.product.id: p};
    final rows = <_Row>[
      for (final l in widget.replacedLines)
        if (byId[l.productId] case final p?)
          _Row(p, l.line.productUnitId,
              quantity: l.line.quantity, price0: l.line.price, discount: l.line.discount, own: true),
      for (final i in widget.detail?.items ?? const <PreparedInvoiceItem>[])
        if (byId[i.productId] case final p?)
          _Row(p, i.productUnitId,
              quantity: i.unitQty, price0: i.unitPrice, discount: i.discount, own: i.priceSource == 'override'),
      for (final l in widget.receipt?.lines ?? const <({ReceiptLine line, String product, String unit})>[])
        if (byId[l.line.productId] case final p?) _received(p, l.line),
    ];
    setState(() {
      _products = products;
      _parties = parties;
      _warehouses = {for (final w in warehouses) w.id: w.name};
      _warehouse = _warehouses.containsKey(from) ? from : _warehouses.keys.firstOrNull;
      _party = widget.replaced?.customer.id ?? widget.detail?.customer.id ?? widget.receipt?.supplierId;
      _rows.addAll(rows);
      _ready = true;
    });
    // What the units were may be gone, or archived with their product.
    final lost = widget.replacedLines.length + (widget.detail?.items.length ?? 0) + (widget.receipt?.lines.length ?? 0);
    if (lost > rows.length) setState(() => _error = Strings.of(context).errArchivedLines(lost - rows.length));
    await _loadStock();
    if (widget.detail != null) await _quoteAll();
    if (mounted) (_party == null ? _partyFocus : _productFocus).requestFocus();
  }

  /// A received line in the unit it reads best in: the base one, or a larger one
  /// when only that gives the cost back to the piaster.
  _Row _received(InvoiceProduct product, ReceiptLine line) {
    var unit = product.units.first, cost = divideRounded(line.unitCost, 10000);
    if (cost * 10000 != line.unitCost) {
      for (final u in product.units.skip(1)) {
        final factor = u.unit.factor, whole = divideRounded(line.unitCost * factor, 10000);
        if (line.quantity % factor == 0 && divideRounded(whole * 10000, factor) == line.unitCost) {
          (unit, cost) = (u, whole);
          break;
        }
      }
    }
    return _Row(product, unit.unit.id, quantity: line.quantity ~/ unit.unit.factor, price0: cost, own: true)
      ..original = line
      ..batch.text = line.batchNo ?? ''
      ..expiry = line.expiryDate;
  }

  Future<void> _loadStock() async {
    final inventory = ref.services.inventory;
    final trip = widget.tripId;
    final warehouse = _warehouse ??
        (trip == null ? null : (await ref.services.distribution.trips(id: trip)).single.trip.warehouseId);
    if (warehouse == null) return;
    final available = await inventory.availableIn(warehouse);
    // What the invoice being corrected took comes back first.
    if (widget.replaced case final old? when old.invoice.warehouseId == warehouse) {
      for (final i in old.items) {
        available[i.item.productId] = (available[i.item.productId] ?? 0) + i.item.baseQty;
      }
    }
    final costs = <String, int?>{
      for (final id in {for (final r in _rows) r.id}) id: await inventory.averageCost(warehouse, id)
    };
    if (!mounted) return;
    setState(() {
      _available = available;
      for (final r in _rows) {
        r.cost = costs[r.id];
      }
    });
  }

  // ---------------------------------------------------------------- Lines

  void _change() => setState(() => _touched = true);

  /// Puts what the price rules give into the price field, unless one was typed.
  Future<void> _quote(_Row row) async {
    if (_buying || row.own) return;
    final unit = row.unit.unit.id;
    final price = await ref.services.officeInvoices
        .priceOf(unit, customerId: _party ?? '', quantity: int.tryParse(row.quantity.text.trim()) ?? 1);
    if (!mounted || row.own || row.unit.unit.id != unit || !_rows.contains(row)) return;
    setState(() => row.price.text = price == null ? '' : formatHundredths(price.amount));
  }

  Future<void> _quoteAll() async {
    for (final row in [..._rows]) {
      await _quote(row);
    }
  }

  Future<void> _add(InvoiceProduct product, {String? unitId}) async {
    final again = _rows.where((r) => r.id == product.product.id && !r.expires).firstOrNull;
    if (again != null) {
      again.quantity.text = '${(int.tryParse(again.quantity.text.trim()) ?? 0) + 1}';
      _change();
      await _quote(again);
      again.quantityFocus.requestFocus();
      return;
    }
    final row = _Row(product, unitId ?? product.units.first.unit.id);
    setState(() {
      _rows.add(row);
      _touched = true;
      _error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_rows.contains(row)) return;
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
      row.quantityFocus.requestFocus();
    });
    if (_buying && row.price.text.isEmpty) {
      // Last time's cost is the likeliest one.
      final cost = await ref.services.inventory.averageCost(_warehouse ?? '', row.id);
      if (mounted && !row.own && cost != null && row.price.text.isEmpty) {
        setState(() => row.price.text = formatHundredths(divideRounded(cost * row.unit.unit.factor, 10000)));
      }
      return;
    }
    await _quote(row);
    await _loadStock();
  }

  void _remove(_Row row) {
    setState(() {
      _rows.remove(row);
      _touched = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => row.dispose());
    _productFocus.requestFocus();
  }

  Future<void> _setUnit(_Row row, String unitId) async {
    final before = row.unit.unit.factor;
    setState(() {
      row.unitId = unitId;
      _touched = true;
      // A cost is for the unit; the same goods in a larger one cost more.
      if (_buying) {
        final was = _try(row.price);
        if (was != null) row.price.text = formatHundredths(divideRounded(was * row.unit.unit.factor, before));
      } else {
        row.own = false;
      }
    });
    await _quote(row);
  }

  /// The product's own units, changed without leaving the invoice.
  Future<void> _editUnits(_Row row) async {
    final factor = row.unit.unit.factor;
    if (await productForm(context, ref, product: row.product.product, unitsOnly: true) == null) return;
    final products = await ref.services.catalog.forInvoices();
    if (!mounted) return;
    final byId = {for (final p in products) p.product.id: p};
    setState(() {
      _products = products;
      for (final r in _rows) {
        r.product = byId[r.id] ?? r.product;
        if (r.product.units.every((u) => u.unit.id != r.unitId)) {
          r.unitId = (r.product.units.where((u) => u.unit.factor == factor).firstOrNull ?? r.product.units.first).unit.id;
        }
      }
    });
    await _quoteAll();
  }

  Future<void> _newProduct(String typed) async {
    final id = await productForm(context, ref, typed: typed);
    if (id == null) return;
    final products = await ref.services.catalog.forInvoices();
    if (!mounted) return;
    setState(() => _products = products);
    await _add(products.firstWhere((p) => p.product.id == id));
  }

  Future<void> _newParty(String typed) async {
    final id = await (_buying
        ? supplierForm(context, ref, null, false, typed)
        : customerForm(context, ref, typed: typed));
    if (id == null || !mounted) return;
    final parties = await _loadParties();
    if (!mounted) return;
    setState(() => _parties = parties);
    await _choose(id);
  }

  Future<void> _choose(String id) async {
    setState(() {
      _party = id;
      _touched = true;
      _error = null;
    });
    _productFocus.requestFocus();
    // Another customer may have prices of their own.
    await _quoteAll();
  }

  // ---------------------------------------------------------------- Figures

  static int? _try(TextEditingController field) {
    try {
      return amount(field);
    } on FormatException {
      return null;
    }
  }

  static int? _count(_Row row) {
    try {
      final n = whole(row.quantity);
      return n == null || n < 1 ? null : n;
    } on FormatException {
      return null;
    }
  }

  LineAmounts? _amounts(_Row row) {
    final quantity = _count(row), price = _try(row.price), discount = _try(row.discount) ?? 0;
    if (quantity == null || price == null || price < 0 || discount < 0 || discount > price * quantity) return null;
    return LineAmounts.of(
        unitPrice: price,
        quantity: quantity,
        discount: discount,
        taxRateBp: _buying ? 0 : row.product.product.taxRateBp);
  }

  int get _total => _rows.fold(0, (sum, r) => sum + (_amounts(r)?.total ?? 0));

  int get _paidNow => !_pays
      ? 0
      : switch (_terms) {
          'full' => _total,
          'part' => _try(_paid) ?? 0,
          _ => 0,
        };

  /// Whether the line brings in less than it cost, before tax.
  bool _underCost(_Row row) {
    final amounts = _buying ? null : _amounts(row), cost = row.cost;
    if (amounts == null || cost == null) return false;
    return (amounts.gross - amounts.discount) * 10000 < cost * _count(row)! * row.unit.unit.factor;
  }

  /// Pieces of the product asked for on every line together, past what there is.
  bool _tooMany(_Row row) =>
      !_buying &&
      _available.isNotEmpty &&
      _rows.where((r) => r.id == row.id).fold<int>(0, (sum, r) => sum + (_count(r) ?? 0) * r.unit.unit.factor) >
          (_available[row.id] ?? 0);

  // ---------------------------------------------------------------- Posting

  Future<String> _post() async {
    final party = _party;
    if (party == null) throw const RecordException(RecordError.required, 'party');
    if (_rows.isEmpty) throw const RecordException(RecordError.required, 'lines');
    final office = ref.services.officeInvoices, inventory = ref.services.inventory, actor = ref.actor;
    final paid = !_pays
        ? 0
        : switch (_terms) {
            'full' => null,
            'part' => amount(_paid) ?? (throw const RecordException(RecordError.required, 'paid')),
            _ => 0,
          };
    if (_buying) {
      final lines = [
        for (final r in _rows)
          if (_same(r)) r.original! else _typedLine(r)
      ];
      return widget.number == null
          ? office.buy(actor,
              warehouseId: _warehouse!,
              supplierId: party,
              lines: lines,
              paid: paid,
              method: _method,
              reference: _reference.text)
          : inventory.replaceReceipt(actor, widget.number!,
              warehouseId: _warehouse!, supplierId: party, lines: lines);
    }
    final lines = [
      for (final r in _rows)
        OfficeLineInput(
            productUnitId: r.unit.unit.id,
            quantity: whole(r.quantity) ?? (throw const RecordException(RecordError.required, 'quantity')),
            price: r.own ? amount(r.price) : null,
            discount: amount(r.discount) ?? 0)
    ];
    if (widget.tripId case final trip?) {
      await office.save(actor,
          id: widget.detail?.invoice.id,
          tripId: trip,
          customerId: party,
          note: _note.text,
          addToLoad: _toLoad,
          lines: lines);
      return trip;
    }
    if (_warehouse == null) throw const RecordException(RecordError.required, 'warehouse');
    return widget.replaced == null
        ? office.sell(actor,
            warehouseId: _warehouse!,
            customerId: party,
            lines: lines,
            method: _method,
            reference: _reference.text,
            paid: paid)
        : office.replace(actor, widget.replaced!.invoice.id,
            warehouseId: _warehouse!,
            customerId: party,
            lines: lines,
            method: _method,
            reference: _reference.text,
            paid: paid);
  }

  /// Nothing on a received line was changed.
  bool _same(_Row r) =>
      r.original != null &&
      r.unitId == r.unitId0 &&
      _try(r.price) == r.price0 &&
      (_count(r) ?? 0) * r.unit.unit.factor == r.original!.quantity &&
      (r.original!.batchNo ?? '') == r.batch.text.trim() &&
      r.original!.expiryDate == r.expiry;

  ReceiptLine _typedLine(_Row r) {
    final quantity = whole(r.quantity), cost = amount(r.price), factor = r.unit.unit.factor;
    if (quantity == null || cost == null) throw const RecordException(RecordError.required);
    if (quantity < 1) throw const RecordException(RecordError.invalid, 'quantity');
    if (r.expires && (r.batch.text.trim().isEmpty || r.expiry == null)) {
      throw const RecordException(RecordError.required, 'expiry');
    }
    return ReceiptLine(
        productId: r.id,
        quantity: toBaseQuantity(quantity, factor),
        unitCost: divideRounded(cost * 10000, factor),
        batchNo: r.expires ? r.batch.text : null,
        expiryDate: r.expires ? r.expiry : null);
  }

  Future<void> _save() async {
    if (_busy) return;
    final s = Strings.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final done = await _post();
      if (mounted) Navigator.pop(context, done);
    } catch (e, stack) {
      final message = switch (e) {
        RecordException(field: 'party') => _buying ? s.errChooseSupplier : s.errChooseCustomer,
        RecordException(field: 'lines') => s.errNoLines,
        _ => recordErrorText(s, e),
      };
      if (message == s.unexpectedError) {
        FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _error = message;
        });
      }
    }
  }

  Future<void> _leave() async {
    final s = Strings.of(context);
    if (await confirm(context, title: s.leaveInvoice, body: s.leaveInvoiceBody, action: s.leaveWord, stay: s.stayWord) &&
        mounted) {
      Navigator.pop(context);
    }
  }

  // ---------------------------------------------------------------- The page

  String _title(Strings s) => switch (widget._kind) {
        _Kind.sale => widget.replaced == null
            ? s.newSaleInvoice
            : '${s.editInvoice} ${code(widget.replaced!.invoice.number)}',
        _Kind.prepared =>
          widget.detail == null ? s.prepareInvoice : '${s.editInvoice} ${code(widget.detail!.invoice.number)}',
        _Kind.purchase => widget.number == null ? s.newPurchaseInvoice : '${s.editReceipt} ${code(widget.number!)}',
      };

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final correcting = widget.replaced != null || widget.number != null;
    return PopScope(
      canPop: !_touched || _rows.isEmpty,
      onPopInvoked: (left) {
        if (!left) _leave();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter, control: true): _save,
          const SingleActivator(LogicalKeyboardKey.enter, meta: true): _save,
        },
        child: Scaffold(
          body: SafeArea(
            child: DeskPage(
              title: _title(s),
              note: correcting ? s.replaceHint : null,
              child: !_ready
                  ? const Waiting()
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.l),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        _head(s),
                        const SizedBox(height: Space.sm),
                        Expanded(child: _lines(s)),
                        _warnings(s),
                        const SizedBox(height: Space.sm),
                        _foot(s),
                        const SizedBox(height: Space.m),
                      ]),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _head(Strings s) {
    final party = _parties.where((p) => p.id == _party).firstOrNull;
    final mayAdd = ref.may(_buying ? Permission.inventoryManage : Permission.customersManage);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
          flex: 3,
          child: FindField<_Party>(
            key: const ValueKey('party'),
            label: party != null ? (_buying ? s.supplier : s.customerWord) : (_buying ? s.findSupplier : s.findCustomer),
            icon: Icons.person_search_outlined,
            text: party?.name ?? '',
            focusNode: _partyFocus,
            items: _parties,
            rank: (p, query) => findRank(query, name: p.name, codes: p.codes),
            tile: (p) => (title: p.name, detail: p.detail, trailing: p.balance == 0 ? '' : balanceText(s, p.balance)),
            emptyLabel: s.noMatches,
            onPicked: (p) => _choose(p.id),
            addLabel: s.addNamed,
            onAdd: mayAdd ? _newParty : null,
          ),
        ),
        if (_warehouses.length > 1) ...[
          const SizedBox(width: Space.sm),
          Expanded(
            child: Choice<String>(
                label: _buying ? s.warehouse : s.sellFrom,
                value: _warehouse,
                options: _warehouses,
                onChanged: (v) {
                  setState(() => _warehouse = v);
                  _loadStock();
                }),
          ),
        ],
      ]),
      const SizedBox(height: Space.sm),
      FindField<InvoiceProduct>(
        key: const ValueKey('product'),
        label: s.addProductByTyping,
        focusNode: _productFocus,
        items: _products,
        rank: (p, query) => findRank(query,
            name: p.product.nameAr,
            codes: [p.product.sku, for (final u in p.units) if (u.unit.barcode != null) u.unit.barcode!],
            more: p.product.nameEn ?? ''),
        tile: (p) {
          final unit = p.units.first;
          return (
            title: p.product.nameAr,
            detail: '${code(p.product.sku)}  ·  ${s.available} ${_available[p.product.id] ?? 0} ${unit.kind.nameAr}',
            trailing: _buying || unit.salePrice == null ? '' : money(unit.salePrice!),
          );
        },
        emptyLabel: s.noMatches,
        onPicked: _add,
        addLabel: s.addNamed,
        onAdd: ref.may(Permission.catalogManage) ? _newProduct : null,
      ),
    ]);
  }

  static const _unitWidth = 152.0, _quantityWidth = 96.0, _priceWidth = 116.0, _totalWidth = 112.0, _endWidth = 48.0;

  Widget _lines(Strings s) {
    final k = context.k;
    if (_rows.isEmpty) {
      return Card(
          child: EmptyState(icon: Icons.playlist_add, message: s.invoiceEmpty, hint: s.invoiceEmptyHint));
    }
    Widget head(String text, double width) => SizedBox(
        width: width,
        child: Text(text, textAlign: TextAlign.center, style: context.type.labelMedium));
    const gap = SizedBox(width: Space.s);
    return Card(
      child: Column(children: [
        Container(
          color: k.sunken,
          padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.sm),
          child: Row(children: [
            Expanded(child: Text(s.product, style: context.type.labelMedium)),
            gap,
            head(s.unit, _unitWidth),
            gap,
            head(s.quantity, _quantityWidth),
            gap,
            head(_buying ? s.unitCost : s.price, _priceWidth),
            if (!_buying) ...[gap, head(s.discountWord, _quantityWidth)],
            gap,
            head(s.total, _totalWidth),
            const SizedBox(width: _endWidth),
          ]),
        ),
        const Divider(),
        Expanded(
          child: Scrollbar(
            controller: _scroll,
            child: ListView.separated(
              controller: _scroll,
              itemCount: _rows.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, i) => _line(s, i),
            ),
          ),
        ),
      ]),
    );
  }

  Widget _line(Strings s, int i) {
    final row = _rows[i];
    final k = context.k;
    final amounts = _amounts(row), under = _underCost(row), short = _tooMany(row);
    final units = row.product.units;
    const gap = SizedBox(width: Space.s);

    Widget cell(String name, TextEditingController text, FocusNode focus, double width,
            {required VoidCallback changed, bool warn = false}) =>
        SizedBox(
          width: width,
          child: Semantics(
            label: name,
            child: TextField(
              key: ValueKey('$name-$i'),
              controller: text,
              focusNode: focus,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) {
                changed();
                _change();
              },
              // Enter goes straight on to the next product.
              onEditingComplete: () {},
              onSubmitted: (_) => _productFocus.requestFocus(),
              decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 11),
                  enabledBorder: !warn
                      ? null
                      : OutlineInputBorder(
                          borderRadius: BorderRadius.circular(Radii.input),
                          borderSide: BorderSide(color: k.warn.ink, width: 1.5))),
            ),
          ),
        );

    final notes = [
      if (short) Text(s.moreThanAvailable((_available[row.id] ?? 0) ~/ row.unit.unit.factor), style: TextStyle(color: k.bad.ink)),
    ];
    return Padding(
      key: ObjectKey(row),
      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(row.product.product.nameAr,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.type.bodyMedium!.copyWith(fontWeight: FontWeight.w600)),
              DefaultTextStyle.merge(
                style: context.type.labelSmall,
                child: Wrap(spacing: Space.s, children: [Text(code(row.product.product.sku)), ...notes]),
              ),
            ]),
          ),
          gap,
          SizedBox(
            width: _unitWidth,
            child: PopupMenuButton<String>(
              key: ValueKey('unit-$i'),
              tooltip: s.unit,
              onSelected: (id) => id.isEmpty ? _editUnits(row) : _setUnit(row, id),
              itemBuilder: (context) => [
                for (final u in units)
                  PopupMenuItem(
                      value: u.unit.id,
                      child: Row(children: [
                        Expanded(
                            child: Text(u.unit.factor == 1
                                ? u.kind.nameAr
                                : '${u.kind.nameAr} (${u.unit.factor} ${units.first.kind.nameAr})')),
                        if (u.unit.id == row.unit.unit.id) Icon(Icons.check, color: k.action),
                      ])),
                if (ref.may(Permission.catalogManage)) ...[
                  const PopupMenuDivider(),
                  PopupMenuItem(
                      value: '',
                      child: Row(children: [
                        const Icon(Icons.edit_outlined),
                        const SizedBox(width: Space.s),
                        Expanded(child: Text(s.changeUnits)),
                      ])),
                ],
              ],
              child: InputDecorator(
                decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: Space.s, vertical: 9),
                    suffixIcon: Icon(Icons.expand_more, size: IconSize.normal),
                    suffixIconConstraints: BoxConstraints(minWidth: 28)),
                child: Text(row.unit.kind.nameAr, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ),
          gap,
          cell(s.quantity, row.quantity, row.quantityFocus, _quantityWidth, changed: () => _quote(row)),
          gap,
          cell(_buying ? s.unitCost : s.price, row.price, row.priceFocus, _priceWidth, warn: under, changed: () {
            // Emptied, it follows the price rules again.
            row.own = row.price.text.trim().isNotEmpty;
          }),
          if (!_buying) ...[
            gap,
            cell(s.discountWord, row.discount, row.discountFocus, _quantityWidth, changed: () {}),
          ],
          gap,
          SizedBox(
              width: _totalWidth,
              child: Text(amounts == null ? '—' : money(amounts.total),
                  textAlign: TextAlign.center, style: context.type.titleSmall)),
          SizedBox(
              width: _endWidth,
              child: IconButton(
                  tooltip: s.remove, onPressed: () => _remove(row), icon: const Icon(Icons.close))),
        ]),
        if (_buying && row.expires) ...[
          const SizedBox(height: Space.s),
          Row(children: [
            SizedBox(width: 220, child: field(row.batch, s.batchNumber)),
            const SizedBox(width: Space.s),
            OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text(row.expiry == null ? s.expiryDate : code(row.expiry!)),
                onPressed: () async {
                  final today = DateTime.now();
                  final date = await showDatePicker(
                      context: context,
                      firstDate: DateTime(today.year - 1),
                      lastDate: DateTime(today.year + 20),
                      initialDate: today);
                  if (date != null && mounted) {
                    row.expiry = date.toIso8601String().substring(0, 10);
                    _change();
                  }
                }),
          ]),
        ],
      ]),
    );
  }

  /// Below cost is said, and nothing is stopped by it; an error is what stopped the posting.
  Widget _warnings(Strings s) {
    final under = [for (final r in _rows) if (_underCost(r)) r];
    if (under.isEmpty && _error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Space.sm),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (under.isNotEmpty)
          NoticeBar(
              [
                s.underCostTitle,
                for (final r in under.take(3))
                  s.underCostLine(
                      r.product.product.nameAr,
                      money(divideRounded(_amounts(r)!.gross - _amounts(r)!.discount, _count(r)!)),
                      '${money(divideRounded(r.cost! * r.unit.unit.factor, 10000))} / ${r.unit.kind.nameAr}'),
                if (under.length > 3) '+${under.length - 3}',
              ].join('\n'),
              icon: Icons.warning_amber,
              tone: StatusTone.warning),
        if (under.isNotEmpty && _error != null) const SizedBox(height: Space.s),
        ErrorText(_error),
      ]),
    );
  }

  Widget _foot(Strings s) {
    final party = _parties.where((p) => p.id == _party).firstOrNull;
    final total = _total, before = party?.balance ?? 0;
    // Theirs counts below zero, and so does what a purchase adds.
    final due = _buying ? before - total + _paidNow : before + total - _paidNow;
    final save = FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: const Size(168, 52)),
        onPressed: _busy ? null : _save,
        icon: const Icon(Icons.check),
        label: Text(_selling ? s.postInvoice : s.save));
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (_pays) ...[
          Wrap(spacing: Space.s, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Segments<String>(
                value: _terms,
                options: {'none': s.paidNothing, 'part': s.paidPart, 'full': s.paidInFull},
                onChanged: (v) => setState(() {
                      _terms = v;
                      _touched = true;
                    })),
            if (_terms == 'part')
              SizedBox(
                  width: 140,
                  child: TextField(
                      controller: _paid,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => _change(),
                      decoration: InputDecoration(labelText: s.paidWord))),
            if (_terms != 'none') ...[
              SizedBox(
                  width: 170,
                  child: Choice<String>(
                      label: s.method,
                      value: _method,
                      options: {
                        'cash': s.methodCash,
                        'bank_transfer': s.methodBank,
                        'wallet': s.wallet,
                        'instapay': s.instapay
                      },
                      onChanged: (v) => setState(() => _method = v!))),
              if (_method != 'cash')
                SizedBox(width: 220, child: field(_reference, _method == 'wallet' ? s.walletReference : s.bankReference)),
            ],
          ]),
          const SizedBox(height: Space.sm),
        ],
        if (widget._kind == _Kind.prepared) ...[
          Row(children: [
            Expanded(child: field(_note, s.note)),
            const SizedBox(width: Space.m),
            Tooltip(
              message: s.addGoodsToLoadHint,
              child: FilterChip(
                  label: Text(s.addGoodsToLoad),
                  avatar: _toLoad ? const Icon(Icons.check) : null,
                  selected: _toLoad,
                  onSelected: (v) => setState(() => _toLoad = v)),
            ),
          ]),
          const SizedBox(height: Space.sm),
        ],
        Row(children: [
          Expanded(child: Figure(label: s.invoiceValue, value: money(total))),
          Expanded(child: Figure(label: s.previousBalance, value: balanceText(s, before))),
          Expanded(child: Figure(label: s.totalDue, value: balanceText(s, due))),
          const SizedBox(width: Space.m),
          save,
        ]),
      ]),
    );
  }
}
