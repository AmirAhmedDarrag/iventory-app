import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'office_invoice.dart';
import 'other_screens.dart' show formatTime;
import 'paper_head.dart';
import 'period_picker.dart';
import 'statement_page.dart';

/// Finds a product by typing; what is chosen stays in the field.
class ProductFinder extends StatelessWidget {
  const ProductFinder(
      {super.key, required this.products, required this.chosen, required this.onPicked, this.autofocus = true});
  final List<ProductValue> products;
  final String? chosen;
  final ValueChanged<ProductValue> onPicked;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FindField<ProductValue>(
      label: s.findMovement,
      autofocus: autofocus && chosen == null,
      text: products.where((p) => p.id == chosen).firstOrNull?.name ?? '',
      items: products,
      rank: (p, query) => findRank(query, name: p.name, codes: [p.sku]),
      tile: (p) => (title: p.name, detail: code(p.sku), trailing: '${p.quantity} ${p.unit}'),
      emptyLabel: s.noMatches,
      onPicked: onPicked,
    );
  }
}

int _each(int value, int quantity) => quantity == 0 ? 0 : divideRounded(value, quantity);

/// Who a product was sold to, for how much, and every other way it came and went.
class MovementScreen extends ConsumerStatefulWidget {
  const MovementScreen({super.key, this.productId});
  final String? productId;

  @override
  ConsumerState<MovementScreen> createState() => _MovementState();
}

class _MovementState extends ConsumerState<MovementScreen> {
  late String? _product = widget.productId;
  var _byTaker = true;
  Period _period = wholePeriod;

  Future<void> _paper(ProductValue product, ProductMovement movement) => attempt(context, () async {
        final s = Strings.of(context);
        final arabic = isArabic(context);
        final head = await letterheadOf(ref);
        final columns = _byTaker ? _takerColumns(s) : _moveColumns(s);
        final rows = _byTaker
            ? [for (final t in takersOf(movement)) [for (final c in _takerColumns(s)) c.$3(t)]]
            : [for (final l in movement.lines) [for (final c in _moveColumns(s)) c.$3(l)]];
        final pages = <Uint8List>[];
        final title = '${s.navMovement}: ${product.name}';
        final bytes = await tablePdf(
            title: title,
            subtitle: periodText(s, _period),
            columns: [for (final c in columns) c.$1],
            numeric: [for (final c in columns) c.$2],
            rows: rows,
            rightToLeft: arabic,
            head: head,
            onPage: pages.add);
        if (!mounted) return;
        await showPaperPreview(context,
            name: '${s.navMovement} ${code(product.sku)}.pdf'.replaceAll(RegExp(r'[\\/:*?"<>|\u2066\u2069]'), ''),
            bytes: bytes,
            pages: pages,
            text: title);
      });

  static String _day(int at) =>
      code(DateTime.fromMillisecondsSinceEpoch(at).toIso8601String().substring(0, 10));

  List<(String, bool, String Function(ProductTaker))> _takerColumns(Strings s) => [
        (s.customerWord, false, (t) => t.party),
        (s.invoicesCount, true, (t) => '${t.papers}'),
        (s.quantity, true, (t) => '${t.quantity}'),
        (s.averagePrice, true, (t) => money(_each(t.value, t.quantity))),
        (s.total, true, (t) => money(t.value)),
        (s.lastSale, false, (t) => _day(t.last)),
      ];

  static String entryText(Strings s, ProductLine l, bool arabic) => switch (l.entry) {
        ProductEntry.sale => s.saleWord,
        ProductEntry.returned => s.returnWord,
        ProductEntry.purchase => s.purchaseWord,
        ProductEntry.sentBack => s.purchaseReturnWord,
        ProductEntry.other => reportWord(l.type, arabic),
      };

  List<(String, bool, String Function(ProductLine))> _moveColumns(Strings s) {
    final arabic = isArabic(context), buys = ref.may(Permission.purchasesView);
    return [
      (s.date, false, (l) => _day(l.at)),
      (s.licType, false, (l) => entryText(s, l, arabic)),
      (s.party, false, (l) => [l.party, if (l.by.isNotEmpty) l.by].join(' · ')),
      (s.number, false, (l) => code(l.number)),
      (s.inWord, true, (l) => l.change > 0 ? '${l.change}' : ''),
      (s.outWord, true, (l) => l.change < 0 ? '${-l.change}' : ''),
      (
        s.price,
        true,
        // What it was bought at is not for everyone who may see where it went.
        (l) => l.value == 0 || (l.entry == ProductEntry.purchase || l.entry == ProductEntry.sentBack) && !buys ? '' : money(_each(l.value, l.change.abs()))
      ),
      (s.stockAfter, true, (l) => '${l.balance}'),
    ];
  }

  Future<void> _open(ProductLine l) async {
    if (await openEntry(context, ref, l) && mounted) {
      setState(() => _period = (from: _period.from, to: _period.to));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Loaded<List<ProductValue>>(
      load: () => ref.services.inventory.valuation(),
      builder: (context, products, _) {
        final product = products.where((p) => p.id == _product).firstOrNull;
        return DeskPage(
          title: s.navMovement,
          toolbar: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ProductFinder(products: products, chosen: _product, onPicked: (p) => setState(() => _product = p.id)),
            if (product != null) ...[
              const SizedBox(height: Space.sm),
              Wrap(spacing: Space.l, runSpacing: Space.s, children: [
                Segments<bool>(
                    value: _byTaker,
                    options: {true: s.takersTab, false: s.allMovesTab},
                    onChanged: (v) => setState(() => _byTaker = v)),
                PeriodPicker(onChanged: (p) => setState(() => _period = p)),
              ]),
            ],
          ]),
          child: product == null
              ? EmptyState(icon: Icons.swap_vert, message: s.movementEmpty, hint: s.movementEmptyHint)
              : Loaded<ProductMovement>(
                  key: ValueKey((_product, _period)),
                  load: () => ref.services.inventory
                      .productMovement(product.id, from: _period.from, to: _period.to),
                  builder: (context, movement, _) => _body(s, product, movement),
                ),
        );
      },
    );
  }

  Widget _body(Strings s, ProductValue product, ProductMovement movement) {
    final takers = takersOf(movement);
    final sold = takers.fold(0, (sum, t) => sum + t.quantity), value = takers.fold(0, (sum, t) => sum + t.value);
    final bought = movement.lines
        .where((l) => l.entry == ProductEntry.purchase)
        .fold(0, (sum, l) => sum + l.change);
    final head = FigureStrip(minWidth: 140, figures: [
          Figure(label: s.soldQuantity, value: '$sold ${product.unit}'),
          Figure(label: s.soldValue, value: money(value)),
          Figure(label: s.averagePrice, value: money(_each(value, sold))),
          Figure(label: s.boughtQuantity, value: '$bought ${product.unit}'),
          Figure(label: s.heldNow, value: '${product.quantity} ${product.unit}'),
        ]);
    return Padding(
      padding: pagePadding(context),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: _byTaker
              ? LedgerTable<ProductTaker>(
                  key: const ValueKey('takers'),
                  head: head,
                  rows: takers,
                  onTap: (t) => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                          builder: (_) => TakerPage(product: product, taker: t, period: _period))),
                  empty: EmptyState(icon: Icons.person_search_outlined, message: s.noTakers),
                  totals: [s.total, '', '$sold', money(_each(value, sold)), money(value), ''],
                  columns: [
                    for (final (i, c) in _takerColumns(s).indexed)
                      Col.text(c.$1, c.$3, width: i == 0 ? 190 : 110, flex: i == 0 ? 3 : 1, numeric: c.$2),
                  ])
              : LedgerTable<ProductLine>(
                  key: const ValueKey('moves'),
                  head: head,
                  rows: movement.lines.reversed.toList(),
                  onTap: _open,
                  empty: EmptyState(icon: Icons.swap_vert, message: s.noMovements),
                  columns: [
                    for (final (i, c) in _moveColumns(s).indexed)
                      Col.text(c.$1, c.$3,
                          width: i == 2 ? 170 : i == 3 ? 150 : 92, flex: i == 2 ? 3 : 1, numeric: c.$2),
                  ]),
        ),
        const SizedBox(height: Space.sm),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
              onPressed: () => _paper(product, movement),
              icon: const Icon(Icons.print_outlined),
              label: Text(s.showStatement)),
        ),
      ]),
    );
  }
}

/// Opens the invoice or the return behind a movement, if there is one.
Future<bool> openEntry(BuildContext context, WidgetRef ref, ProductLine l) {
  final (PaperKind, String)? paper = switch (l.entry) {
    ProductEntry.sale => (PaperKind.sale, l.source),
    ProductEntry.returned => (PaperKind.saleReturn, l.source),
    ProductEntry.purchase => (PaperKind.purchase, l.number),
    ProductEntry.sentBack => (PaperKind.purchaseReturn, l.number),
    ProductEntry.other => null,
  };
  return paper == null ? Future.value(false) : openPaper(context, ref, paper.$1, id: paper.$2);
}

/// One customer and one product: who they are, and every invoice they took it on.
class TakerPage extends ConsumerWidget {
  const TakerPage({super.key, required this.product, required this.taker, required this.period});
  final ProductValue product;
  final ProductTaker taker;
  final Period period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final arabic = isArabic(context);
    return Loaded<({CustomerSummary? customer, List<ProductLine> lines})>(
      load: () async => (
        customer: (await ref.services.customers.list(includeArchived: true))
            .where((c) => c.customer.id == taker.id)
            .firstOrNull,
        lines: [
          for (final l in (await ref.services.inventory
                  .productMovement(product.id, from: period.from, to: period.to))
              .lines)
            if (l.partyId == taker.id && l.entry != ProductEntry.purchase) l
        ].reversed.toList(),
      ),
      builder: (context, d, _) => DeskPage(
        title: taker.party,
        note: '${s.navMovement}: ${product.name}  ·  ${periodText(s, period)}',
        actions: [
          FilledButton.icon(
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                      builder: (_) => StatementPage(
                          id: taker.id, name: taker.party, phone: d.customer?.customer.phone, supplier: false))),
              icon: const Icon(Icons.receipt_long_outlined),
              label: Text(s.statement)),
        ],
        child: Padding(
          padding: pagePadding(context),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: LedgerTable<ProductLine>(
                head: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FigureStrip(minWidth: 140, figures: [
              Figure(label: s.quantity, value: '${taker.quantity} ${product.unit}'),
              Figure(label: s.averagePrice, value: money(_each(taker.value, taker.quantity))),
              Figure(label: s.total, value: money(taker.value)),
              if (d.customer case final c?) Figure(label: s.runningBalance, value: balanceText(s, c.balance)),
            ]),
            if (d.customer case final c?)
              if ((c.customer.phone ?? c.address) != null)
                Padding(
                  padding: const EdgeInsets.only(top: Space.sm),
                  child: Wrap(spacing: Space.l, children: [
                    if (c.customer.phone case final phone?) Text('${s.phone}: ${code(phone)}'),
                    if (c.address case final address?) Text('${s.address}: $address'),
                  ]),
                ),
                ]),
                rows: d.lines,
                onTap: (l) => openEntry(context, ref, l),
                columns: [
                  Col.text(s.date, (l) => formatTime(context, l.at), width: 170, sortBy: (l) => l.at),
                  Col.text(s.licType, (l) => _MovementState.entryText(s, l, arabic), width: 90),
                  Col.text(s.number, (l) => code(l.number), width: 160),
                  Col.text(s.representative, (l) => l.by.isEmpty ? s.soldAtOffice : l.by, width: 130, muted: true),
                  Col.text(s.quantity, (l) => '${l.change.abs()}', width: 90, numeric: true),
                  Col.text(s.price, (l) => money(_each(l.value, l.change.abs())), width: 100, numeric: true),
                  Col.text(s.total, (l) => money(l.value), width: 110, numeric: true),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// What a product cost each time it was bought, its average, and what is held of
/// it worth; before one is chosen, the same of every product.
class ValuationScreen extends ConsumerStatefulWidget {
  const ValuationScreen({super.key});

  @override
  ConsumerState<ValuationScreen> createState() => _ValuationState();
}

class _ValuationState extends ConsumerState<ValuationScreen> {
  String? _product;
  var _round = 0;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    String each(int? v) => v == null ? '—' : money(v);
    return Loaded<List<ProductValue>>(
      key: ValueKey(_round),
      load: () => ref.services.inventory.valuation(),
      builder: (context, products, _) {
        final product = products.where((p) => p.id == _product).firstOrNull;
        return DeskPage(
          title: s.navValuation,
          actions: [
            if (product != null)
              OutlinedButton.icon(
                  onPressed: () => setState(() => _product = null),
                  icon: const Icon(Icons.list),
                  label: Text(s.allProducts)),
          ],
          toolbar: ProductFinder(
              // The list under it is read first on a phone.
              autofocus: !context.narrow,
              products: products, chosen: _product, onPicked: (p) => setState(() => _product = p.id)),
          child: Padding(
            padding: pagePadding(context),
            child: product != null
                ? _one(s, product)
                : LedgerTable<ProductValue>(
                    rows: products,
                    onTap: (p) => setState(() => _product = p.id),
                    empty: EmptyState(icon: Icons.inventory_2_outlined, message: s.noProducts, hint: s.noProductsHint),
                    totals: [s.total, '', '', '', '', money(products.fold(0, (sum, p) => sum + p.value))],
                    columns: [
                      Col.text(s.product, (p) => p.name, width: 180, flex: 3, sortBy: (p) => p.name),
                      Col.text(s.sku, (p) => code(p.sku), width: 100, muted: true, sortBy: (p) => p.sku),
                      Col.text(s.heldNow, (p) => '${p.quantity} ${p.unit}',
                          width: 120, numeric: true, sortBy: (p) => p.quantity),
                      Col.text(s.averageCost, (p) => each(p.average),
                          width: 120, numeric: true, sortBy: (p) => p.average ?? -1),
                      Col.text(s.lastCost, (p) => each(p.last), width: 130, numeric: true, sortBy: (p) => p.last ?? -1),
                      Col.text(s.stockValue, (p) => money(p.value),
                          width: 130, numeric: true, sortBy: (p) => p.value),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _one(Strings s, ProductValue product) => Loaded<List<ProductLine>>(
        key: ValueKey(product.id),
        load: () async => [
          for (final l in (await ref.services.inventory.productMovement(product.id)).lines.reversed)
            if (l.entry == ProductEntry.purchase) l
        ],
        builder: (context, bought, _) {
          final costs = [for (final l in bought) _each(l.value, l.change)]..sort();
          String each(int? v) => v == null ? '—' : money(v);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: LedgerTable<ProductLine>(
                head: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FigureStrip(minWidth: 150, figures: [
              Figure(label: s.averageCost, value: each(product.average)),
              Figure(label: s.lastCost, value: each(product.last)),
              Figure(label: s.lowestCost, value: each(costs.firstOrNull)),
              Figure(label: s.highestCost, value: each(costs.lastOrNull)),
              Figure(label: s.salePrice, value: each(product.price)),
              if ((product.price, product.average) case (final price?, final cost?) when ref.may(Permission.profitView))
                Figure(
                    label: s.profitPerUnit,
                    value: money(price - cost),
                    tone: price < cost ? StatusTone.danger : null),
              Figure(label: s.heldNow, value: '${product.quantity} ${product.unit}'),
              Figure(label: s.stockValue, value: money(product.value)),
            ]),
            const SizedBox(height: Space.m),
            Text(s.purchasesOfProduct, style: context.type.titleMedium),
                ]),
                rows: bought,
                onTap: (l) async {
                  if (await openEntry(context, ref, l) && mounted) setState(() => _round++);
                },
                empty: EmptyState(icon: Icons.move_to_inbox_outlined, message: s.neverBought),
                columns: [
                  Col.text(s.date, (l) => formatTime(context, l.at), width: 170, sortBy: (l) => l.at),
                  Col.text(s.supplier, (l) => l.party, width: 160, flex: 2),
                  Col.text(s.number, (l) => code(l.number), width: 140, muted: true),
                  Col.text(s.quantity, (l) => '${l.change} ${product.unit}', width: 110, numeric: true),
                  Col.text(s.unitCost, (l) => money(_each(l.value, l.change)),
                      width: 120, numeric: true, sortBy: (l) => _each(l.value, l.change)),
                  Col.text(s.total, (l) => money(l.value), width: 120, numeric: true),
                ],
              ),
            ),
          ]);
        },
      );
}
