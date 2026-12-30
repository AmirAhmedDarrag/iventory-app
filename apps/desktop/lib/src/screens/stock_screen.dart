import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'excel_screen.dart';
import 'office_invoice.dart' show openPaper;
import 'manage_dialog.dart';
import 'other_screens.dart' show formatTime;
import 'products_screen.dart' show quantityForm;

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
    final id = await warehouseForm(context, ref, old);
    if (id != null) _warehouse = id;
    _reload();
  }

  Future<void> _removeWarehouse(Warehouse old) async {
    if (await removeItem(context, old.name, () => ref.services.entering.removeWarehouse(ref.actor, old.id))) {
      _warehouse = null;
      _reload();
    }
  }

  Future<void> _manage() async {
    await manageWarehouses(context, ref);
    // The one shown may be gone.
    _warehouse = null;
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

  Future<void> _quantity(StockRow row) async {
    if (await quantityForm(context, ref, id: row.productId, name: row.productName)) _reload();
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
      final id = open?.id ?? await ref.services.entering.openCount(ref.actor, _warehouse!);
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
          actions: [
            const ExcelButton(_excel),
            if (may && warehouses.isNotEmpty) ...[
              addWarehouse,
              if (data.waiting)
                StatusBadge(label: s.countWaiting, tone: StatusTone.warning)
              else
                OutlinedButton.icon(
                    onPressed: () => _count(data.count),
                    icon: const Icon(Icons.fact_check_outlined),
                    label: Text(data.count == null ? s.startCount : s.continueCount)),
            ],
            if (warehouses.isNotEmpty && ref.may(Permission.purchasesView))
              OutlinedButton.icon(
                  onPressed: _receipts,
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: Text(s.supplierReceipts)),
            if (warehouses.isNotEmpty && ref.may(Permission.purchasesManage))
              FilledButton.icon(
                  onPressed: () async {
                    if (await openPaper(context, ref, PaperKind.purchase, warehouseId: _warehouse) && mounted) _reload();
                  },
                  icon: const Icon(Icons.move_to_inbox_outlined),
                  label: Text(s.newPurchase)),
          ],
          toolbar: warehouses.isEmpty
              ? null
              : ToolRow(children: [
                  SizedBox(
                      width: context.narrow ? 150 : 240,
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
                  if (may && _warehouse != null)
                    IconButton(
                        tooltip: s.deleteWarehouse,
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _removeWarehouse(data.warehouses.firstWhere((w) => w.id == _warehouse))),
                  if (may)
                    IconButton(
                        tooltip: s.manageWarehouses, icon: const Icon(Icons.list_alt), onPressed: _manage),
                  const SizedBox(width: Space.sm),
                  Expanded(
                      child: SearchField(
                          label: s.searchShort,
                          clearTooltip: s.clearSearch,
                          onChanged: (v) => setState(() => _search = v))),
                ]),
          child: Padding(
            padding: pagePadding(context),
            child: warehouses.isEmpty
                ? EmptyState(
                    icon: Icons.warehouse_outlined, message: s.noWarehouses, action: !may
                        ? null
                        : Wrap(spacing: Space.s, runSpacing: Space.s, children: [
                            addWarehouse,
                            TextButton(onPressed: _manage, child: Text(s.manageWarehouses)),
                          ]))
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
        onSelected: (action) => action == 'quantity' ? _quantity(row) : _open(
            switch (action) {
              'transfer' => _TransferDialog(row: row, from: _warehouse!, warehouses: warehouses),
              _ => _AdjustDialog(row: row, warehouseId: _warehouse!, writeOff: action == 'writeOff'),
            },
            adjusts: true),
        itemBuilder: (context) => [
          if (row.bucket == Bucket.sellable) PopupMenuItem(value: 'quantity', child: Text(s.correctQuantity)),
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
        await ref.services.entering.transfer(ref.actor,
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
        final entering = ref.services.entering;
        return widget.writeOff
            ? entering.writeOff(ref.actor,
                warehouseId: widget.warehouseId,
                productId: row.productId,
                batchId: row.batchId,
                bucket: row.bucket,
                quantity: quantity,
                reason: _reason.text)
            : entering.reclassify(ref.actor,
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

/// Adds a supplier or changes [old]. Answers the id, or null when given up.
Future<String?> supplierForm(BuildContext context, WidgetRef ref, [Supplier? old, bool customer = false, String? typed]) async {
  final s = Strings.of(context);
  final name = TextEditingController(text: old?.name ?? typed);
  final phone = TextEditingController(text: old?.phone);
  var both = customer;
  String? id;
  await showForm(
      context,
      StatefulBuilder(
        builder: (context, setState) => FormDialog(
          title: old == null ? s.newSupplier : s.editSupplier,
          onSave: () async {
            // Kept, so trying again after a refusal does not add them twice.
            id = await ref.services.entering
                .saveSupplier(ref.actor, name: name.text, phone: phone.text, id: id ?? old?.id);
            if (both && !customer) await ref.services.entering.addSupplierAsCustomer(ref.actor, id!);
          },
          children: [
            field(name, s.name),
            field(phone, s.phone),
            if (ref.may(Permission.customersManage))
              CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.asCustomerQuestion),
                  value: both,
                  // Whoever is both leaves the customers from the customers' own list.
                  onChanged: customer ? null : (v) => setState(() => both = v ?? false)),
          ],
        ),
      ));
  return id;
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
      onSave: () => ref.services.entering.postCount(ref.actor, widget.countId, {
        for (final MapEntry(key: id, value: c) in _fields.entries) if (whole(c) != null) id: whole(c)!,
      }),
      children: [
        for (final l in widget.lines)
          Row(children: [
            Expanded(
                child: Text(l.batchNo == Catalog.defaultBatch
                    ? l.productName
                    : '${l.productName} · \u2066${l.batchNo}\u2069')),
            const SizedBox(width: Space.s),
            Text('${s.expected}: ${l.item.expectedQty}'),
            const SizedBox(width: Space.m),
            SizedBox(width: 120, child: field(_fields[l.item.id]!, s.counted, number: true)),
          ]),
        TextButton(
          onPressed: () async {
            final done = await attempt(
                context, () => ref.services.entering.cancelCount(ref.actor, widget.countId));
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
    return AppDialog(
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
                  trailing: r.cancelled ? Text(s.reversed) : const Icon(Icons.chevron_right),
                  onTap: () async {
                    if (await openPaper(context, ref, PaperKind.purchase, id: r.number) && mounted) {
                      setState(() => _rows = ref.services.inventory.receipts());
                    }
                  },
                ),
            ]);
          },
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close))],
    );
  }
}
