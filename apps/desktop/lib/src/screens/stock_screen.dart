import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'approvals_screen.dart' show askReason;
import 'common.dart';
import 'excel_screen.dart';
import 'other_screens.dart' show formatTime;

String bucketText(Strings s, Bucket bucket) => switch (bucket) {
      Bucket.sellable => s.bucketSellable,
      Bucket.damaged => s.bucketDamaged,
      Bucket.expired => s.bucketExpired,
      Bucket.quarantine => s.bucketQuarantine,
    };

typedef _Data = ({List<Warehouse> warehouses, List<StockRow> stock, StockCount? count, bool waiting});

const _excel = {
  ExcelSheet.warehouses,
  ExcelSheet.suppliers,
  ExcelSheet.stock,
  ExcelSheet.adjustments,
  ExcelSheet.count
};

class StockScreen extends ConsumerStatefulWidget {
  const StockScreen({super.key});

  @override
  ConsumerState<StockScreen> createState() => _StockState();
}

class _StockState extends ConsumerState<StockScreen> {
  String? _warehouse;
  var _version = 0;
  var _search = '';

  void _reload() => setState(() => _version++);

  Future<_Data> _load() async {
    final inventory = ref.services.inventory;
    final warehouses = await inventory.warehouses();
    final selected = _warehouse ??= warehouses.firstOrNull?.id;
    final counts = await inventory.counts();
    return (
      warehouses: warehouses,
      stock: selected == null ? <StockRow>[] : await inventory.stock(selected),
      count: counts.where((c) => c.warehouseId == selected && c.status == 'open').firstOrNull,
      waiting: counts.any((c) => c.warehouseId == selected && c.status == 'counted'),
    );
  }

  Future<void> _addWarehouse([Warehouse? old]) async {
    final s = Strings.of(context);
    final code = TextEditingController(text: old?.code);
    final name = TextEditingController(text: old?.name);
    final address = TextEditingController(text: old?.address);
    String? id;
    await showForm(
        context,
        FormDialog(
          title: old == null ? s.addWarehouse : s.editWarehouse,
          onSave: () async => id = await ref.services.inventory
              .saveWarehouse(ref.actor, code: code.text, name: name.text, address: address.text, id: old?.id),
          children: [field(code, s.warehouseCode), field(name, s.name), field(address, s.address)],
        ));
    if (id != null) _warehouse = id;
    _reload();
  }

  /// [adjusts]: the form changes stock in a way that may need approval.
  Future<void> _open(Widget dialog, {bool adjusts = false}) async {
    final s = Strings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (!await showForm(context, dialog)) return;
    if (adjusts && !ref.may(Permission.approvalsDecide)) {
      messenger.showSnackBar(SnackBar(content: Text(s.sentForApproval)));
    }
    _reload();
  }

  /// Receipts from suppliers, each with a button that takes it back.
  Future<void> _receipts() async {
    await showDialog<void>(context: context, builder: (_) => const _ReceiptsDialog());
    _reload();
  }

  Future<void> _count(StockCount? open) async {
    final s = Strings.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final id = open?.id ?? await ref.services.inventory.openCount(ref.actor, _warehouse!);
      final lines = await ref.services.inventory.countLines(id);
      if (mounted) await showForm(context, _CountDialog(countId: id, lines: lines));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(recordErrorText(s, e))));
    }
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final may = ref.may(Permission.inventoryManage);
    return Loaded<_Data>(
      key: ValueKey((_warehouse, _version)),
      load: _load,
      builder: (context, data, _) {
        final warehouses = {for (final w in data.warehouses) w.id: w.name};
        final words = _search.toLowerCase().split(' ').where((w) => w.isNotEmpty);
        final stock = [
          for (final r in data.stock)
            if (words.every('${r.productName} ${r.sku} ${r.batchNo}'.toLowerCase().contains)) r
        ];
        // Leave out the batch columns when nothing here has them, so quantities fit.
        final batches = data.stock.any((r) => r.batchNo != Catalog.defaultBatch);
        final addWarehouse = OutlinedButton.icon(
            onPressed: _addWarehouse, icon: const Icon(Icons.add_business_outlined), label: Text(s.addWarehouse));
        return DeskPage(
          title: s.navStock,
          actions: !may || warehouses.isEmpty
              ? [if (may) const ExcelButton(_excel)]
              : [
                  const ExcelButton(_excel),
                  addWarehouse,
                  if (data.waiting)
                    StatusBadge(label: s.countWaiting, tone: StatusTone.warning)
                  else
                    OutlinedButton.icon(
                        onPressed: () => _count(data.count),
                        icon: const Icon(Icons.fact_check_outlined),
                        label: Text(data.count == null ? s.startCount : s.continueCount)),
                  OutlinedButton.icon(
                      onPressed: _receipts,
                      icon: const Icon(Icons.receipt_long_outlined),
                      label: Text(s.supplierReceipts)),
                  FilledButton.icon(
                      onPressed: () => _open(_ReceiveDialog(warehouseId: _warehouse!)),
                      icon: const Icon(Icons.move_to_inbox_outlined),
                      label: Text(s.receive)),
                ],
          toolbar: warehouses.isEmpty
              ? null
              : Row(children: [
                  SizedBox(
                      width: 240,
                      child: Choice<String>(
                          label: s.warehouse,
                          value: _warehouse,
                          options: warehouses,
                          onChanged: (v) => setState(() => _warehouse = v))),
                  if (may && _warehouse != null)
                    IconButton(
                        tooltip: s.editWarehouse,
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _addWarehouse(data.warehouses.firstWhere((w) => w.id == _warehouse))),
                  const SizedBox(width: Space.sm),
                  Expanded(
                      child: SearchField(
                          label: s.searchShort,
                          clearTooltip: s.clearSearch,
                          onChanged: (v) => setState(() => _search = v))),
                ]),
          child: Padding(
            padding: pagePadding,
            child: warehouses.isEmpty
                ? EmptyState(
                    icon: Icons.warehouse_outlined, message: s.noWarehouses, action: may ? addWarehouse : null)
                : LedgerTable<StockRow>(
                    rows: stock,
                    empty: data.stock.isEmpty
                        ? EmptyState(icon: Icons.inventory_2_outlined, message: s.noStock)
                        : EmptyState(icon: Icons.search_off, message: s.noMatches, hint: s.noMatchesHint),
                    columns: [
                      Col(
                          s.product,
                          (context, r) => Text(r.productName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w500)),
                          width: 220,
                          flex: 3,
                          sortBy: (r) => r.productName),
                      Col.text(s.sku, (r) => code(r.sku), width: 110, muted: true, sortBy: (r) => r.sku),
                      if (batches) ...[
                        Col.text(s.batchNumber, (r) => r.batchNo == Catalog.defaultBatch ? '' : code(r.batchNo),
                            width: 110),
                        Col.text(s.expiryDate, (r) => code(r.expiryDate ?? ''),
                            width: 120, sortBy: (r) => r.expiryDate ?? '9999'),
                      ],
                      Col(
                          s.condition,
                          (context, r) => r.bucket == Bucket.sellable
                              ? Text(bucketText(s, r.bucket), style: TextStyle(color: context.k.muted))
                              : StatusBadge(
                                  label: bucketText(s, r.bucket),
                                  tone: r.bucket == Bucket.quarantine ? StatusTone.warning : StatusTone.danger),
                          width: 140),
                      Col.text(s.quantity, (r) => '${r.quantity}',
                          width: 90, numeric: true, sortBy: (r) => r.quantity),
                      Col.text(s.reserved, (r) => r.reserved == 0 ? '—' : '${r.reserved}', width: 90, numeric: true),
                      if (may)
                        Col('', (context, r) => _actions(s, r, warehouses), width: 64, flex: 0, numeric: true),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _actions(Strings s, StockRow row, Map<String, String> warehouses) => PopupMenuButton<String>(
        tooltip: s.more,
        onSelected: (action) => _open(
            switch (action) {
              'transfer' => _TransferDialog(row: row, from: _warehouse!, warehouses: warehouses),
              _ => _AdjustDialog(row: row, warehouseId: _warehouse!, writeOff: action == 'writeOff'),
            },
            adjusts: true),
        itemBuilder: (context) => [
          if (row.bucket == Bucket.sellable && warehouses.length > 1)
            PopupMenuItem(value: 'transfer', child: Text(s.transfer)),
          if (row.bucket == Bucket.sellable) PopupMenuItem(value: 'setAside', child: Text(s.setAside)),
          PopupMenuItem(value: 'writeOff', child: Text(s.writeOff)),
        ],
      );
}

class _TransferDialog extends ConsumerStatefulWidget {
  const _TransferDialog({required this.row, required this.from, required this.warehouses});
  final StockRow row;
  final String from;
  final Map<String, String> warehouses;

  @override
  ConsumerState<_TransferDialog> createState() => _TransferState();
}

class _TransferState extends ConsumerState<_TransferDialog> {
  final _quantity = TextEditingController();
  String? _to;

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: '${s.transfer} · ${widget.row.productName}',
      onSave: () async {
        if (_to == null) throw const RecordException(RecordError.required, 'warehouse');
        await ref.services.inventory.transfer(ref.actor,
            fromWarehouseId: widget.from,
            toWarehouseId: _to!,
            productId: widget.row.productId,
            quantity: whole(_quantity) ?? 0);
      },
      children: [
        Choice<String>(
            label: s.toWarehouse,
            value: _to,
            options: {...widget.warehouses}..remove(widget.from),
            onChanged: (v) => _to = v),
        field(_quantity, s.quantityBase,
            number: true, helper: '${s.available}: ${widget.row.quantity - widget.row.reserved}'),
      ],
    );
  }
}

class _AdjustDialog extends ConsumerStatefulWidget {
  const _AdjustDialog({required this.row, required this.warehouseId, required this.writeOff});
  final StockRow row;
  final String warehouseId;
  final bool writeOff;

  @override
  ConsumerState<_AdjustDialog> createState() => _AdjustState();
}

class _AdjustState extends ConsumerState<_AdjustDialog> {
  final _quantity = TextEditingController();
  final _reason = TextEditingController();
  var _to = Bucket.damaged;

  @override
  void dispose() {
    _quantity.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final row = widget.row;
    return FormDialog(
      title: '${widget.writeOff ? s.writeOff : s.setAside} · ${row.productName}',
      onSave: () {
        final quantity = whole(_quantity) ?? 0;
        final inventory = ref.services.inventory;
        return widget.writeOff
            ? inventory.writeOff(ref.actor,
                warehouseId: widget.warehouseId,
                productId: row.productId,
                batchId: row.batchId,
                bucket: row.bucket,
                quantity: quantity,
                reason: _reason.text)
            : inventory.reclassify(ref.actor,
                warehouseId: widget.warehouseId,
                productId: row.productId,
                batchId: row.batchId,
                from: row.bucket,
                to: _to,
                quantity: quantity,
                reason: _reason.text);
      },
      children: [
        if (!widget.writeOff)
          Choice<Bucket>(
              label: s.condition,
              value: _to,
              options: {
                for (final b in [Bucket.damaged, Bucket.expired, Bucket.quarantine]) b: bucketText(s, b)
              },
              onChanged: (v) => _to = v ?? _to),
        field(_quantity, s.quantityBase, number: true, helper: '${s.available}: ${row.quantity - row.reserved}'),
        field(_reason, s.reason),
      ],
    );
  }
}

typedef _Line = ({ReceiptLine line, String label});

class _ReceiveDialog extends ConsumerStatefulWidget {
  const _ReceiveDialog({required this.warehouseId});
  final String warehouseId;

  @override
  ConsumerState<_ReceiveDialog> createState() => _ReceiveState();
}

class _ReceiveState extends ConsumerState<_ReceiveDialog> {
  final _quantity = TextEditingController();
  final _cost = TextEditingController();
  final _batch = TextEditingController();
  Map<String, String> _suppliers = {};
  Map<String, Supplier> _supplierRows = {};
  Map<String, Product> _products = {};
  List<ProductUnitDetail> _units = [];
  String? _supplier, _product, _unit, _expiry, _lineError;
  final List<_Line> _lines = [];

  @override
  void initState() {
    super.initState();
    _loadChoices();
  }

  @override
  void dispose() {
    for (final c in [_quantity, _cost, _batch]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadChoices() async {
    final suppliers = await ref.services.inventory.suppliers();
    final products = await ref.services.catalog.products();
    if (!mounted) return;
    setState(() {
      _suppliers = {for (final x in suppliers) x.id: x.name};
      _supplierRows = {for (final x in suppliers) x.id: x};
      _products = {for (final p in products) if (p.status == 'active') p.id: p};
    });
  }

  Future<void> _selectProduct(String? id) async {
    final units = id == null ? <ProductUnitDetail>[] : await ref.services.catalog.unitsOf(id);
    if (!mounted) return;
    setState(() {
      _product = id;
      _units = units;
      _unit = units.firstOrNull?.unit.id;
    });
  }

  Future<void> _newSupplier([Supplier? old]) async {
    final s = Strings.of(context);
    final name = TextEditingController(text: old?.name);
    final phone = TextEditingController(text: old?.phone);
    String? id;
    await showForm(
        context,
        FormDialog(
          title: old == null ? s.newSupplier : s.editSupplier,
          onSave: () async => id =
              await ref.services.inventory.saveSupplier(ref.actor, name: name.text, phone: phone.text, id: old?.id),
          children: [field(name, s.name), field(phone, s.phone)],
        ));
    if (id == null) return;
    await _loadChoices();
    if (mounted) setState(() => _supplier = id);
  }

  /// The typed line, or null when nothing has been typed.
  _Line? _typed() {
    if (_product == null && _quantity.text.isEmpty) return null;
    final product = _products[_product];
    final unit = _units.where((u) => u.unit.id == _unit).firstOrNull;
    final quantity = whole(_quantity);
    final cost = amount(_cost);
    if (product == null || unit == null || quantity == null || cost == null) {
      throw const RecordException(RecordError.required);
    }
    if (quantity < 1) throw const RecordException(RecordError.invalid, 'quantity');
    if (product.tracksExpiry == 1 && (_batch.text.trim().isEmpty || _expiry == null)) {
      throw const RecordException(RecordError.required, 'expiry');
    }
    return (
      line: ReceiptLine(
          productId: product.id,
          quantity: toBaseQuantity(quantity, unit.unit.factor),
          unitCost: divideRounded(cost * 10000, unit.unit.factor),
          batchNo: product.tracksExpiry == 1 ? _batch.text : null,
          expiryDate: product.tracksExpiry == 1 ? _expiry : null),
      label: '${product.nameAr} · $quantity ${unit.kind.nameAr} · ${money(cost)}',
    );
  }

  void _addLine() {
    final s = Strings.of(context);
    try {
      final line = _typed();
      if (line == null) return;
      setState(() {
        _lines.add(line);
        _lineError = null;
        _product = _unit = _expiry = null;
        _units = [];
        _quantity.clear();
        _cost.clear();
        _batch.clear();
      });
    } catch (e) {
      setState(() => _lineError = recordErrorText(s, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final expiry = _products[_product]?.tracksExpiry == 1;
    return FormDialog(
      title: s.receive,
      width: 640,
      onSave: () async {
        if (_supplier == null) throw const RecordException(RecordError.required, 'supplier');
        // A line still in the fields counts without pressing "add line".
        final pending = _typed();
        await ref.services.inventory.receive(ref.actor,
            warehouseId: widget.warehouseId,
            supplierId: _supplier!,
            lines: [for (final l in _lines) l.line, if (pending != null) pending.line]);
      },
      children: [
        Choice<String>(
            label: s.supplier,
            value: _supplier,
            options: _suppliers,
            addTooltip: s.newSupplier,
            onAdd: _newSupplier,
            onChanged: (v) => setState(() => _supplier = v)),
        if (_supplier != null)
          Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                  onPressed: () => _newSupplier(_supplierRows[_supplier]),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(s.editSupplier))),
        for (final (i, l) in _lines.indexed)
          ListTile(
              dense: true,
              title: Text(l.label),
              trailing: IconButton(
                  tooltip: s.remove,
                  onPressed: () => setState(() => _lines.removeAt(i)),
                  icon: const Icon(Icons.close))),
        Choice<String>(
            label: s.product,
            value: _product,
            options: {for (final p in _products.values) p.id: '${p.nameAr} (${p.sku})'},
            onChanged: _selectProduct),
        Row(children: [
          Expanded(
              child: Choice<String>(
                  label: s.unit,
                  value: _unit,
                  options: {for (final u in _units) u.unit.id: u.kind.nameAr},
                  onChanged: (v) => _unit = v)),
          const SizedBox(width: Space.s),
          Expanded(child: field(_quantity, s.quantity, number: true)),
          const SizedBox(width: Space.s),
          Expanded(child: field(_cost, s.unitCost, number: true)),
        ]),
        if (expiry)
          Row(children: [
            Expanded(child: field(_batch, s.batchNumber)),
            const SizedBox(width: Space.s),
            OutlinedButton.icon(
              icon: const Icon(Icons.event),
              label: Text(_expiry == null ? s.expiryDate : '\u2066$_expiry\u2069'),
              onPressed: () async {
                final today = DateTime.now();
                final date = await showDatePicker(
                    context: context,
                    firstDate: DateTime(today.year - 1),
                    lastDate: DateTime(today.year + 20),
                    initialDate: today);
                if (date != null && mounted) {
                  setState(() => _expiry = date.toIso8601String().substring(0, 10));
                }
              },
            ),
          ]),
        ErrorText(_lineError),
        TextButton.icon(onPressed: _addLine, icon: const Icon(Icons.add), label: Text(s.addLine)),
      ],
    );
  }
}

class _CountDialog extends ConsumerStatefulWidget {
  const _CountDialog({required this.countId, required this.lines});
  final String countId;
  final List<CountLine> lines;

  @override
  ConsumerState<_CountDialog> createState() => _CountState();
}

class _CountState extends ConsumerState<_CountDialog> {
  late final _fields = {for (final l in widget.lines) l.item.id: TextEditingController()};

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: '${s.stockCount} · ${s.inBaseUnits}',
      width: 520,
      saveLabel: s.postCount,
      onSave: () => ref.services.inventory.postCount(ref.actor, widget.countId, {
        for (final MapEntry(key: id, value: c) in _fields.entries) if (whole(c) != null) id: whole(c)!,
      }),
      children: [
        for (final l in widget.lines)
          Row(children: [
            Expanded(
                child: Text(l.batchNo == Catalog.defaultBatch
                    ? l.productName
                    : '${l.productName} · \u2066${l.batchNo}\u2069')),
            Text('${s.expected}: ${l.item.expectedQty}'),
            const SizedBox(width: Space.m),
            SizedBox(width: 120, child: field(_fields[l.item.id]!, s.counted, number: true)),
          ]),
        TextButton(
          onPressed: () async {
            final done = await attempt(
                context, () => ref.services.inventory.cancelCount(ref.actor, widget.countId));
            if (done && context.mounted) Navigator.pop(context, false);
          },
          child: Text(s.cancelCount),
        ),
      ],
    );
  }
}

class _ReceiptsDialog extends ConsumerStatefulWidget {
  const _ReceiptsDialog();

  @override
  ConsumerState<_ReceiptsDialog> createState() => _ReceiptsState();
}

class _ReceiptsState extends ConsumerState<_ReceiptsDialog> {
  late Future<List<SupplierReceipt>> _rows = ref.services.inventory.receipts();

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return AlertDialog(
      title: Text(s.supplierReceipts),
      content: SizedBox(
        width: 640,
        height: 420,
        child: FutureBuilder<List<SupplierReceipt>>(
          future: _rows,
          builder: (context, snapshot) {
            final rows = snapshot.data;
            if (rows == null) return const Center(child: CircularProgressIndicator());
            return ListView(children: [
              for (final r in rows)
                ListTile(
                  dense: true,
                  title: Text('${code(r.number)} · ${r.supplier}'),
                  subtitle: Text('${r.warehouse} · ${formatTime(context, r.at)}'),
                  trailing: r.cancelled
                      ? Text(s.reversed)
                      : TextButton(
                          onPressed: () async {
                            if (await askReason(context, s.cancelReceipt,
                                (reason) => ref.services.inventory.cancelReceipt(ref.actor, r.number, reason),
                                hint: s.cancelReceiptHint)) {
                              if (mounted) setState(() => _rows = ref.services.inventory.receipts());
                            }
                          },
                          child: Text(s.cancelReceipt)),
                ),
            ]);
          },
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close))],
    );
  }
}
