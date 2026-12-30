import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'excel_screen.dart';
import 'lists.dart';
import 'manage_dialog.dart';
import 'pages.dart';
import 'product_pages.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsState();
}

class _ProductsState extends ConsumerState<ProductsScreen> {
  var _search = '';
  var _archived = false;
  var _version = 0;

  void _reload() => setState(() => _version++);

  Future<void> _edit([Product? product]) async {
    if (await productForm(context, ref, product: product, stockChanged: _reload) != null) _reload();
  }

  Future<void> _quantity(Product product) async {
    if (await quantityForm(context, ref, id: product.id, name: product.nameAr)) _reload();
  }

  Future<void> _remove(Product product) async {
    if (await removeItem(
        context, product.nameAr, () => ref.services.entering.removeProduct(ref.actor, product.id))) {
      _reload();
    }
  }

  Future<void> _archive(Product product) async {
    final s = Strings.of(context);
    final archived = product.status == 'archived';
    if (!archived &&
        !await confirm(context,
            title: '${s.archive} · ${product.nameAr}', body: s.archiveConfirm, action: s.archive)) {
      return;
    }
    if (!mounted) return;
    if (await attempt(
        context, () => ref.services.entering.setProductArchived(ref.actor, product.id, archived: !archived))) {
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final may = ref.may(Permission.catalogManage);
    final add = FilledButton.icon(onPressed: _edit, icon: const Icon(Icons.add), label: Text(s.addProduct));
    return DeskPage(
      title: s.navProducts,
      actions: [
        const ExcelButton({ExcelSheet.products}),
        OutlinedButton.icon(
            onPressed: () async {
              // All of them, whatever is searched for.
              final products = await ref.services.catalog.list(includeArchived: _archived);
              if (context.mounted) await printProducts(context, ref, products, title: s.productsList);
            },
            icon: const Icon(Icons.print_outlined),
            label: Text(s.printList)),
        if (may)
          OutlinedButton.icon(
              onPressed: () async {
                await manageCatalog(context, ref);
                _reload();
              },
              icon: const Icon(Icons.category_outlined),
              label: Text(s.manageCatalog)),
        if (may) add,
      ],
      toolbar: ToolRow(children: [
        Expanded(
            child: SearchField(
                label: s.search,
                clearTooltip: s.clearSearch,
                onChanged: (value) => setState(() => _search = value))),
        const SizedBox(width: Space.sm),
        FilterChip(
            label: Text(s.showArchived),
            selected: _archived,
            onSelected: (value) => setState(() => _archived = value)),
      ]),
      child: Padding(
        padding: pagePadding(context),
        child: Loaded<List<ProductSummary>>(
          key: ValueKey((_search, _archived, _version)),
          load: () => ref.services.catalog.list(search: _search, includeArchived: _archived),
          builder: (context, products, _) => LedgerTable<ProductSummary>(
            rows: products,
            onTap: may ? (r) => _edit(r.product) : null,
            empty: _search.isNotEmpty
                ? EmptyState(icon: Icons.search_off, message: s.noMatches, hint: s.noMatchesHint)
                : EmptyState(icon: Icons.inventory_2_outlined, message: s.noProducts, hint: s.noProductsHint),
            columns: [
              Col(s.product,
                  (context, r) => Row(children: [
                        Flexible(
                            child: Text(r.product.nameAr,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w500))),
                        if (r.product.status == 'archived') ...[
                          const SizedBox(width: Space.s),
                          StatusBadge(label: s.archived, tone: StatusTone.neutral),
                        ],
                      ]),
                  width: 180,
                  flex: 3,
                  sortBy: (r) => r.product.nameAr),
              Col.text(s.sku, (r) => code(r.product.sku),
                  width: 110, muted: true, sortBy: (r) => r.product.sku),
              Col.text(s.category, (r) => r.category ?? '', width: 110, muted: true, sortBy: (r) => r.category ?? ''),
              Col.text(s.salePrice, (r) => r.price == null ? '' : money(r.price!),
                  width: 110, numeric: true, sortBy: (r) => r.price ?? -1),
              Col(s.available, (context, r) {
                final text = '${r.available} ${r.unit}';
                return r.product.minStock > r.available
                    ? StatusBadge(label: text, tone: r.available <= 0 ? StatusTone.danger : StatusTone.warning)
                    : Text(text);
              }, width: 130, numeric: true, sortBy: (r) => r.available),
              Col('',
                  (context, r) => Row(mainAxisSize: MainAxisSize.min, children: [
                        if (DeskPlace.movement.openTo(ref.actor))
                          TextButton(
                              onPressed: () => Navigator.push(context,
                                  MaterialPageRoute<void>(builder: (_) => MovementScreen(productId: r.product.id))),
                              child: Text(s.navMovement)),
                        if (may)
                          PopupMenuButton<String>(
                              tooltip: s.more,
                              onSelected: (action) => switch (action) {
                                    'edit' => _edit(r.product),
                                    'delete' => _remove(r.product),
                                    'quantity' => _quantity(r.product),
                                    _ => _archive(r.product),
                                  },
                              itemBuilder: (context) => [
                                    PopupMenuItem(value: 'edit', child: Text(s.editWord)),
                                    if (ref.may(Permission.inventoryManage))
                                      PopupMenuItem(value: 'quantity', child: Text(s.correctQuantity)),
                                    PopupMenuItem(
                                        value: 'archive',
                                        child: Text(r.product.status == 'archived' ? s.restoreItem : s.archive)),
                                    PopupMenuItem(value: 'delete', child: Text(s.deleteWord)),
                                  ]),
                      ]),
                  width: 164,
                  flex: 0,
                  numeric: true),
            ],
          ),
        ),
      ),
    );
  }
}

/// Adds a product or changes [product], or [unitsOnly] of it. [typed] is what was
/// searched for: its code when a number, else its name. Answers the id, or null
/// when given up.
Future<String?> productForm(BuildContext context, WidgetRef ref,
    {Product? product, String? typed, bool unitsOnly = false, VoidCallback? stockChanged}) async {
  final catalog = ref.services.catalog;
  final units = product == null ? const <ProductUnitDetail>[] : await catalog.unitsOf(product.id);
  final next = product == null ? await catalog.nextSku(series: ref.services.link?.series) : null;
  if (!context.mounted) return null;
  String? id;
  await showForm(
      context,
      _ProductDialog(
          product: product,
          units: units,
          typed: typed,
          next: next,
          unitsOnly: unitsOnly,
          stockChanged: stockChanged,
          saved: (v) => id = v));
  return id;
}

/// Puts right how much of a product each warehouse holds.
Future<bool> quantityForm(BuildContext context, WidgetRef ref, {required String id, required String name}) async {
  final s = Strings.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final held = await ref.services.inventory.quantitiesOf(id);
  if (!context.mounted) return false;
  final done = await showForm(context, _QuantityDialog(id: id, name: name, held: held));
  if (done && !ref.may(Permission.approvalsDecide)) {
    messenger.showSnackBar(SnackBar(content: Text(s.sentForApproval)));
  }
  return done;
}

class _QuantityDialog extends ConsumerStatefulWidget {
  const _QuantityDialog({required this.id, required this.name, required this.held});
  final String id, name;
  final List<HeldQuantity> held;

  @override
  ConsumerState<_QuantityDialog> createState() => _QuantityState();
}

class _QuantityState extends ConsumerState<_QuantityDialog> {
  late final _fields = [for (final h in widget.held) TextEditingController(text: '${h.quantity}')];

  /// Kept up to date, so trying again after a refusal does not repeat what went in.
  late final _seen = [for (final h in widget.held) h.quantity];

  @override
  void dispose() {
    for (final c in _fields) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final typed = [
      for (final c in _fields) whole(c) ?? (throw const RecordException(RecordError.required, 'counted'))
    ];
    for (final (i, h) in widget.held.indexed) {
      if (typed[i] == _seen[i]) continue;
      await ref.services.entering.correctQuantity(ref.actor,
          warehouseId: h.warehouseId,
          productId: widget.id,
          batchId: h.batchId,
          quantity: typed[i],
          seen: _seen[i]);
      _seen[i] = typed[i];
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: '${s.correctQuantity} · ${widget.name}',
      onSave: _save,
      children: [
        Text(s.correctQuantityHint, style: TextStyle(color: context.k.muted)),
        if (widget.held.isEmpty) Text(s.noStock),
        for (final (i, h) in widget.held.indexed)
          field(
              _fields[i],
              [
                h.warehouse,
                if (h.batchNo != null && h.batchNo != Catalog.defaultBatch) code(h.batchNo!),
                if (h.expiryDate != null) code(h.expiryDate!),
              ].join(' · '),
              number: true,
              autofocus: i == 0,
              helper: h.reserved == 0 ? null : '${s.reserved}: ${h.reserved}'),
      ],
    );
  }
}

class _UnitRow {
  _UnitRow({this.unitId, int factor = 1, String? barcode, int? sale, int? minimum})
      : factor = TextEditingController(text: '$factor'),
        barcode = TextEditingController(text: barcode ?? ''),
        sale = TextEditingController(text: sale == null ? '' : formatHundredths(sale)),
        minimum = TextEditingController(text: minimum == null ? '' : formatHundredths(minimum));
  String? unitId;
  final TextEditingController factor, barcode, sale, minimum;

  void dispose() {
    for (final c in [factor, barcode, sale, minimum]) {
      c.dispose();
    }
  }
}

class _ProductDialog extends ConsumerStatefulWidget {
  const _ProductDialog(
      {this.product,
      required this.units,
      this.typed,
      this.next,
      this.unitsOnly = false,
      required this.saved,
      this.stockChanged});

  /// The quantity is put right on its own, whether the rest is saved or not.
  final VoidCallback? stockChanged;
  final String? typed, next;
  final bool unitsOnly;
  final ValueChanged<String> saved;
  final Product? product;
  final List<ProductUnitDetail> units;

  @override
  ConsumerState<_ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends ConsumerState<_ProductDialog> {
  late final _isCode = RegExp(r'^[0-9]+$').hasMatch(widget.typed ?? '');
  late final _sku =
      TextEditingController(text: widget.product?.sku ?? (_isCode ? widget.typed : widget.next));
  late final _nameAr = TextEditingController(text: widget.product?.nameAr ?? (_isCode ? null : widget.typed));
  late final _nameEn = TextEditingController(text: widget.product?.nameEn);
  late final _tax = TextEditingController(
      text: widget.product == null ? '0' : formatHundredths(widget.product!.taxRateBp));
  late final _minStock = TextEditingController(text: '${widget.product?.minStock ?? 0}');
  late var _expiry = widget.product?.tracksExpiry == 1;
  late var _category = widget.product?.categoryId;
  late var _brand = widget.product?.brandId;
  late final List<_UnitRow> _rows = [
    for (final u in widget.units)
      _UnitRow(
          unitId: u.unit.unitId,
          factor: u.unit.factor,
          barcode: u.unit.barcode,
          sale: u.salePrice,
          minimum: u.minSalePrice),
    if (widget.units.isEmpty) _UnitRow(),
  ];

  Map<String, String> _units = {};
  Map<String, Unit> _unitRows = {};
  Map<String, String> _categories = {};
  Map<String, String> _brands = {};

  /// What all warehouses hold of it.
  int? _held;

  @override
  void initState() {
    super.initState();
    _loadChoices();
    if (widget.product != null && ref.may(Permission.inventoryManage)) _loadHeld();
  }

  Future<void> _loadHeld() async {
    final rows = await ref.services.inventory.quantitiesOf(widget.product!.id);
    if (mounted) setState(() => _held = rows.fold<int>(0, (sum, h) => sum + h.quantity));
  }

  @override
  void dispose() {
    for (final c in [_sku, _nameAr, _nameEn, _tax, _minStock]) {
      c.dispose();
    }
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _loadChoices() async {
    final catalog = ref.services.catalog;
    final units = await catalog.units();
    final categories = await catalog.categories();
    final brands = await catalog.brands();
    if (!mounted) return;
    setState(() {
      _units = {for (final u in units) u.id: u.nameAr};
      _unitRows = {for (final u in units) u.id: u};
      _categories = {for (final c in categories) c.id: c.nameAr};
      _brands = {for (final b in brands) b.id: b.nameAr};
    });
  }

  Future<void> _newName(String title, Future<String> Function(String) create, ValueChanged<String> select,
      [String? old]) async {
    final id = await nameForm(context, title, create, old);
    if (id == null) return;
    await _loadChoices();
    if (mounted) setState(() => select(id));
  }

  Future<void> _newUnit(_UnitRow row, [Unit? old]) async {
    final id = await unitForm(context, ref, old);
    if (id == null) return;
    await _loadChoices();
    if (mounted) setState(() => row.unitId = id);
  }

  Future<void> _save() async {
    final units = <UnitInput>[];
    for (final row in _rows) {
      final unitId = row.unitId;
      if (unitId == null) throw const RecordException(RecordError.required, 'unit');
      units.add(UnitInput(
          unitId: unitId,
          factor: units.isEmpty ? 1 : whole(row.factor) ?? 0,
          barcode: row.barcode.text,
          salePrice: amount(row.sale),
          minSalePrice: amount(row.minimum)));
    }
    final id = await ref.services.entering.saveProduct(
        ref.actor,
        ProductInput(
            sku: _sku.text,
            nameAr: _nameAr.text,
            nameEn: _nameEn.text,
            categoryId: _category,
            brandId: _brand,
            taxRateBp: amount(_tax) ?? 0,
            minStock: whole(_minStock) ?? 0,
            tracksExpiry: _expiry,
            units: units),
        id: widget.product?.id,
        changeUnits: true);
    widget.saved(id);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final entering = ref.services.entering;
    return FormDialog(
      title: widget.unitsOnly
          ? '${s.changeUnits} · ${widget.product!.nameAr}'
          : widget.product == null
              ? s.addProduct
              : s.editProduct,
      width: 640,
      onSave: _save,
      children: [
        if (!widget.unitsOnly) ...[
        Row(children: [
          Expanded(child: field(_sku, s.sku)),
          const SizedBox(width: Space.s),
          Expanded(flex: 2, child: field(_nameAr, s.nameArabic)),
        ]),
        field(_nameEn, s.nameEnglish),
        Row(children: [
          Expanded(
              child: Choice<String>(
                  label: s.category,
                  value: _categories.containsKey(_category) ? _category : null,
                  options: _categories,
                  noneLabel: s.none,
                  addTooltip: s.newCategory,
                  onAdd: () =>
                      _newName(s.newCategory, (n) => entering.saveCategory(ref.actor, n), (id) => _category = id),
                  onChanged: (v) => setState(() => _category = v))),
          if (_categories.containsKey(_category))
            IconButton(
                tooltip: s.editCategory,
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _newName(s.editCategory, (n) => entering.saveCategory(ref.actor, n, id: _category),
                    (id) => _category = id, _categories[_category])),
          const SizedBox(width: Space.s),
          Expanded(
              child: Choice<String>(
                  label: s.brand,
                  value: _brands.containsKey(_brand) ? _brand : null,
                  options: _brands,
                  noneLabel: s.none,
                  addTooltip: s.newBrand,
                  onAdd: () => _newName(s.newBrand, (n) => entering.saveBrand(ref.actor, n), (id) => _brand = id),
                  onChanged: (v) => setState(() => _brand = v))),
          if (_brands.containsKey(_brand))
            IconButton(
                tooltip: s.editBrand,
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _newName(s.editBrand, (n) => entering.saveBrand(ref.actor, n, id: _brand),
                    (id) => _brand = id, _brands[_brand])),
        ]),
        Row(children: [
          Expanded(child: field(_tax, s.taxPercent, number: true)),
          const SizedBox(width: Space.s),
          Expanded(flex: 2, child: field(_minStock, s.minStock, number: true)),
        ]),
        if (widget.product case final old? when ref.may(Permission.inventoryManage))
          Row(children: [
            Expanded(child: Text(_held == null ? s.quantity : '${s.quantity}: $_held')),
            OutlinedButton.icon(
                onPressed: () async {
                  if (await quantityForm(context, ref, id: old.id, name: old.nameAr) && mounted) {
                    widget.stockChanged?.call();
                    await _loadHeld();
                  }
                },
                icon: const Icon(Icons.edit_outlined),
                label: Text(s.correctQuantity)),
          ]),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.tracksExpiry),
            value: _expiry,
            onChanged: (v) => setState(() => _expiry = v)),
        Text(s.units, style: context.type.titleMedium),
        ],
        if (widget.product case final old?)
          _rows.first.unitId == old.baseUnitId
              ? Text(s.unitsNewOnly, style: TextStyle(color: context.k.muted))
              : NoticeBar(s.baseUnitChanges, tone: StatusTone.warning),
        for (final (i, row) in _rows.indexed)
          Panel(
              child: Column(children: [
                Row(children: [
                  Expanded(
                      child: Choice<String>(
                          label: i == 0 ? s.baseUnit : s.unit,
                          value: _units.containsKey(row.unitId) ? row.unitId : null,
                          options: _units,
                          addTooltip: s.newUnit,
                          onAdd: () => _newUnit(row),
                          onChanged: (v) => setState(() => row.unitId = v))),
                  if (_unitRows.containsKey(row.unitId))
                    IconButton(
                        tooltip: s.editUnit,
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _newUnit(row, _unitRows[row.unitId])),
                  if (i > 0) ...[
                    const SizedBox(width: Space.s),
                    Expanded(child: field(row.factor, s.factor, number: true)),
                    IconButton(
                        tooltip: s.remove,
                        onPressed: () => setState(() => _rows.removeAt(i).dispose()),
                        icon: const Icon(Icons.close)),
                  ],
                ]),
                const SizedBox(height: Space.s),
                Row(children: [
                  Expanded(child: field(row.barcode, s.barcode)),
                  const SizedBox(width: Space.s),
                  Expanded(child: field(row.sale, s.salePrice, number: true)),
                  const SizedBox(width: Space.s),
                  Expanded(child: field(row.minimum, s.minSalePrice, number: true)),
                ]),
              ])),
        TextButton.icon(
            onPressed: () => setState(() => _rows.add(_UnitRow(factor: 12))),
            icon: const Icon(Icons.add),
            label: Text(s.addUnit)),
      ],
    );
  }
}
