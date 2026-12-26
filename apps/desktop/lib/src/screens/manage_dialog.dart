import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';

typedef Managed = ({String id, String name, bool archived});

/// One short list of names that other records choose from.
class ManagedList {
  const ManagedList(
      {required this.title,
      required this.addLabel,
      required this.load,
      required this.edit,
      required this.remove,
      this.restore,
      this.removeBody});
  final String title, addLabel;
  final Future<List<Managed>> Function() load;

  /// Opens the form: of a new one, or of the one with this id.
  final Future<void> Function(BuildContext context, String? id) edit;
  final Future<Removal?> Function(String id) remove;

  /// Null where nothing is ever archived.
  final Future<void> Function(String id)? restore;
  final String? removeBody;
}

/// Adds to, corrects and removes from [lists].
class ManageDialog extends StatefulWidget {
  const ManageDialog(this.lists, {super.key});
  final List<ManagedList> lists;

  @override
  State<ManageDialog> createState() => _ManageState();
}

class _ManageState extends State<ManageDialog> {
  var _open = 0, _round = 0;

  Future<void> _do(Future<void> Function() action) async {
    await action();
    if (mounted) setState(() => _round++);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final list = widget.lists[_open];
    return AppDialog(
      title: widget.lists.length == 1
          ? Text(list.title)
          : Segments<int>(
              value: _open,
              options: {for (final (i, l) in widget.lists.indexed) i: l.title},
              onChanged: (i) => setState(() => _open = i)),
      content: SizedBox(
        width: 460,
        height: 380,
        child: Loaded<List<Managed>>(
          key: ValueKey((_open, _round)),
          load: list.load,
          builder: (context, items, _) => items.isEmpty
              ? EmptyState(icon: Icons.list_alt, message: s.nothingYet)
              : ListView(children: [
                  for (final x in items)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(x.name),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (x.archived) ...[
                          StatusBadge(label: s.archived, tone: StatusTone.neutral),
                          TextButton(
                              onPressed: () => _do(() => attempt(context, () => list.restore!(x.id))),
                              child: Text(s.restoreItem)),
                        ] else ...[
                          IconButton(
                              tooltip: s.editWord,
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _do(() => list.edit(context, x.id))),
                          IconButton(
                              tooltip: s.deleteWord,
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _do(
                                  () => removeItem(context, x.name, () => list.remove(x.id), body: list.removeBody))),
                        ],
                      ]),
                    ),
                ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close)),
        FilledButton.icon(
            onPressed: () => _do(() => list.edit(context, null)),
            icon: const Icon(Icons.add),
            label: Text(list.addLabel)),
      ],
    );
  }
}

/// Asks for a name. Answers what [save] did, or null when given up.
Future<String?> nameForm(BuildContext context, String title, Future<String> Function(String) save,
    [String? old]) async {
  final name = TextEditingController(text: old);
  String? id;
  await showForm(
      context,
      FormDialog(
          title: title,
          onSave: () async => id = await save(name.text),
          children: [field(name, title, autofocus: true)]));
  return id;
}

Future<String?> unitForm(BuildContext context, WidgetRef ref, [Unit? old]) async {
  final s = Strings.of(context);
  final ar = TextEditingController(text: old?.nameAr);
  final en = TextEditingController(text: old?.nameEn);
  final symbol = TextEditingController(text: old?.symbol);
  String? id;
  await showForm(
      context,
      FormDialog(
        title: old == null ? s.newUnit : s.editUnit,
        onSave: () async => id = await ref.services.entering
            .saveUnit(ref.actor, nameAr: ar.text, nameEn: en.text, symbol: symbol.text, id: old?.id),
        children: [field(ar, s.nameArabic), field(en, s.nameEnglish), field(symbol, s.symbol)],
      ));
  return id;
}

Future<String?> warehouseForm(BuildContext context, WidgetRef ref, [Warehouse? old]) async {
  final s = Strings.of(context);
  final code = TextEditingController(text: old?.code);
  final name = TextEditingController(text: old?.name);
  final address = TextEditingController(text: old?.address);
  String? id;
  await showForm(
      context,
      FormDialog(
        title: old == null ? s.addWarehouse : s.editWarehouse,
        onSave: () async => id = await ref.services.entering
            .saveWarehouse(ref.actor, code: code.text, name: name.text, address: address.text, id: old?.id),
        children: [field(code, s.warehouseCode), field(name, s.name), field(address, s.address)],
      ));
  return id;
}

/// Categories, brands and units of products.
Future<void> manageCatalog(BuildContext context, WidgetRef ref) {
  final s = Strings.of(context);
  final catalog = ref.services.catalog, entering = ref.services.entering, actor = ref.actor;
  return showDialog<void>(
      context: context,
      builder: (_) => ManageDialog([
            ManagedList(
                title: s.categoriesWord,
                addLabel: s.newCategory,
                load: () async =>
                    [for (final c in await catalog.categories()) (id: c.id, name: c.nameAr, archived: false)],
                edit: (context, id) async {
                  final old = (await catalog.categories()).where((c) => c.id == id).firstOrNull?.nameAr;
                  if (!context.mounted) return;
                  await nameForm(context, id == null ? s.newCategory : s.editCategory,
                      (n) => entering.saveCategory(actor, n, id: id), old);
                },
                remove: (id) async {
                  await entering.removeCategory(actor, id);
                  return null;
                },
                removeBody: s.deleteNameConfirm),
            ManagedList(
                title: s.brandsWord,
                addLabel: s.newBrand,
                load: () async => [for (final b in await catalog.brands()) (id: b.id, name: b.nameAr, archived: false)],
                edit: (context, id) async {
                  final old = (await catalog.brands()).where((b) => b.id == id).firstOrNull?.nameAr;
                  if (!context.mounted) return;
                  await nameForm(
                      context, id == null ? s.newBrand : s.editBrand, (n) => entering.saveBrand(actor, n, id: id), old);
                },
                remove: (id) async {
                  await entering.removeBrand(actor, id);
                  return null;
                },
                removeBody: s.deleteNameConfirm),
            ManagedList(
                title: s.unitsWord,
                addLabel: s.newUnit,
                load: () async => [for (final u in await catalog.units()) (id: u.id, name: u.nameAr, archived: false)],
                edit: (context, id) async {
                  final old = (await catalog.units()).where((u) => u.id == id).firstOrNull;
                  if (context.mounted) await unitForm(context, ref, old);
                },
                remove: (id) async {
                  await entering.removeUnit(actor, id);
                  return null;
                },
                removeBody: s.deleteUnitConfirm),
          ]));
}

Future<void> manageWarehouses(BuildContext context, WidgetRef ref) {
  final s = Strings.of(context);
  final inventory = ref.services.inventory, entering = ref.services.entering, actor = ref.actor;
  return showDialog<void>(
      context: context,
      builder: (_) => ManageDialog([
            ManagedList(
                title: s.navStock,
                addLabel: s.addWarehouse,
                load: () async => [
                      for (final w in await inventory.warehouses(includeArchived: true))
                        (id: w.id, name: '${w.name} (${code(w.code)})', archived: w.archivedAt != null)
                    ],
                edit: (context, id) async {
                  final old = (await inventory.warehouses()).where((w) => w.id == id).firstOrNull;
                  if (context.mounted) await warehouseForm(context, ref, old);
                },
                remove: (id) => entering.removeWarehouse(actor, id),
                restore: (id) => entering.restoreWarehouse(actor, id)),
          ]));
}

Future<void> manageExpenseCategories(BuildContext context, WidgetRef ref) {
  final s = Strings.of(context);
  final finance = ref.services.finance, entering = ref.services.entering, actor = ref.actor;
  return showDialog<void>(
      context: context,
      builder: (_) => ManageDialog([
            ManagedList(
                title: s.expenseCategories,
                addLabel: s.newExpenseCategory,
                load: () async => [
                      for (final c in await finance.categories(includeArchived: true))
                        (id: c.id, name: c.nameAr, archived: c.archivedAt != null)
                    ],
                edit: (context, id) async {
                  final old = (await finance.categories()).where((c) => c.id == id).firstOrNull?.nameAr;
                  if (!context.mounted) return;
                  await nameForm(context, id == null ? s.newExpenseCategory : s.editWord,
                      (n) => entering.saveMoneyCategory(actor, n, id: id), old);
                },
                remove: (id) => entering.removeMoneyCategory(actor, id),
                restore: (id) => entering.restoreMoneyCategory(actor, id)),
          ]));
}
