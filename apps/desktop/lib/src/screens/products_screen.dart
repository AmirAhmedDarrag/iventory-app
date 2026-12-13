import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'other_screens.dart';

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
    final units = product == null ? const <ProductUnitDetail>[] : await ref.services.catalog.unitsOf(product.id);
    if (!mounted) return;
    if (await showForm(context, _ProductDialog(product: product, units: units))) _reload();
  }

  Future<void> _movements(Product product) async {
    final s = Strings.of(context);
    final rows = await ref.services.inventory.history(productId: product.id);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${s.movements} · ${product.nameAr}'),
        content: SizedBox(
          width: 420,
          child: rows.isEmpty
              ? Text(s.noMovements)
              : ListView(shrinkWrap: true, children: [
                  for (final m in rows)
                    ListTile(
                      dense: true,
                      title: Text('\u2066${m.sourceId} · ${m.type}\u2069'),
                      subtitle: Text(formatTime(context, m.postedAt)),
                      trailing: Text('${m.qty}'),
                    ),
                ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final may = ref.may(Permission.catalogManage);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Row(children: [
          Expanded(
            child: TextField(
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: s.search),
              onChanged: (value) => setState(() => _search = value),
            ),
          ),
          const SizedBox(width: Space.m),
          FilterChip(
              label: Text(s.showArchived),
              selected: _archived,
              onSelected: (value) => setState(() => _archived = value)),
          const SizedBox(width: Space.m),
          if (may) FilledButton.icon(onPressed: _edit, icon: const Icon(Icons.add), label: Text(s.addProduct)),
        ]),
      ),
      Expanded(
        child: Loaded<List<Product>>(
          key: ValueKey((_search, _archived, _version)),
          load: () => ref.services.catalog.products(search: _search, includeArchived: _archived),
          builder: (context, products, _) => products.isEmpty
              ? EmptyState(icon: Icons.inventory_2_outlined, message: s.noProducts)
              : ListView.builder(
                  itemCount: products.length,
                  itemBuilder: (context, i) {
                    final p = products[i];
                    final archived = p.status == 'archived';
                    return ListTile(
                      title: Text(p.nameAr),
                      subtitle: Text('\u2066${p.sku}\u2069'),
                      onTap: may ? () => _edit(p) : null,
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        IconButton(
                            tooltip: s.movements, onPressed: () => _movements(p), icon: const Icon(Icons.history)),
                        if (may)
                          IconButton(
                            tooltip: archived ? s.restoreItem : s.archive,
                            icon: Icon(archived ? Icons.unarchive_outlined : Icons.archive_outlined),
                            onPressed: () async {
                              await ref.services.catalog.setArchived(ref.actor, p.id, archived: !archived);
                              _reload();
                            },
                          ),
                      ]),
                    );
                  },
                ),
        ),
      ),
    ]);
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
  const _ProductDialog({this.product, required this.units});
  final Product? product;
  final List<ProductUnitDetail> units;

  @override
  ConsumerState<_ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends ConsumerState<_ProductDialog> {
  late final _sku = TextEditingController(text: widget.product?.sku);
  late final _nameAr = TextEditingController(text: widget.product?.nameAr);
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
  Map<String, String> _categories = {};
  Map<String, String> _brands = {};

  @override
  void initState() {
    super.initState();
    _loadChoices();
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
      _categories = {for (final c in categories) c.id: c.nameAr};
      _brands = {for (final b in brands) b.id: b.nameAr};
    });
  }

  Future<void> _newName(String title, Future<String> Function(String) create, ValueChanged<String> select) async {
    final name = TextEditingController();
    String? id;
    await showForm(context,
        FormDialog(title: title, onSave: () async => id = await create(name.text), children: [field(name, title)]));
    if (id == null) return;
    await _loadChoices();
    if (mounted) setState(() => select(id!));
  }

  Future<void> _newUnit(_UnitRow row) async {
    final s = Strings.of(context);
    final ar = TextEditingController();
    final en = TextEditingController();
    final symbol = TextEditingController();
    String? id;
    await showForm(
        context,
        FormDialog(
          title: s.newUnit,
          onSave: () async => id = await ref.services.catalog
              .saveUnit(ref.actor, nameAr: ar.text, nameEn: en.text, symbol: symbol.text),
          children: [field(ar, s.nameArabic), field(en, s.nameEnglish), field(symbol, s.symbol)],
        ));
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
    await ref.services.catalog.saveProduct(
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
        id: widget.product?.id);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final catalog = ref.services.catalog;
    return FormDialog(
      title: widget.product == null ? s.addProduct : s.editProduct,
      width: 640,
      onSave: _save,
      children: [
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
                      _newName(s.newCategory, (n) => catalog.saveCategory(ref.actor, n), (id) => _category = id),
                  onChanged: (v) => _category = v)),
          const SizedBox(width: Space.s),
          Expanded(
              child: Choice<String>(
                  label: s.brand,
                  value: _brands.containsKey(_brand) ? _brand : null,
                  options: _brands,
                  noneLabel: s.none,
                  addTooltip: s.newBrand,
                  onAdd: () => _newName(s.newBrand, (n) => catalog.saveBrand(ref.actor, n), (id) => _brand = id),
                  onChanged: (v) => _brand = v)),
        ]),
        Row(children: [
          Expanded(child: field(_tax, s.taxPercent, number: true)),
          const SizedBox(width: Space.s),
          Expanded(flex: 2, child: field(_minStock, s.minStock, number: true)),
        ]),
        SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.tracksExpiry),
            value: _expiry,
            onChanged: (v) => setState(() => _expiry = v)),
        Text(s.units, style: Theme.of(context).textTheme.titleMedium),
        for (final (i, row) in _rows.indexed)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Space.m),
              child: Column(children: [
                Row(children: [
                  Expanded(
                      child: Choice<String>(
                          label: i == 0 ? s.baseUnit : s.unit,
                          value: _units.containsKey(row.unitId) ? row.unitId : null,
                          options: _units,
                          addTooltip: s.newUnit,
                          onAdd: () => _newUnit(row),
                          onChanged: (v) => row.unitId = v)),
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
              ]),
            ),
          ),
        TextButton.icon(
            onPressed: () => setState(() => _rows.add(_UnitRow(factor: 12))),
            icon: const Icon(Icons.add),
            label: Text(s.addUnit)),
      ],
    );
  }
}
