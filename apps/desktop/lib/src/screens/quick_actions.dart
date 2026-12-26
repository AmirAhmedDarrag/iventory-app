import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart' show PaperKind;
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'finance_screen.dart' show MoneyKind, moneyForm;
import 'office_invoice.dart' show openPaper;
import 'pages.dart';
import 'product_pages.dart' show MovementScreen;
import 'statement_page.dart';

/// What is entered all day, one press away from every page.
enum QuickAction {
  sale(Icons.post_add, LogicalKeyboardKey.f2, Permission.salesManage),
  purchase(Icons.move_to_inbox_outlined, LogicalKeyboardKey.f3, Permission.purchasesManage),
  saleReturn(Icons.assignment_return_outlined, LogicalKeyboardKey.f9, Permission.salesManage),
  purchaseReturn(Icons.outbox_outlined, LogicalKeyboardKey.f11, Permission.purchasesManage),
  customerIn(Icons.south_west, LogicalKeyboardKey.f4, Permission.financeManage),
  supplierOut(Icons.north_east, LogicalKeyboardKey.f6, Permission.financeManage),
  generalIn(Icons.add_card, LogicalKeyboardKey.f7, Permission.financeManage),
  generalOut(Icons.receipt_outlined, LogicalKeyboardKey.f8, Permission.financeManage);

  const QuickAction(this.icon, this.key, this.permission);
  final IconData icon;
  final LogicalKeyboardKey key;
  final Permission permission;

  String label(Strings s) => switch (this) {
        sale => s.newOfficeSale,
        purchase => s.newPurchase,
        saleReturn => s.saleReturnWord,
        purchaseReturn => s.purchaseReturnWord,
        customerIn => s.customerIn,
        supplierOut => s.supplierOut,
        generalIn => s.receiptVoucher,
        generalOut => s.paymentVoucher,
      };

  Future<bool> run(BuildContext context, WidgetRef ref) => switch (this) {
        sale => openPaper(context, ref, PaperKind.sale),
        purchase => openPaper(context, ref, PaperKind.purchase),
        saleReturn => openPaper(context, ref, PaperKind.saleReturn),
        purchaseReturn => openPaper(context, ref, PaperKind.purchaseReturn),
        customerIn => moneyForm(context, ref, MoneyKind.customerIn),
        supplierOut => moneyForm(context, ref, MoneyKind.supplierOut),
        generalIn => moneyForm(context, ref, MoneyKind.generalIn),
        generalOut => moneyForm(context, ref, MoneyKind.generalOut),
      };

  /// Runs it, then opens the page behind it again so it shows what was added.
  Future<void> start(BuildContext context, WidgetRef ref) async {
    if (await run(context, ref) && context.mounted) {
      ref.read(placeProvider.notifier).open(ref.read(placeProvider));
    }
  }
}

/// The button at the head of the navigation.
class NewButton extends ConsumerWidget {
  const NewButton({super.key, required this.narrow});
  final bool narrow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final actions = [for (final a in QuickAction.values) if (ref.may(a.permission)) a];
    if (actions.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.sm, Space.s, Space.sm, Space.s),
      child: PopupMenuButton<QuickAction>(
        tooltip: s.newWord,
        position: PopupMenuPosition.under,
        constraints: const BoxConstraints(minWidth: 240),
        onSelected: (action) => action.start(context, ref),
        itemBuilder: (context) => [
          for (final a in actions)
            PopupMenuItem(
                value: a,
                child: Row(children: [
                  Icon(a.icon),
                  const SizedBox(width: Space.sm),
                  Expanded(child: Text(a.label(s))),
                  const SizedBox(width: Space.m),
                  Text(a.key.keyLabel, style: context.type.labelSmall),
                ])),
        ],
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: Palette.mango, borderRadius: BorderRadius.circular(Radii.card)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.add, color: Palette.ink),
            if (!narrow) ...[
              const SizedBox(width: Space.s),
              Text(s.newWord,
                  style: context.type.labelLarge!.copyWith(color: Palette.ink, fontWeight: FontWeight.w700)),
            ],
          ]),
        ),
      ),
    );
  }
}

/// A customer, a supplier or a product, found from one field.
typedef Found = ({String id, String name, String kind, String? phone, List<String> codes, String trailing, bool supplier, bool product});

Future<List<Found>> loadFound(WidgetRef ref, Strings s) async {
  final services = ref.services;
  final mayMove = DeskPlace.movement.openTo(ref.actor);
  return [
    if (ref.may(Permission.customersView))
    for (final c in await services.customers.list())
      (
        id: c.customer.id,
        name: c.customer.name,
        kind: s.customerWord,
        phone: c.customer.phone,
        codes: [c.customer.code, c.customer.phone ?? ''],
        trailing: s.statementOf,
        supplier: false,
        product: false
      ),
    if (ref.may(Permission.purchasesView))
    for (final x in await services.inventory.supplierList())
      (
        id: x.supplier.id,
        name: x.supplier.name,
        kind: s.supplier,
        phone: x.supplier.phone,
        codes: [x.supplier.phone ?? ''],
        trailing: s.statementOf,
        supplier: true,
        product: false
      ),
    if (mayMove)
      for (final p in await services.catalog.forInvoices())
        (
          id: p.product.id,
          name: p.product.nameAr,
          kind: s.product,
          phone: null,
          codes: [p.product.sku, for (final u in p.units) if (u.unit.barcode != null) u.unit.barcode!],
          trailing: s.navMovement,
          supplier: false,
          product: true
        ),
  ];
}

/// Goes straight to a statement, or to a product's movement.
class FindAnything extends StatelessWidget {
  const FindAnything({super.key, required this.items, this.label, this.autofocus = false, this.onPicked});
  final List<Found> items;
  final String? label;
  final bool autofocus;
  final ValueChanged<Found>? onPicked;

  static Future<void> open(BuildContext context, Found f) => Navigator.push(
      context,
      MaterialPageRoute<void>(
          builder: (_) => f.product
              ? MovementScreen(productId: f.id)
              : StatementPage(id: f.id, name: f.name, phone: f.phone, supplier: f.supplier)));

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FindField<Found>(
      label: label ?? s.findAnything,
      autofocus: autofocus,
      items: items,
      rank: (f, query) => findRank(query, name: f.name, codes: f.codes),
      tile: (f) => (
        title: f.name,
        detail: [f.kind, if (f.codes.first.isNotEmpty) code(f.codes.first)].join('  ·  '),
        trailing: f.trailing
      ),
      emptyLabel: s.noMatches,
      onPicked: onPicked ?? (f) => open(context, f),
    );
  }
}

/// Asks whose statement, then opens it.
Future<void> findStatement(BuildContext context, List<Found> items) async {
  final s = Strings.of(context);
  final found = await showDialog<Found>(
      context: context,
      builder: (dialog) => AppDialog(
            title: Text(s.statementOf),
            content: SizedBox(
                width: 420,
                child: Padding(
                  padding: const EdgeInsets.only(top: Space.s),
                  child: FindAnything(
                      items: [for (final f in items) if (!f.product) f],
                      label: s.searchParties,
                      autofocus: true,
                      onPicked: (f) => Navigator.pop(dialog, f)),
                )),
            actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: Text(s.cancel))],
          ));
  if (found != null && context.mounted) await FindAnything.open(context, found);
}
