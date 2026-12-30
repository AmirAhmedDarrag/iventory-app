import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'approvals_screen.dart' show askReason;
import 'common.dart';
import 'customers_screen.dart' show customerForm;
import 'office_invoice.dart' show balanceText, printPaper;
import 'paper_search.dart';
import 'parked.dart';
import 'products_screen.dart' show productForm;
import 'stock_screen.dart' show supplierForm;

part 'invoice_grid.dart';

/// Whom an invoice may be made out to. [balance] is what they owe; for a
/// supplier what is owed to them counts below zero.
typedef _Party = ({String id, String name, String detail, List<String> codes, int balance});

/// An invoice on a page of its own, over the whole window: whom it is for, then
/// one product after another found by typing, then what it comes to. Sales,
/// purchases and returns both ways are entered, found again, corrected and
/// printed here.
///
/// Answers the id of the last paper that was saved or undone, or the trip of a
/// prepared one; null when nothing was changed.
class InvoicePage extends ConsumerStatefulWidget {
  /// A new one of this [kind], or on this [paper].
  const InvoicePage({super.key, required PaperKind this.kind, this.paper, this.warehouseId, this.parked})
      : tripId = null,
        onRound = const [],
        detail = null;

  /// One made out for a customer of the trip [tripId], or the change of [detail].
  const InvoicePage.prepared({super.key, required String this.tripId, this.onRound = const [], this.detail})
      : kind = null,
        parked = null,
        paper = null,
        warehouseId = null;

  /// Null for one prepared for a trip.
  final PaperKind? kind;
  final PaperDetail? paper;

  /// What was put aside, to go on with.
  final ParkedPaper? parked;
  final String? warehouseId, tripId;

  /// The trip's customers, offered first.
  final List<Customer> onRound;
  final PreparedDetail? detail;

  /// Over everything, the navigation too: what was typed cannot be lost by
  /// pressing another page.
  Future<String?> open(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).push<String>(MaterialPageRoute(builder: (_) => this));

  @override
  ConsumerState<InvoicePage> createState() => _InvoicePageState();
}

class _InvoicePageState extends ConsumerState<InvoicePage> {
  final _partyFocus = FocusNode(), _productFocus = FocusNode(), _page = FocusNode();
  final _scroll = ScrollController();
  final _note = TextEditingController(), _paid = TextEditingController(), _reference = TextEditingController();
  final _off = TextEditingController(), _sku = TextEditingController();
  final _rows = <_Row>[];
  List<InvoiceProduct> _products = const [];
  List<_Party> _parties = const [];
  Map<String, String> _warehouses = const {};
  Map<Bucket, Map<String, int>> _available = const {};
  String? _party, _warehouse, _error;
  var _ready = false, _busy = false, _touched = false;

  /// The paper on the page, once it has been saved or found. While [_editing]
  /// its fields are open; otherwise it is only shown.
  PaperDetail? _shown;
  var _editing = false;

  /// The original invoice of a return.
  ({String id, String number})? _against;

  /// The day it is entered for; null is now.
  DateTime? _day;
  var _full = false;
  var _method = 'cash';
  late var _toLoad = widget.detail == null || widget.detail!.invoice.dispatchOrderId != null;
  _Row? _current;
  LastDeal? _last;
  String? _done;

  /// Whether what is shown was saved just now.
  var _fresh = false;

  bool get _prepared => widget.kind == null;

  /// A prepared invoice is laid out as a sale.
  PaperKind get _kind => widget.kind ?? PaperKind.sale;
  bool get _buying => _kind.buying;
  bool get _returning => _kind.returning;
  bool get _locked => _shown != null && !_editing;
  bool get _mayEnter => _prepared || ref.may(_kind.manages);

  /// Whether goods leave the warehouse with it.
  bool get _takes => _kind == PaperKind.sale || _kind == PaperKind.purchaseReturn;

  /// Paid here: with a customer always, and with a supplier on a new paper by
  /// whoever keeps the cash; afterwards that is a voucher of its own.
  bool get _pays => !_prepared && (!_buying || _shown == null && ref.may(Permission.financeManage));

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    _load();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    for (final c in [_note, _paid, _reference, _off, _sku]) {
      c.dispose();
    }
    for (final row in _rows) {
      row.dispose();
    }
    for (final f in [_partyFocus, _productFocus, _page]) {
      f.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- Choices

  Future<List<_Party>> _loadParties() async {
    final services = ref.services;
    final s = Strings.of(context);
    if (_buying) {
      final known = {for (final x in await services.inventory.supplierList()) x.supplier.id: x};
      return [
        for (final x in await services.inventory.sellers())
          (
            id: x.id,
            name: x.name,
            detail: [if (x.other) s.customerWord, code(known[x.id]?.supplier.phone ?? '')].join('  '),
            codes: [known[x.id]?.supplier.phone ?? ''],
            balance: -(known[x.id]?.balance ?? 0),
          )
      ];
    }
    final known = {for (final c in await services.customers.list()) c.customer.id: c};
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
          balance: known[x.id]?.balance ?? 0,
        )
    ];
    return [...all.where((p) => first.contains(p.id)), ...all.where((p) => !first.contains(p.id))];
  }

  Future<void> _loadChoices() async {
    final services = ref.services;
    final warehouses = _prepared ? const <Warehouse>[] : await services.inventory.warehouses();
    final products = await services.catalog.forInvoices();
    if (!mounted) return;
    final parties = await _loadParties();
    if (!mounted) return;
    setState(() {
      _products = products;
      _parties = parties;
      _warehouses = {for (final w in warehouses) w.id: w.name};
      if (!_warehouses.containsKey(_warehouse)) {
        _warehouse = _warehouses.containsKey(widget.warehouseId) ? widget.warehouseId : _warehouses.keys.firstOrNull;
      }
      final byId = {for (final p in products) p.product.id: p};
      for (final r in _rows) {
        r.product = byId[r.id] ?? r.product;
      }
    });
  }

  Future<void> _load() async {
    await _loadChoices();
    if (!mounted) return;
    final detail = widget.detail;
    if (detail != null) {
      final byId = {for (final p in _products) p.product.id: p};
      _rows.addAll([
        for (final i in detail.items)
          if (byId[i.productId] case final p?)
            _Row(p, i.productUnitId,
                quantity: i.unitQty, price0: i.unitPrice, discount: i.discount, own: i.priceSource == 'override'),
      ]);
      _party = detail.customer.id;
      _note.text = detail.invoice.note ?? '';
      _lost(detail.items.length - _rows.length);
    }
    setState(() {
      _shown = widget.paper;
      if (widget.parked case final parked?) _resume(parked);
      _ready = true;
    });
    await _loadStock();
    // Prices that follow the rules may have changed since.
    if (detail != null || widget.parked != null) await _quoteAll();
    if (!mounted) return;
    if (_locked) return _page.requestFocus();
    if (!_mayEnter) {
      // Nothing can be entered here: only an earlier paper is of use.
      await _search();
      if (mounted && _shown == null) Navigator.pop(context, _done);
      return;
    }
    _focusStart();
  }

  void _resume(ParkedPaper p) {
    final byId = {for (final x in _products) x.product.id: x};
    for (final l in p.lines) {
      if (byId[l.productId] case final product?) {
        _rows.add(_Row(product, l.unitId, own: l.own)
          ..quantity.text = l.quantity
          ..price.text = l.price
          ..discount.text = l.discount
          ..percent.text = l.percent
          ..byPercent = l.byPercent
          ..condition = l.condition
          ..batch.text = l.batch
          ..expiry = l.expiry
          .._exact = l.exact);
      }
    }
    _shown = p.editing;
    _editing = p.editing != null;
    _party = p.party;
    if (_warehouses.containsKey(p.warehouse)) _warehouse = p.warehouse;
    _note.text = p.note;
    _paid.text = p.paid;
    _reference.text = p.reference;
    _off.text = p.off;
    _full = p.full;
    _method = p.method;
    _day = p.day;
    _against = p.against;
    _touched = true;
    _lost(p.lines.length - _rows.length);
  }

  bool get _mayPark => !_prepared && !_locked && _ready && (_rows.isNotEmpty || _party != null);

  /// Puts it aside as it is, unsaved, and leaves the page free for something else.
  void _park() {
    if (_busy || !_mayEnter || !_mayPark) return;
    ref.read(parkedProvider.notifier).add(ParkedPaper(
        userId: ref.actor.userId,
        kind: _kind,
        party: _party,
        partyName: _parties.where((p) => p.id == _party).firstOrNull?.name,
        net: _figures().net,
        warehouse: _warehouse,
        lines: [
          for (final r in _rows)
            (
              productId: r.id,
              unitId: r.unitId,
              quantity: r.quantity.text,
              price: r.price.text,
              discount: r.discount.text,
              percent: r.percent.text,
              byPercent: r.byPercent,
              own: r.own,
              condition: r.condition,
              batch: r.batch.text,
              expiry: r.expiry,
              exact: r._exact,
            )
        ],
        note: _note.text,
        paid: _paid.text,
        reference: _reference.text,
        off: _off.text,
        full: _full,
        method: _method,
        day: _day,
        against: _against,
        editing: _editing ? _shown : null));
    Navigator.pop(context, _done);
  }

  void _focusStart() => (_party == null ? _partyFocus : _productFocus).requestFocus();

  /// Products may be gone, or archived with their units.
  void _lost(int count) {
    if (count > 0) _error = Strings.of(context).errArchivedLines(count);
  }

  Future<void> _loadStock() async {
    final inventory = ref.services.inventory;
    final trip = widget.tripId;
    final warehouse =
        _warehouse ?? (trip == null ? null : (await ref.services.distribution.trips(id: trip)).single.trip.warehouseId);
    if (warehouse == null) return;
    final available = {
      for (final b in _returning && _buying ? returnConditions : const [Bucket.sellable])
        b: await inventory.availableIn(warehouse, b)
    };
    // What the paper being corrected took comes back first.
    if (_shown case final old? when _editing && _takes && old.warehouseId == warehouse) {
      for (final l in old.lines) {
        final there = available[l.condition];
        if (there != null) there[l.productId] = (there[l.productId] ?? 0) + l.quantity * l.factor;
      }
    }
    final costs = <String, int?>{
      if (_kind == PaperKind.sale)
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

  // ---------------------------------------------------------------- Which paper

  void _clear() {
    final old = [..._rows];
    _rows.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final r in old) {
        r.dispose();
      }
    });
    for (final c in [_note, _paid, _reference, _off, _sku]) {
      c.clear();
    }
    _party = null;
    _against = null;
    _day = null;
    _full = false;
    _method = 'cash';
    _error = null;
    _touched = false;
    _editing = false;
    _fresh = false;
    _shown = null;
    _current = null;
    _last = null;
  }

  /// Asks before what was typed is lost.
  Future<bool> _mayLeave() async {
    if (_locked || !_touched || _rows.isEmpty) return true;
    final s = Strings.of(context);
    return confirm(context, title: s.leaveInvoice, body: s.leaveInvoiceBody, action: s.leaveWord, stay: s.stayWord);
  }

  Future<void> _new() async {
    if (_busy || !_mayEnter || !await _mayLeave() || !mounted) return;
    setState(_clear);
    _partyFocus.requestFocus();
    await _loadChoices();
    await _loadStock();
  }

  Future<void> _show(String id) async {
    final paper = await ref.services.officeInvoices.open(_kind, id);
    if (!mounted) return;
    setState(() {
      _clear();
      _shown = paper;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _page.requestFocus();
  }

  Future<void> _search() async {
    if (_busy) return;
    final id = await findPaper(context, _kind);
    if (id == null || !mounted || !await _mayLeave()) return;
    if (!mounted) return;
    await attempt(context, () => _show(id));
  }

  /// Opens the fields of the paper that is shown.
  Future<void> _edit() async {
    final paper = _shown;
    if (paper == null || !_locked || !paper.posted || !paper.office || !_mayEnter) return;
    final byId = {for (final p in _products) p.product.id: p};
    setState(() {
      for (final l in paper.lines) {
        if (byId[l.productId] case final p?) _rows.add(_Row.of(p, l));
      }
      _lost(paper.lines.length - _rows.length);
      _editing = true;
      _party = paper.partyId;
      if (_warehouses.containsKey(paper.warehouseId)) _warehouse = paper.warehouseId;
      _note.text = paper.note ?? '';
      _full = paper.paid == paper.total && paper.total != 0;
      _paid.text = paper.paid == 0 ? '' : formatHundredths(paper.paid);
      _method = paper.bank ? 'bank_transfer' : 'cash';
      if (paper.against case final id?) _against = (id: id, number: paper.againstNumber ?? '');
    });
    _productFocus.requestFocus();
    await _loadStock();
  }

  Future<void> _delete() async {
    final paper = _shown;
    if (paper == null || !_locked || !paper.posted || !_mayEnter) return;
    final s = Strings.of(context);
    final entering = ref.services.entering, actor = ref.actor;
    // A return a representative brought was approved with its trip.
    if (_kind == PaperKind.saleReturn && !paper.office) return;
    final undone = await askReason(
        context,
        '${s.deletePaper} ${code(paper.number)}',
        (reason) => switch (_kind) {
              PaperKind.sale => entering.undoSale(actor, paper.id, reason, office: paper.office),
              PaperKind.saleReturn => entering.undoReturn(actor, paper.id, reason),
              PaperKind.purchase => entering.undoPurchase(actor, paper.id, reason),
              PaperKind.purchaseReturn => entering.undoSentBack(actor, paper.id, reason),
            },
        hint: switch (_kind) {
          PaperKind.sale => paper.office ? s.undoOfficeSaleHint : null,
          PaperKind.saleReturn => s.undoReturnHint,
          PaperKind.purchase => s.cancelReceiptHint,
          PaperKind.purchaseReturn => s.undoSentBackHint,
        });
    if (!undone || !mounted) return;
    _done = paper.id;
    await _show(paper.id);
    await _loadChoices();
    await _loadStock();
  }

  Future<void> _print({bool brief = false}) async {
    if (_shown case final paper? when _locked) await printPaper(context, ref, paper, brief: brief);
  }

  Future<void> _refresh() async {
    if (_busy) return;
    await _loadChoices();
    await _loadStock();
    if (!_locked) await _quoteAll();
  }

  Future<void> _exit() async {
    if (await _mayLeave() && mounted) Navigator.pop(context, _done);
  }

  /// Puts the items of another invoice on this one. On a return it is the
  /// invoice they were sold or bought on, and only what is left of it.
  Future<void> _take() async {
    final s = Strings.of(context);
    final party = _parties.where((p) => p.id == _party).firstOrNull;
    final id = await findPaper(context, _kind.original, search: _returning ? party?.name ?? '' : '', posted: true);
    if (id == null || !mounted) return;
    await attempt(context, () async {
      final office = ref.services.officeInvoices;
      final paper = await office.open(_kind.original, id);
      final lines = _returning ? await office.returnable(paper) : paper.lines;
      if (!mounted) return;
      if (lines.isEmpty) return say(context, s.nothingLeftToReturn);
      final byId = {for (final p in _products) p.product.id: p};
      final rows = [
        for (final l in lines)
          if (byId[l.productId] case final p?) _Row.of(p, l, copied: true)
      ];
      setState(() {
        if (_returning) {
          final old = [..._rows];
          _rows.clear();
          WidgetsBinding.instance.addPostFrameCallback((_) => [for (final r in old) r.dispose()]);
          _party = paper.partyId;
          _against = (id: paper.id, number: paper.number);
          if (_warehouses.containsKey(paper.warehouseId)) _warehouse = paper.warehouseId;
        }
        _rows.addAll(rows);
        _touched = true;
        _error = null;
        _lost(lines.length - rows.length);
      });
      await _loadStock();
      if (mounted && rows.isNotEmpty) rows.first.quantityFocus.requestFocus();
    });
  }

  // ---------------------------------------------------------------- Lines

  void _change() => setState(() {
        _touched = true;
        // What stopped the saving is being put right.
        _error = null;
      });

  void _focused(_Row row) {
    if (_current == row) return;
    setState(() {
      _current = row;
      _last = null;
    });
    final party = _party;
    if (party == null) return;
    ref.services.officeInvoices.lastDeal(buying: _buying, partyId: party, productId: row.id).then((deal) {
      if (mounted && _current == row && _party == party) setState(() => _last = deal);
    });
  }

  /// Puts what the product usually goes for into the price field, unless one was
  /// typed: by the price rules on a sale, and otherwise what was last agreed with
  /// them, less what was taken off it on a return.
  Future<void> _quote(_Row row) async {
    if (row.own) return;
    final unit = row.unit.unit;
    final office = ref.services.officeInvoices, party = _party;
    int? price;
    if (_kind != PaperKind.sale && party != null) {
      final deal = await office.lastDeal(buying: _buying, partyId: party, productId: row.id);
      if (deal != null) {
        final each = _returning ? deal.price * deal.quantity - deal.discount : deal.price * deal.quantity;
        price = divideRounded(each * unit.factor, deal.quantity * deal.factor);
      }
    }
    if (price == null && _buying) {
      final cost = await ref.services.inventory.averageCost(_warehouse ?? '', row.id);
      if (cost != null) price = divideRounded(cost * unit.factor, 10000);
    }
    if (price == null && !_buying) {
      price = (await office.priceOf(unit.id, customerId: party ?? '', quantity: _count(row) ?? 1))?.amount;
    }
    if (!mounted || row.own || row.unit.unit.id != unit.id || !_rows.contains(row)) return;
    setState(() {
      row.price.text = price == null ? '' : formatHundredths(price);
      row.follow();
    });
  }

  Future<void> _quoteAll() async {
    for (final row in [..._rows]) {
      await _quote(row);
    }
  }

  Future<void> _add(InvoiceProduct product) async {
    final again = _rows.where((r) => r.id == product.product.id && !r.expires).firstOrNull;
    if (again != null) {
      again.quantity.text = '${(int.tryParse(again.quantity.text.trim()) ?? 0) + 1}';
      again.follow();
      _change();
      again.quantityFocus.requestFocus();
      await _quote(again);
      return;
    }
    final row = _Row(product, product.units.first.unit.id);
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
    await _quote(row);
    await _loadStock();
  }

  /// The item's own number, or the barcode a reader typed.
  void _addByNumber(String typed) {
    final wanted = findKey(typed);
    if (wanted.isEmpty) return;
    final found = _products
        .where((p) => findKey(p.product.sku) == wanted || p.units.any((u) => findKey(u.unit.barcode ?? '') == wanted))
        .firstOrNull;
    if (found == null) return setState(() => _error = '${Strings.of(context).noSuchItem}: $typed');
    _sku.clear();
    _add(found);
  }

  void _remove(_Row row) {
    setState(() {
      _rows.remove(row);
      if (_current == row) _current = null;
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
      // The same goods in a larger unit cost more; a sale goes by the price rules.
      if (_kind != PaperKind.sale) {
        final was = _try(row.price);
        if (was != null) row.price.text = formatHundredths(divideRounded(was * row.unit.unit.factor, before));
        row.follow();
      } else {
        row.own = false;
      }
    });
    if (_kind == PaperKind.sale) await _quote(row);
  }

  /// The product's own units, changed without leaving the invoice.
  Future<void> _editUnits(_Row row) async {
    if (await productForm(context, ref, product: row.product.product, unitsOnly: true) == null) return;
    final products = await ref.services.catalog.forInvoices();
    if (!mounted) return;
    final byId = {for (final p in products) p.product.id: p};
    setState(() {
      _products = products;
      for (final r in _rows) {
        final factor = r.unit.unit.factor;
        r.product = byId[r.id] ?? r.product;
        if (r.product.units.every((u) => u.unit.id != r.unitId)) {
          r.unitId =
              (r.product.units.where((u) => u.unit.factor == factor).firstOrNull ?? r.product.units.first).unit.id;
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
    final id =
        await (_buying ? supplierForm(context, ref, null, false, typed) : customerForm(context, ref, typed: typed));
    if (id == null || !mounted) return;
    final parties = await _loadParties();
    if (!mounted) return;
    setState(() => _parties = parties);
    await _choose(id);
  }

  Future<void> _choose(String id) async {
    setState(() {
      // The original invoice was somebody else's.
      if (_party != id) _against = null;
      _party = id;
      _touched = true;
      _error = null;
    });
    _productFocus.requestFocus();
    // Another customer may have prices of their own.
    await _quoteAll();
  }

  // ---------------------------------------------------------------- Figures

  LineAmounts? _amounts(_Row row, [int extra = 0]) {
    final quantity = _count(row), price = _try(row.price), discount = (_try(row.discount) ?? 0) + extra;
    if (quantity == null || price == null || price < 0 || discount < 0 || discount > price * quantity) return null;
    return LineAmounts.of(
        unitPrice: price,
        quantity: quantity,
        discount: discount,
        taxRateBp: _buying ? 0 : row.product.product.taxRateBp);
  }

  /// The discount on the whole invoice, shared out by what each line comes to.
  List<int> _shares() {
    final off = max(_try(_off) ?? 0, 0);
    final nets = [
      for (final r in _rows)
        if (_amounts(r) case final a?) a.gross - a.discount else 0
    ];
    final whole = nets.fold(0, (a, b) => a + b);
    if (off == 0 || whole == 0) return List.filled(_rows.length, 0);
    var left = min(off, whole), rest = whole;
    return [
      for (final net in nets)
        () {
          final share = rest == 0 ? 0 : divideRounded(left * net, rest);
          left -= share;
          rest -= net;
          return share;
        }()
    ];
  }

  ({int gross, int lines, int off, int tax, int net}) _figures() {
    if (_shown case final p? when _locked) {
      return (gross: p.subtotal, lines: p.discount, off: 0, tax: p.tax, net: p.total);
    }
    final shares = _shares();
    var gross = 0, lines = 0, tax = 0, net = 0;
    for (final (i, r) in _rows.indexed) {
      final a = _amounts(r, shares[i]);
      if (a == null) continue;
      gross += a.gross;
      lines += a.discount - shares[i];
      tax += a.tax;
      net += a.total;
    }
    return (gross: gross, lines: lines, off: shares.fold(0, (a, b) => a + b), tax: tax, net: net);
  }

  int _paidNow(int net) => _locked
      ? _shown!.paid
      : !_pays
          ? 0
          : _full
              ? net
              : _try(_paid) ?? 0;

  /// What a paper adds to what the party owes.
  int _effect(int net, int paid) => switch (_kind) {
        PaperKind.sale => net - paid,
        PaperKind.saleReturn => paid - net,
        PaperKind.purchase => paid - net,
        PaperKind.purchaseReturn => net - paid,
      };

  /// What they owed before this paper; the one being corrected does not count.
  int _before() {
    if (_shown case final p? when _locked) return p.before;
    final balance = _parties.where((p) => p.id == _party).firstOrNull?.balance ?? 0;
    final old = _shown;
    if (old == null || old.partyId != _party) return balance;
    // What was paid on a purchase is a voucher, and stays.
    return balance - _effect(old.total, _buying ? 0 : old.paid);
  }

  /// Whether the line brings in less than it cost, before tax.
  bool _underCost(_Row row, int share) {
    final amounts = _kind != PaperKind.sale ? null : _amounts(row, share), cost = row.cost;
    if (amounts == null || cost == null) return false;
    return (amounts.gross - amounts.discount) * 10000 < cost * _count(row)! * row.unit.unit.factor;
  }

  int _stockOf(_Row row) =>
      _available[_kind == PaperKind.purchaseReturn ? row.condition : Bucket.sellable]?[row.id] ?? 0;

  /// Pieces of the product asked for on every line together, past what there is.
  bool _tooMany(_Row row) =>
      _takes &&
      _available.isNotEmpty &&
      _rows
              .where((r) => r.id == row.id && (_kind == PaperKind.sale || r.condition == row.condition))
              .fold<int>(0, (sum, r) => sum + (_count(r) ?? 0) * r.unit.unit.factor) >
          _stockOf(row);

  // ---------------------------------------------------------------- Saving

  Future<String> _post() async {
    final party = _party;
    if (party == null) throw const RecordException(RecordError.required, 'party');
    if (_rows.isEmpty) throw const RecordException(RecordError.required, 'lines');
    final entering = ref.services.entering, actor = ref.actor, old = _shown;
    final off = amount(_off) ?? 0;
    if (off < 0 || off > _figures().gross - _figures().lines)
      throw const RecordException(RecordError.invalid, 'discount');
    final shares = _shares();
    if (_kind == PaperKind.sale) {
      final lines = [
        for (final (i, r) in _rows.indexed)
          OfficeLineInput(
              productUnitId: r.unit.unit.id,
              quantity: whole(r.quantity) ?? (throw const RecordException(RecordError.required, 'quantity')),
              price: r.own ? amount(r.price) : null,
              discount: (amount(r.discount) ?? 0) + shares[i])
      ];
      if (widget.tripId case final trip?) {
        await entering.prepare(actor,
            id: widget.detail?.invoice.id,
            tripId: trip,
            customerId: party,
            note: _note.text,
            addToLoad: _toLoad,
            lines: lines);
        return trip;
      }
      final warehouse = _need(_warehouse);
      return old == null
          ? entering.sell(actor,
              warehouseId: warehouse,
              customerId: party,
              lines: lines,
              method: _method,
              reference: _reference.text,
              note: _note.text,
              paid: _paidInput(),
              issuedAt: _at)
          : entering.replaceSale(actor, old.id,
              warehouseId: warehouse,
              customerId: party,
              lines: lines,
              method: _method,
              reference: _reference.text,
              note: _note.text,
              paid: _paidInput());
    }
    final lines = [for (final (i, r) in _rows.indexed) r.input(shares[i], expiring: _kind == PaperKind.purchase)];
    final warehouse = _need(_warehouse), against = _against?.id, note = _note.text;
    return switch (_kind) {
      PaperKind.saleReturn => old == null
          ? entering.takeReturn(actor,
              warehouseId: warehouse,
              customerId: party,
              lines: lines,
              paid: _paidInput(),
              method: _method,
              reference: _reference.text,
              invoiceId: against,
              note: note,
              at: _at)
          : entering.replaceReturn(actor, old.id,
              warehouseId: warehouse,
              customerId: party,
              lines: lines,
              paid: _paidInput(),
              method: _method,
              reference: _reference.text,
              invoiceId: against,
              note: note),
      PaperKind.purchase => old == null
          ? entering.purchase(actor,
              warehouseId: warehouse,
              supplierId: party,
              lines: lines,
              paid: _paidInput(),
              method: _method,
              reference: _reference.text,
              note: note,
              at: _at)
          : entering.replacePurchase(actor, old.id, warehouseId: warehouse, supplierId: party, lines: lines, note: note),
      _ => old == null
          ? entering.sendBack(actor,
              warehouseId: warehouse,
              supplierId: party,
              lines: lines,
              paid: _paidInput(),
              method: _method,
              reference: _reference.text,
              receipt: against,
              note: note,
              at: _at)
          : entering.replaceSentBack(actor, old.id,
              warehouseId: warehouse, supplierId: party, lines: lines, receipt: against, note: note),
    };
  }

  static String _need(String? warehouse) =>
      warehouse ?? (throw const RecordException(RecordError.required, 'warehouse'));

  /// Null for the whole of it.
  int? _paidInput() => !_pays
      ? 0
      : _full
          ? null
          : amount(_paid) ?? 0;

  /// Another day at this time of day; null is now.
  int? get _at {
    final day = _day, now = DateTime.now();
    return day == null
        ? null
        : DateTime(day.year, day.month, day.day, now.hour, now.minute, now.second).millisecondsSinceEpoch;
  }

  Future<void> _save({bool print = false}) async {
    if (_busy || _locked || !_ready || !_mayEnter) return;
    final s = Strings.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final done = await _post();
      if (!mounted) return;
      if (_prepared) return Navigator.pop(context, done);
      _done = done;
      await _show(done);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _fresh = true;
      });
      await _loadChoices();
      await _loadStock();
      if (print) await _print(brief: true);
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

  // ---------------------------------------------------------------- The page

  /// The keys of the buttons work wherever the cursor is, and when it is
  /// nowhere, as long as nothing is open over the page.
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted || ModalRoute.of(context)?.isCurrent != true) return false;
    final held = HardwareKeyboard.instance;
    if (event.logicalKey == LogicalKeyboardKey.enter && (held.isControlPressed || held.isMetaPressed)) {
      _save();
      return true;
    }
    final run = switch (event.logicalKey) {
      LogicalKeyboardKey.f11 => _save,
      LogicalKeyboardKey.f12 => () => _save(print: true),
      _ when _prepared => null,
      LogicalKeyboardKey.f2 => _edit,
      LogicalKeyboardKey.f3 => _new,
      LogicalKeyboardKey.f5 => _refresh,
      LogicalKeyboardKey.f7 => _park,
      LogicalKeyboardKey.f8 => _print,
      LogicalKeyboardKey.f9 => _search,
      _ => null,
    };
    run?.call();
    return run != null;
  }

  String _title(Strings s) {
    if (_prepared) {
      return widget.detail == null ? s.prepareInvoice : '${s.editInvoice} ${code(widget.detail!.invoice.number)}';
    }
    if (_shown case final p?) return '${_editing ? '${s.editPaper} ' : ''}${paperWord(s, _kind)} ${code(p.number)}';
    return switch (_kind) {
      PaperKind.sale => s.newSaleInvoice,
      PaperKind.saleReturn => s.newSaleReturn,
      PaperKind.purchase => s.newPurchaseInvoice,
      PaperKind.purchaseReturn => s.newPurchaseReturn,
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return PopScope(
      canPop: false,
      onPopInvoked: (left) {
        if (!left) _exit();
      },
      child: Focus(
        focusNode: _page,
        child: Scaffold(
          body: SafeArea(
            child: DeskPage(
              title: _title(s),
              badge: _shown == null || _editing
                  ? null
                  : _fresh
                      ? StatusBadge(label: s.savedNow, tone: StatusTone.success)
                      : paperStatus(s, _shown!.status),
              note: _editing ? s.replaceHint : null,
              child: !_ready
                  ? const Waiting()
                  : context.narrow
                      ? _phone(s)
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: Space.m),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            _head(s),
                            const SizedBox(height: Space.s),
                            Expanded(child: _grid(s)),
                            _warnings(s),
                            const SizedBox(height: Space.s),
                            _foot(s),
                            const SizedBox(height: Space.s),
                            _buttons(s),
                            const SizedBox(height: Space.sm),
                          ]),
                        ),
            ),
          ),
        ),
      ),
    );
  }

  /// Everything scrolls but the total and the buttons.
  Widget _phone(Strings s) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Space.m, Space.s, Space.m, Space.m),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _head(s),
              const SizedBox(height: Space.sm),
              if (!_locked) ...[_productField(s), const SizedBox(height: Space.sm)],
              if (_locked)
                for (final l in _shown!.lines) _shownCard(s, l)
              else if (_rows.isEmpty)
                EmptyState(icon: Icons.playlist_add, message: s.invoiceEmpty)
              else
                for (var i = 0; i < _rows.length; i++) _card(s, i),
              _warnings(s),
              const SizedBox(height: Space.sm),
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  ..._terms(s),
                  _sums(s),
                ]),
              ),
            ]),
          ),
        ),
        Material(
          color: context.k.surface,
          shape: Border(top: BorderSide(color: context.k.rule)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.sm),
            child: Row(children: [
              Expanded(child: Figure(label: s.netWord, value: money(_figures().net))),
              for (final a in _actions(s))
                if (a.run != null && a.phone && !a.main)
                  IconButton(tooltip: a.label, onPressed: a.run, icon: Icon(a.icon)),
              for (final a in _actions(s))
                if (a.run != null && a.main) ...[
                  const SizedBox(width: Space.s),
                  FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                      onPressed: a.run,
                      icon: Icon(a.icon),
                      label: Text(a.label)),
                ],
            ]),
          ),
        ),
      ]);

  /// A fact of the paper that cannot be typed.
  Widget _box(String label, String value) => InputDecorator(
        decoration: InputDecoration(
            labelText: label, isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13)),
        child: Text(value.isEmpty ? '—' : value, maxLines: 1, overflow: TextOverflow.ellipsis),
      );

  String _dayText(int? at) =>
      code((at == null ? DateTime.now() : DateTime.fromMillisecondsSinceEpoch(at)).toIso8601String().substring(0, 10));

  Widget _head(Strings s) {
    final shown = _shown;
    final party = _parties.where((p) => p.id == _party).firstOrNull;
    final mayAdd = ref.may(_buying ? Permission.purchasesManage : Permission.customersManage);
    final partyWord = _buying ? s.supplier : s.customerWord;
    final number =
        _box(_returning ? s.returnNumber : s.paperNumber, shown == null ? s.numberOnSaving : code(shown.number));
    final day = shown != null
        ? _box(s.date, _dayText(shown.at))
        : InkWell(
            key: const ValueKey('day'),
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                  context: context, firstDate: DateTime(now.year - 5), lastDate: now, initialDate: _day ?? now);
              if (picked != null && mounted) {
                setState(() => _day = DateUtils.isSameDay(picked, now) ? null : picked);
              }
            },
            child: _box(s.date, _dayText(_day?.millisecondsSinceEpoch)));
    final who = _locked
        ? _box(partyWord, shown!.party)
        : FindField<_Party>(
            key: const ValueKey('party'),
            label: party != null ? partyWord : (_buying ? s.findSupplier : s.findCustomer),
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
          );
    final place = _locked
        ? (shown!.warehouse == null ? null : _box(s.warehouse, shown.warehouse!))
        : _warehouses.length < 2
            ? null
            : Choice<String>(
                label: switch (_kind) {
                  PaperKind.sale => s.sellFrom,
                  PaperKind.saleReturn => s.returnTo,
                  PaperKind.purchase => s.warehouse,
                  PaperKind.purchaseReturn => s.returnFrom,
                },
                value: _warehouse,
                options: _warehouses,
                onChanged: (v) {
                  setState(() => _warehouse = v);
                  _loadStock();
                });
    final by = !_locked ? null : [shown!.representative, shown.trip].whereType<String>().join(' · ');
    final terms = _locked
        ? _box(
            s.payment,
            shown!.paid == 0
                ? s.onAccountWord
                : shown.paid == shown.total
                    ? s.cash
                    : s.paidPart)
        : !_pays
            ? null
            : Segments<bool>(
                value: _full,
                options: {true: s.cash, false: s.onAccountWord},
                onChanged: (v) => setState(() {
                      _full = v;
                      _touched = true;
                    }));
    final take = _locked || _prepared
        ? null
        : OutlinedButton.icon(
            onPressed: _take,
            icon: const Icon(Icons.playlist_add),
            label: Text(_returning ? s.fromOriginal : s.fromAnother));
    final against = (_locked ? shown!.againstNumber : _against?.number);
    final link = !_returning
        ? null
        : against != null && against.isNotEmpty
            ? _locked
                ? Text(s.againstPaper(code(against)), style: context.type.titleSmall)
                : InputChip(
                    label: Text(s.againstPaper(code(against))),
                    avatar: const Icon(Icons.link),
                    onDeleted: () => setState(() {
                          _against = null;
                          _touched = true;
                        }))
            : Text(s.freeReturn, style: context.type.bodySmall);
    if (context.narrow) {
      const gap = SizedBox(height: Space.sm);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (!_prepared) ...[
          Row(children: [Expanded(child: number), const SizedBox(width: Space.s), Expanded(child: day)]),
          gap,
        ],
        who,
        if (place != null) ...[gap, place],
        if (by != null && by.isNotEmpty) ...[gap, _box(s.representative, by)],
        if (terms != null) ...[gap, Align(alignment: AlignmentDirectional.centerStart, child: terms)],
        if (take != null || link != null) ...[
          gap,
          Wrap(spacing: Space.s, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
            if (take != null) take,
            if (link != null) link,
          ]),
        ],
      ]);
    }
    const gap = SizedBox(width: Space.s);
    return Panel(
      padding: const EdgeInsets.all(Space.sm),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          if (!_prepared) ...[
            SizedBox(width: 148, child: number),
            gap,
            SizedBox(width: 128, child: day),
            gap,
          ],
          Expanded(flex: 3, child: who),
          if (place != null) ...[gap, SizedBox(width: 180, child: place)],
          if (by != null && by.isNotEmpty) ...[gap, SizedBox(width: 180, child: _box(s.representative, by))],
          if (terms != null) ...[gap, if (_locked) SizedBox(width: 130, child: terms) else terms],
          // Seldom used on a sale, it leaves its room to the lines.
          if (take != null && link == null) ...[
            gap,
            IconButton.outlined(tooltip: s.fromAnother, onPressed: _take, icon: const Icon(Icons.playlist_add)),
          ],
        ]),
        if (link != null) ...[
          const SizedBox(height: Space.s),
          Row(children: [
            if (take != null) ...[take, gap],
            Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: link)),
          ]),
        ],
      ]),
    );
  }

  Widget _productField(Strings s) => FindField<InvoiceProduct>(
        key: const ValueKey('product'),
        label: s.addProductByTyping,
        focusNode: _productFocus,
        items: _products,
        rank: (p, query) => findRank(query,
            name: p.product.nameAr,
            codes: [
              p.product.sku,
              for (final u in p.units)
                if (u.unit.barcode != null) u.unit.barcode!
            ],
            more: p.product.nameEn ?? ''),
        tile: (p) {
          final unit = p.units.first;
          final here = _available[Bucket.sellable]?[p.product.id] ?? 0;
          return (
            title: p.product.nameAr,
            detail: '${code(p.product.sku)}  ·  ${s.available} $here ${unit.kind.nameAr}',
            trailing: _buying || unit.salePrice == null ? '' : money(unit.salePrice!),
          );
        },
        emptyLabel: s.noMatches,
        onPicked: _add,
        addLabel: s.addNamed,
        onAdd: ref.may(Permission.catalogManage) ? _newProduct : null,
      );

  /// Below cost is said, and nothing is stopped by it; an error is what stopped the saving.
  Widget _warnings(Strings s) {
    final shares = _shares();
    final under = [
      for (final (i, r) in _rows.indexed)
        if (_underCost(r, shares[i])) (r, _amounts(r, shares[i])!)
    ];
    if (under.isEmpty && _error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Space.s),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (under.isNotEmpty)
          NoticeBar(
              [
                s.underCostTitle,
                for (final (r, a) in under.take(3))
                  s.underCostLine(
                      r.product.product.nameAr,
                      money(divideRounded(a.gross - a.discount, _count(r)!)),
                      // The warning is for whoever sells; the cost only for whoever may know it.
                      ref.may(Permission.costsView)
                          ? '${money(divideRounded(r.cost! * r.unit.unit.factor, 10000))} / ${r.unit.kind.nameAr}'
                          : null),
                if (under.length > 3) '+${under.length - 3}',
              ].join(under.length == 1 ? ' — ' : '\n'),
              icon: Icons.warning_amber,
              tone: StatusTone.warning),
        if (under.isNotEmpty && _error != null) const SizedBox(height: Space.s),
        ErrorText(_error),
      ]),
    );
  }

  Widget _foot(Strings s) => Panel(
        padding: const EdgeInsets.all(Space.sm),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ..._terms(s),
            _accounts(s),
          ])),
          const SizedBox(width: Space.m),
          SizedBox(width: 280, child: _sums(s)),
        ]),
      );

  /// Which box it is paid into or out of, how much, and what else is said.
  List<Widget> _terms(Strings s) {
    final methods = {
      'cash': s.methodCash,
      'bank_transfer': s.methodBank,
      'wallet': s.wallet,
      'instapay': s.instapay,
    };
    final paidWord = _returning ? s.refunded : s.paidByCustomer;
    final figures = _figures();
    final note = _locked
        ? ((_shown!.note ?? '').isEmpty ? null : _box(s.note, _shown!.note!))
        : TextField(
            controller: _note,
            onChanged: (_) => _touched = true,
            decoration: InputDecoration(labelText: s.note, isDense: true));
    final money0 = [
      if (_locked && _shown!.paid != 0) ...[
        _box(s.moneyBox, _shown!.bank ? s.methodBank : s.methodCash),
        _box(paidWord, money(_shown!.paid)),
      ] else if (!_locked && _pays) ...[
        Choice<String>(
            label: s.moneyBox, value: _method, options: methods, onChanged: (v) => setState(() => _method = v!)),
        if (_full)
          _box(paidWord, money(figures.net))
        else
          TextField(
              key: const ValueKey('paid'),
              controller: _paid,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => _change(),
              decoration: InputDecoration(labelText: paidWord, isDense: true)),
        if (_method != 'cash' && _paidNow(figures.net) != 0)
          field(_reference, _method == 'wallet' ? s.walletReference : s.bankReference),
      ],
    ];
    final load = !_prepared
        ? null
        : Tooltip(
            message: s.addGoodsToLoadHint,
            child: FilterChip(
                label: Text(s.addGoodsToLoad),
                avatar: _toLoad ? const Icon(Icons.check) : null,
                selected: _toLoad,
                onSelected: (v) => setState(() => _toLoad = v)),
          );
    const down = SizedBox(height: Space.sm), over = SizedBox(width: Space.s);
    if (context.narrow) {
      return [
        for (final w in money0) ...[w, down],
        if (note != null) ...[note, down],
        if (load != null) ...[load, down],
      ];
    }
    return [
      if (money0.isNotEmpty || note != null || load != null)
        Row(children: [
          for (final (i, w) in money0.indexed) ...[SizedBox(width: i == 2 ? 170 : 132, child: w), over],
          if (note != null) Expanded(child: note),
          if (load != null) ...[over, load],
        ]),
      const SizedBox(height: Space.s),
    ];
  }

  /// The party's account with this paper, and what the line under the cursor
  /// went for last time.
  Widget _accounts(Strings s) {
    final figures = _figures(), before = _before();
    final last = _last;
    Widget fact(String label, String value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: context.type.labelSmall),
          Text(value, style: context.type.titleSmall),
        ]);
    return Wrap(spacing: Space.l, runSpacing: Space.xs, children: [
      if (!_prepared) ...[
        fact(s.previousBalance, balanceText(s, before)),
        fact(s.totalDue, balanceText(s, before + _effect(figures.net, _paidNow(figures.net)))),
      ],
      if (!_locked && _current != null && _party != null)
        if (last == null)
          fact(_current!.product.product.nameAr, s.noLastPrice)
        else ...[
          fact('${s.lastPrice} · ${_current!.product.product.nameAr}', '${money(last.price)} / ${last.unit}'),
          fact(
              s.lastDiscount,
              last.discount == 0
                  ? '—'
                  : '${money(last.discount)} (${formatHundredths(divideRounded(last.discount * 10000, max(1, last.price * last.quantity)))}%)'),
        ],
    ]);
  }

  Widget _sums(Strings s) {
    final f = _figures();
    Widget row(String label, Widget value, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Expanded(child: Text(label, style: strong ? context.type.titleMedium : context.type.bodyMedium)),
            value,
          ]),
        );
    Text sum(int value) => Text(money(value), style: context.type.bodyMedium);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      row(s.grossWord, sum(f.gross)),
      row(s.linesDiscount, sum(f.lines)),
      if (!_locked)
        row(
            s.paperDiscount,
            SizedBox(
              width: 104,
              child: TextField(
                key: const ValueKey('paper-discount'),
                controller: _off,
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                onChanged: (_) => _change(),
                decoration: const InputDecoration(
                    isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: Space.s, vertical: 7)),
              ),
            )),
      if (f.tax != 0) row(s.tax, sum(f.tax)),
      const Divider(),
      row(s.netWord, Text(money(f.net), style: context.type.titleLarge), strong: true),
      if (context.narrow && !_prepared) ...[
        const Divider(),
        row(s.previousBalance, Text(balanceText(s, _before()))),
        row(s.totalDue, Text(balanceText(s, _before() + _effect(f.net, _paidNow(f.net))))),
      ],
    ]);
  }

  /// What can be done, in the order of the buttons; [run] is null while it
  /// cannot, [main] is what comes next.
  List<({String label, String keyName, IconData icon, bool main, bool phone, VoidCallback? run})> _actions(Strings s) {
    final p = _shown;
    final open = !_locked, may = _mayEnter && !_busy;
    ({String label, String keyName, IconData icon, bool main, bool phone, VoidCallback? run}) action(
            String label, String keyName, IconData icon, bool can, VoidCallback run,
            {bool main = false, bool phone = true}) =>
        (label: label, keyName: keyName, icon: icon, main: main, phone: phone, run: can ? run : null);
    if (_prepared) return [action(s.save, 'F11', Icons.check, !_busy, _save, main: true)];
    final own = p != null && p.posted && p.office;
    return [
      action(s.refreshPrices, 'F5', Icons.refresh, open && !_busy, _refresh, phone: false),
      action(s.newWord, 'F3', Icons.note_add_outlined, may, _new, main: _locked && may),
      action(s.editPaper, 'F2', Icons.edit_outlined, !open && may && own, _edit),
      action(s.deleteWord, '', Icons.delete_outline, !open && may && p!.posted && (p.office || _kind == PaperKind.sale),
          _delete),
      action(s.parkPaper, 'F7', Icons.pause_circle_outline, may && _mayPark, _park),
      action(s.findWord, 'F9', Icons.search, !_busy, _search),
      action(s.printWord, 'F8', Icons.print_outlined, !open, _print, main: _locked && !may),
      action(s.saveAndPrint, 'F12', Icons.print, open && may, () => _save(print: true), phone: false),
      action(s.savePaper, 'F11', Icons.save_outlined, open && may, _save, main: open),
    ];
  }

  Widget _buttons(Strings s) {
    // In a small window the words alone, so that they stay in one row.
    final small = MediaQuery.sizeOf(context).width < Breakpoints.wide;
    Widget label(IconData icon, String text, [String keyName = '']) => Row(mainAxisSize: MainAxisSize.min, children: [
          if (!small) ...[Icon(icon, size: IconSize.normal), const SizedBox(width: Space.s)],
          Text(text),
          if (keyName.isNotEmpty) ...[
            const SizedBox(width: 6),
            Opacity(opacity: .7, child: Text(code(keyName), style: const TextStyle(fontSize: 11))),
          ],
        ]);
    const size = Size(0, 44);
    final padding = EdgeInsets.symmetric(horizontal: small ? Space.s : Space.sm);
    return Wrap(spacing: Space.s, runSpacing: Space.s, children: [
      for (final a in _actions(s))
        if (a.main)
          FilledButton(
              style: FilledButton.styleFrom(minimumSize: size, padding: padding),
              onPressed: a.run,
              child: label(a.icon, a.label, a.keyName))
        else
          OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: size, padding: padding),
              onPressed: a.run,
              child: label(a.icon, a.label, a.keyName)),
      TextButton(
          style: TextButton.styleFrom(minimumSize: size, padding: padding),
          onPressed: _exit,
          child: label(Icons.logout, s.exitWord)),
    ]);
  }
}
