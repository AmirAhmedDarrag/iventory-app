import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';

/// Count what came back, explain every difference, close the trip.
class SettlementPage extends ConsumerStatefulWidget {
  const SettlementPage({super.key, required this.tripId});
  final String tripId;

  @override
  ConsumerState<SettlementPage> createState() => _SettlementState();
}

class _SettlementState extends ConsumerState<SettlementPage> {
  SettlementPreview? _data;
  final _cash = TextEditingController();
  final _note = TextEditingController();
  final _counts = <String, TextEditingController>{};
  final _reasons = <String, TextEditingController>{};
  final _choices = <String, Resolution>{};
  String? _error;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await ref.services.settlements.preview(widget.tripId);
    // What the representative counted on the phone, to check and correct. A
    // batch they did not list and are not expected to hold is zero.
    if (data.submitted case final SubmittedCount sent) {
      _cash.text = formatHundredths(sent.cash).replaceAll(',', '');
      for (final line in data.lines) {
        final counted = sent.counted[line.batchId] ?? (line.expected == 0 ? 0 : null);
        if (counted != null) _counts[line.batchId] = TextEditingController(text: '$counted');
      }
      _note.text = sent.note ?? '';
    }
    if (mounted) setState(() => _data = data);
  }

  @override
  void dispose() {
    for (final c in [_cash, _note, ..._counts.values, ..._reasons.values]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Null while the field is empty or not a whole number.
  int? _counted(String batch) {
    final value = parseHundredths(_counts[batch]?.text ?? '');
    return value == null || value % 100 != 0 ? null : value ~/ 100;
  }

  Future<void> _settle(SettlementPreview data) async {
    final s = Strings.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final cash = amount(_cash);
      final counted = {
        for (final line in data.lines) line.batchId: whole(_counts[line.batchId] ?? TextEditingController())
      };
      if (cash == null || counted.containsValue(null)) {
        throw const RecordException(RecordError.required);
      }
      await ref.services.settlements.settle(ref.actor, widget.tripId,
          actualCash: cash,
          counted: counted.cast<String, int>(),
          explained: {
            for (final MapEntry(key: key, value: resolution) in _choices.entries)
              key: (text: _reasons[key]?.text ?? '', resolution: resolution)
          },
          note: _note.text);
      if (mounted) Navigator.pop(context, true);
    } catch (e, stack) {
      final message = recordErrorText(s, e);
      if (message == s.unexpectedError) {
        FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _error = message;
        });
      }
    }
  }

  Widget _explain(Strings s, String key, List<Resolution> options) {
    String label(Resolution r) => switch (r) {
          Resolution.chargeRepresentative => s.chargeRep,
          Resolution.writeOff => s.writeOffGoods,
          Resolution.carryForward => s.carryForward,
          Resolution.corrected => s.correctedIt,
        };
    return Row(children: [
      Expanded(child: field(_reasons.putIfAbsent(key, TextEditingController.new), s.explainDifference)),
      const SizedBox(width: Space.m),
      Expanded(
        child: Choice<Resolution>(
          label: s.whatHappens,
          value: _choices[key],
          options: {for (final r in options) r: label(r)},
          onChanged: (r) => setState(() => _choices[key] = r!),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final data = _data;
    if (data == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final theme = Theme.of(context);
    final cash = parseHundredths(_cash.text);
    final difference = cash == null ? null : cash - data.expectedCash;
    Widget figure(String label, int value) => Chip(label: Text('$label: ${money(value)}'));

    return Scaffold(
      appBar: AppBar(title: Text('${s.settlement} · ${data.representative} · \u2066${data.trip.number}\u2069')),
      body: ListView(padding: const EdgeInsets.all(Space.l), children: [
        if (data.undecided > 0) StatusBadge(label: s.errDecideFirst, tone: StatusTone.warning),
        if (data.exceptions > 0) StatusBadge(label: s.errExceptionsFirst, tone: StatusTone.warning),
        if (data.submitted != null) StatusBadge(label: s.fromPhone, tone: StatusTone.info),
        Wrap(spacing: Space.s, runSpacing: Space.s, children: [
          figure(s.collectionsWord, data.collected),
          figure(s.expensesWord, data.expenses),
          figure(s.creditSales, data.creditSales),
          figure(s.expectedCash, data.expectedCash),
        ]),
        const SizedBox(height: Space.m),
        for (final line in data.lines) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Space.m),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text([line.name, if (line.batchNo != '-') '\u2066${line.batchNo}\u2069'].join(' · '), style: theme.textTheme.titleMedium),
                Text([
                  '${s.openingQty} ${line.opening}',
                  '${s.receivedQty} ${line.received}',
                  '${s.soldQty} ${line.sold}',
                  '${s.returnedQty} ${line.customerReturned}',
                  if (line.returnedToWarehouse > 0) '${s.returnedToStock} ${line.returnedToWarehouse}',
                  if (line.recovered > 0) '${s.recoverGoods} ${line.recovered}',
                  if (line.damaged > 0) '${s.conditionDamaged} ${line.damaged}',
                  '${s.expectedQty} ${line.expected}',
                ].join(' · ')),
                const SizedBox(height: Space.m),
                SizedBox(
                  width: 220,
                  child: TextField(
                    key: ValueKey('count-${line.batchId}'),
                    controller: _counts.putIfAbsent(line.batchId, TextEditingController.new),
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: s.countedQty),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(height: Space.s),
                if (_counted(line.batchId) case final int counted when counted != line.expected)
                  _explain(s, line.batchId, [
                    if (counted < line.expected) ...[
                      Resolution.chargeRepresentative,
                      Resolution.writeOff,
                      Resolution.carryForward,
                    ],
                    Resolution.corrected,
                  ]),
              ]),
            ),
          ),
        ],
        SizedBox(
          width: 260,
          child: TextField(
            key: const ValueKey('cash'),
            controller: _cash,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: s.actualCash),
            onChanged: (_) => setState(() {}),
          ),
        ),
        if (difference != null && difference != 0) ...[
          const SizedBox(height: Space.s),
          Text('${s.cashDifference}: ${money(difference)}'),
          const SizedBox(height: Space.m),
          _explain(s, Settlements.cashKey, [
            if (difference < 0) ...[
              Resolution.chargeRepresentative,
              Resolution.writeOff,
              Resolution.carryForward,
            ],
            Resolution.corrected,
          ]),
        ],
        const SizedBox(height: Space.m),
        field(_note, s.note),
        ErrorText(_error),
        const SizedBox(height: Space.m),
        FilledButton(onPressed: _busy ? null : () => _settle(data), child: Text(s.settleAndClose)),
      ]),
    );
  }
}
