import 'package:flutter/material.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';

/// The first five of [rows], largest first, each with a bar against the first.
class RankingPanel extends StatelessWidget {
  const RankingPanel(
      {super.key, required this.title, required this.rows, required this.text, required this.empty, this.trailing});
  final String title, empty;
  final List<({String name, int value})> rows;
  final String Function(int) text;
  final Widget? trailing;

  /// Column [value] of report [rows] added up for each name in column [name].
  static List<({String name, int value})> of(List<List<Object?>> rows, {required int name, required int value}) {
    final sums = <String, int>{};
    for (final r in rows) {
      sums.update('${r[name]}', (v) => v + ((r[value] as int?) ?? 0), ifAbsent: () => (r[value] as int?) ?? 0);
    }
    return [for (final MapEntry(key: name, value: sum) in sums.entries) (name: name, value: sum)]
      ..sort((a, b) => b.value.compareTo(a.value));
  }

  @override
  Widget build(BuildContext context) {
    final top = rows.where((r) => r.value > 0).take(5).toList();
    return Panel(
      title: title,
      trailing: trailing,
      child: top.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.s),
              child: Text(empty, style: TextStyle(color: context.k.muted)))
          : Column(children: [
              for (final r in top)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: MergeSemantics(
                    child: Column(children: [
                      Row(children: [
                        Expanded(child: Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
                        Text(text(r.value), style: context.type.titleSmall),
                      ]),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                          value: r.value / top.first.value, minHeight: 4, color: context.k.action),
                    ]),
                  ),
                ),
            ]),
    );
  }
}
