import 'package:flutter/material.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../rep_controller.dart';
import 'common.dart';

/// What the representative carries.
class StockTab extends StatefulWidget {
  const StockTab(this.controller, {super.key});
  final RepController controller;

  @override
  State<StockTab> createState() => _StockTabState();
}

class _StockTabState extends State<StockTab> {
  var _search = '';

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Live<List<StockLine>>(widget.controller, load: widget.controller.field.stock, builder: (context, all) {
      if (all.isEmpty) return EmptyState(icon: Icons.inventory_2_outlined, message: s.noStock);
      final term = _search.trim().toLowerCase();
      final lines = [for (final l in all) if (l.name.toLowerCase().contains(term)) l];
      return Column(children: [
        Padding(
          padding: const EdgeInsets.all(Space.m),
          child: SearchField(
              label: s.searchShort, clearTooltip: s.clearSearch, onChanged: (v) => setState(() => _search = v)),
        ),
        Expanded(
          child: lines.isEmpty
              ? EmptyState(icon: Icons.search_off, message: s.noMatches, hint: s.noMatchesHint)
              : Material(
                  color: context.k.surface,
                  child: ListView.separated(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      itemCount: lines.length,
                      separatorBuilder: (_, _) => const Divider(),
                      itemBuilder: (context, i) => _line(context, s, lines[i])),
                ),
        ),
      ]);
    });
  }

  Widget _line(BuildContext context, Strings s, StockLine line) => FigureRow(
        title: line.name,
        subtitle: Text([
          '${s.receivedStock} ${line.received}',
          '${s.soldStock} ${line.sold}',
          '${s.returnedStock} ${line.returned}',
          if (line.quarantine > 0) '${s.underInspection} ${line.quarantine}',
          if (line.damaged > 0) '${s.damagedStock} ${line.damaged}',
        ].join(' · ')),
        label: s.sellableStock,
        figure: '${line.sellable}',
        onTap: () => push<void>(context, _Movements(widget.controller, line)),
      );
}

class _Movements extends StatelessWidget {
  const _Movements(this.controller, this.line);
  final RepController controller;
  final StockLine line;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    String name(String type) => switch (type) {
          'handover' => s.moveHandover,
          'sale' => s.moveSale,
          'customer_return' => s.moveReturn,
          'return_to_warehouse' => s.moveBack,
          _ => type,
        };
    return Scaffold(
      backgroundColor: context.k.surface,
      appBar: AppBar(title: Text(line.name)),
      body: Live<List<LocalInventoryMovement>>(controller,
          load: () => controller.field.movements(line.productId),
          builder: (context, movements) => movements.isEmpty
              ? EmptyState(icon: Icons.swap_vert, message: s.noRecords)
              : ListView.separated(
                  itemCount: movements.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (context, i) {
                    final m = movements[i];
                    return ListTile(
                      title: Text(name(m.type)),
                      subtitle: Text(dateTime(m.occurredAt)),
                      trailing: Text(ltr('${m.qtyDelta > 0 ? '+' : ''}${m.qtyDelta}'),
                          style: context.type.titleMedium!
                              .copyWith(color: m.qtyDelta > 0 ? context.k.good.ink : context.k.bad.ink)),
                    );
                  })),
    );
  }
}
