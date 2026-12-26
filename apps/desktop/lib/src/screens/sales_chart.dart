import 'dart:math';

import 'package:flutter/material.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';

import 'common.dart';

/// Money per day, or with [monthly] per month, to see the shape of a period at a glance. The last day of the
/// range stands out, and every bar tells its figure under the pointer.
class SalesChart extends StatelessWidget {
  const SalesChart(this.days, {super.key, this.height = 148, this.monthly = false});
  final List<({DateTime day, int total})> days;
  final double height;
  final bool monthly;

  static const _labels = 18.0, _top = 18.0;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final highest = days.fold<int>(0, (m, d) => max(m, d.total));
    final small = context.type.labelSmall!;
    // The height is outside, for panels that measure their content.
    return SizedBox(
      height: height,
      child: LayoutBuilder(builder: (context, box) {
        // Every label when they fit, otherwise one in so many.
        final step = max(1, (22 * days.length / box.maxWidth).ceil());
        return Stack(children: [
          PositionedDirectional(
              top: 0, start: 0, child: Text(money(highest), style: small)),
          Positioned(
              top: _top, left: 0, right: 0, child: Divider(color: k.rule)),
          Positioned.fill(
            top: _top,
            // Time runs left to right in both languages.
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (final (i, d) in days.indexed)
                  Expanded(
                    child: Tooltip(
                      message: '${code(d.day.toIso8601String().substring(0, monthly ? 7 : 10))}\n${money(d.total)}',
                      textAlign: TextAlign.center,
                      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Container(
                          height: d.total == 0 || highest == 0
                              ? 2
                              : max(3, (height - _labels - _top) * d.total / highest),
                          margin: EdgeInsets.symmetric(horizontal: days.length > 31 ? 1 : 3),
                          decoration: BoxDecoration(
                            color: d.total == 0
                                ? k.rule
                                : i == days.length - 1
                                    ? k.action
                                    : k.action.withOpacity(.45),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                          ),
                        ),
                        SizedBox(
                          height: _labels,
                          child: (days.length - 1 - i) % step == 0
                              ? OverflowBox(
                                  maxWidth: 40,
                                  child: Text('${monthly ? d.day.month : d.day.day}',
                                      maxLines: 1, textAlign: TextAlign.center, style: small))
                              : null,
                        ),
                      ]),
                    ),
                  ),
              ]),
            ),
          ),
        ]);
      }),
    );
  }
}
