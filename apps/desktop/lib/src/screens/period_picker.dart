import 'package:flutter/material.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';

/// The days a list covers; both null is from the beginning until now.
typedef Period = ({DateTime? from, DateTime? to});

const wholePeriod = (from: null, to: null);

String periodText(Strings s, Period p) => p.from == null || p.to == null
    ? s.statementAll
    : code('${p.from!.toIso8601String().substring(0, 10)} → ${p.to!.toIso8601String().substring(0, 10)}');

enum _Span { all, month, year, chosen }

class PeriodPicker extends StatefulWidget {
  const PeriodPicker({super.key, required this.onChanged});
  final ValueChanged<Period> onChanged;

  @override
  State<PeriodPicker> createState() => _PeriodPickerState();
}

class _PeriodPickerState extends State<PeriodPicker> {
  var _span = _Span.all;
  DateTimeRange? _chosen;

  void _set(_Span span) {
    final now = DateTime.now();
    setState(() => _span = span);
    widget.onChanged(switch (span) {
      _Span.all => wholePeriod,
      _Span.month => (from: DateTime(now.year, now.month), to: now),
      _Span.year => (from: DateTime(now.year), to: now),
      _Span.chosen => (from: _chosen!.start, to: _chosen!.end),
    });
  }

  Future<void> _choose() async {
    final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime(DateTime.now().year + 1),
        initialDateRange: _chosen);
    if (range == null || !mounted) return;
    _chosen = range;
    _set(_Span.chosen);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Wrap(spacing: Space.s, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
      Segments<_Span>(
          value: _span,
          options: {_Span.all: s.statementAll, _Span.month: s.thisMonth, _Span.year: s.thisYear},
          onChanged: _set),
      OutlinedButton.icon(
          onPressed: _choose,
          icon: const Icon(Icons.date_range),
          label: Text(_span == _Span.chosen ? periodText(s, (from: _chosen!.start, to: _chosen!.end)) : s.fromTo)),
    ]);
  }
}
