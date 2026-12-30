import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'office_invoice.dart' show balanceText;
import 'paper_head.dart';
import 'statement_page.dart';

String _today() => code(DateTime.now().toIso8601String().substring(0, 10));

/// Shows a list on upright A4 pages, to print or save. Each line begins with its number.
Future<void> printList(BuildContext context, WidgetRef ref,
        {required String title,
        String? note,
        required List<(String, bool)> columns,
        required List<List<String>> rows,
        List<String>? totals,
        required List<int> flex}) =>
    attempt(context, () async {
      final arabic = isArabic(context);
      final head = await letterheadOf(ref);
      final pages = <Uint8List>[];
      final bytes = await tablePdf(
          title: title,
          subtitle: [_today(), if (note != null) note].join('  ·  '),
          columns: ['#', for (final (name, _) in columns) name],
          numeric: [true, for (final (_, numeric) in columns) numeric],
          rows: [for (final (i, row) in rows.indexed) ['${i + 1}', ...row]],
          totals: totals == null ? null : ['', ...totals],
          flex: [1, ...flex],
          portrait: true,
          rightToLeft: arabic,
          head: head,
          onPage: pages.add);
      if (!context.mounted) return;
      await showPaperPreview(context,
          name: '$title ${DateTime.now().toIso8601String().substring(0, 10)}.pdf',
          bytes: bytes,
          pages: pages,
          text: title);
    });

/// Each product and how many of it are available, and nothing else.
Future<void> printProducts(BuildContext context, WidgetRef ref, List<ProductSummary> products,
    {required String title, String? note}) {
  final s = Strings.of(context);
  return printList(context, ref,
      title: title,
      note: note,
      columns: [(s.product, false), (s.availableCount, true)],
      flex: const [9, 4],
      rows: [for (final p in products) [p.product.nameAr, '${p.available} ${p.unit}']]);
}

/// Everyone in one list with their balance, and what it all comes to. A balance
/// is what they owe; less than zero is theirs.
Future<void> printBalances(
    BuildContext context, WidgetRef ref, List<({String name, String? phone, int balance})> people,
    {required String title}) {
  final s = Strings.of(context);
  return printList(context, ref,
      title: title,
      columns: [(s.name, false), (s.phone, false), (s.balance, true)],
      flex: const [8, 4, 5],
      rows: [for (final p in people) [p.name, code(p.phone ?? ''), balanceText(s, p.balance)]],
      totals: [s.total, '', balanceText(s, people.fold(0, (sum, p) => sum + p.balance))]);
}

/// Who owes, the largest first, and what the market owes altogether.
class MarketDebtPage extends ConsumerStatefulWidget {
  const MarketDebtPage({super.key});

  @override
  ConsumerState<MarketDebtPage> createState() => _MarketDebtState();
}

class _MarketDebtState extends ConsumerState<MarketDebtPage> {
  var _round = 0;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Loaded<List<CustomerSummary>>(
      key: ValueKey(_round),
      load: () async => [
        // Whoever is off the lists still owes what they owe.
        for (final c in await ref.services.customers.list(includeArchived: true)) if (c.balance > 0) c
      ]..sort((a, b) => b.balance.compareTo(a.balance)),
      builder: (context, owing, _) {
        final sum = owing.fold(0, (sum, c) => sum + c.balance);
        return DeskPage(
          title: s.marketDebt,
          actions: [
            OutlinedButton.icon(
                onPressed: owing.isEmpty
                    ? null
                    : () => printBalances(
                        context,
                        ref,
                        [
                          for (final c in owing)
                            (name: c.customer.name, phone: c.customer.phone, balance: c.balance)
                        ],
                        title: s.marketDebt),
                icon: const Icon(Icons.print_outlined),
                label: Text(s.printList)),
          ],
          child: Padding(
            padding: pagePadding(context),
            child: LedgerTable<CustomerSummary>(
              head: FigureStrip(minWidth: 160, figures: [
                Figure(label: s.marketDebt, value: money(sum)),
                Figure(label: s.owingCustomers, value: '${owing.length}'),
              ]),
              rows: owing,
              onTap: (c) async {
                await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) => StatementPage(
                            id: c.customer.id, name: c.customer.name, phone: c.customer.phone, supplier: false)));
                if (mounted) setState(() => _round++);
              },
              empty: EmptyState(icon: Icons.task_alt, message: s.marketDebtEmpty),
              totals: [s.total, '', money(sum)],
              columns: [
                Col.text(s.name, (c) => c.customer.name, width: 220, flex: 3, sortBy: (c) => c.customer.name),
                Col.text(s.phone, (c) => code(c.customer.phone ?? ''), width: 140, muted: true),
                Col.text(s.balance, (c) => money(c.balance), width: 140, numeric: true, sortBy: (c) => c.balance),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// What is available of every product, in all warehouses or in one.
class AvailableStockPage extends ConsumerStatefulWidget {
  const AvailableStockPage({super.key});

  @override
  ConsumerState<AvailableStockPage> createState() => _AvailableStockState();
}

class _AvailableStockState extends ConsumerState<AvailableStockPage> {
  /// Empty for all of them.
  var _warehouse = '';
  var _hideEmpty = true;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Loaded<(Map<String, String>, List<ProductSummary>)>(
      key: ValueKey(_warehouse),
      load: () async => (
        {'': s.allWarehouses, for (final w in await ref.services.inventory.warehouses()) w.id: w.name},
        await ref.services.catalog.list(warehouseId: _warehouse),
      ),
      builder: (context, data, _) {
        final (warehouses, all) = data;
        final products = [for (final p in all) if (!_hideEmpty || p.available != 0) p];
        return DeskPage(
          title: s.availableStock,
          actions: [
            OutlinedButton.icon(
                onPressed: products.isEmpty
                    ? null
                    : () => printProducts(context, ref, products,
                        title: s.availableStock, note: warehouses[_warehouse]),
                icon: const Icon(Icons.print_outlined),
                label: Text(s.printList)),
          ],
          toolbar: Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SizedBox(
                width: 240,
                child: Choice<String>(
                    label: s.warehouse,
                    value: _warehouse,
                    options: warehouses,
                    onChanged: (v) => setState(() => _warehouse = v ?? ''))),
            FilterChip(
                label: Text(s.hideEmpty),
                selected: _hideEmpty,
                onSelected: (v) => setState(() => _hideEmpty = v)),
          ]),
          child: Padding(
            padding: pagePadding(context),
            child: LedgerTable<ProductSummary>(
              rows: products,
              empty: EmptyState(icon: Icons.inventory_2_outlined, message: s.noStock),
              columns: [
                Col.text(s.product, (p) => p.product.nameAr,
                    width: 220, flex: 3, sortBy: (p) => p.product.nameAr),
                Col.text(s.sku, (p) => code(p.product.sku), width: 120, muted: true, sortBy: (p) => p.product.sku),
                Col.text(s.availableCount, (p) => '${p.available} ${p.unit}',
                    width: 140, numeric: true, sortBy: (p) => p.available),
              ],
            ),
          ),
        );
      },
    );
  }
}
