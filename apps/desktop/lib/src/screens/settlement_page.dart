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
      _cash.text = formatHundredths(sent.cash);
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
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
    if (data == null) return DeskPage(title: s.settlement, child: const Waiting());
    final cash = parseHundredths(_cash.text);
    final difference = cash == null ? null : cash - data.expectedCash;

    return DeskPage(
      title: '${s.settlement} · ${data.representative}',
      badge: data.submitted == null ? null : StatusBadge(label: s.fromPhone, tone: StatusTone.info),
      note: code(data.trip.number),
      actions: [
        FilledButton(onPressed: _busy ? null : () => _settle(data), child: Text(s.settleAndClose)),
      ],
      child: SingleChildScrollView(
        padding: pagePadding,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final text in [
            if (data.undecided > 0) s.errDecideFirst,
            if (data.exceptions > 0) s.errExceptionsFirst,
          ]) ...[
            NoticeBar(text, tone: StatusTone.warning),
            const SizedBox(height: Space.m),
          ],
          if (_error != null) ...[ErrorText(_error), const SizedBox(height: Space.m)],
          FigureStrip(figures: [
            Figure(label: s.collectionsWord, value: money(data.collected)),
            Figure(label: s.expensesWord, value: money(data.expenses)),
            Figure(label: s.creditSales, value: money(data.creditSales)),
            Figure(label: s.expectedCash, value: money(data.expectedCash)),
          ]),
          const SizedBox(height: Space.m),
          Panel(
            title: s.cashWord,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Wrap(
                  spacing: Space.l,
                  runSpacing: Space.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 240,
                      child: TextField(
                        key: const ValueKey('cash'),
                        controller: _cash,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(labelText: s.actualCash),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    if (difference != null) _difference(s, '${s.cashDifference}: ${money(difference)}', difference),
                  ]),
              if (difference != null && difference != 0) ...[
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
            ]),
          ),
          const SizedBox(height: Space.m),
          Panel(
            title: s.goodsWord,
            padding: EdgeInsets.zero,
            child: data.lines.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(Space.m),
                    child: Text(s.noCustody, style: TextStyle(color: context.k.muted)))
                : Column(children: [
                    for (final (i, line) in data.lines.indexed) ...[
                      if (i > 0) const Divider(),
                      _line(s, line),
                    ],
                  ]),
          ),
          const SizedBox(height: Space.m),
          field(_note, s.note),
        ]),
      ),
    );
  }

  Widget _difference(Strings s, String text, int difference) => difference == 0
      ? Icon(Icons.check_circle, color: context.k.good.ink, size: IconSize.large)
      : StatusBadge(label: text, tone: difference < 0 ? StatusTone.danger : StatusTone.warning);

  /// What happened to one product, the count, and the reason for a difference.
  Widget _line(Strings s, SettlementLine line) {
    final counted = _counted(line.batchId);
    return Padding(
      padding: const EdgeInsets.all(Space.m),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text([line.name, if (line.batchNo != '-') code(line.batchNo)].join(' · '),
                  style: context.type.titleSmall),
              const SizedBox(height: Space.xs),
              Wrap(spacing: Space.m, runSpacing: 2, children: [
                for (final (label, value) in [
                  (s.openingQty, line.opening),
                  (s.receivedQty, line.received),
                  (s.soldQty, line.sold),
                  (s.returnedQty, line.customerReturned),
                  (s.returnedToStock, line.returnedToWarehouse),
                  (s.recoverGoods, line.recovered),
                  (s.conditionDamaged, line.damaged),
                ])
                  if (value != 0)
                    Text('$label $value', style: context.type.bodySmall),
              ]),
            ]),
          ),
          const SizedBox(width: Space.m),
          Figure(label: s.expectedQty, value: '${line.expected}'),
          const SizedBox(width: Space.l),
          SizedBox(
            width: 140,
            child: TextField(
              key: ValueKey('count-${line.batchId}'),
              controller: _counts.putIfAbsent(line.batchId, TextEditingController.new),
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: s.countedQty),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: Space.sm),
          SizedBox(
            width: 64,
            child: counted == null
                ? null
                : Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: _difference(s, code(counted - line.expected), counted - line.expected)),
          ),
        ]),
        if (counted != null && counted != line.expected) ...[
          const SizedBox(height: Space.sm),
          _explain(s, line.batchId, [
            if (counted < line.expected) ...[
              Resolution.chargeRepresentative,
              Resolution.writeOff,
              Resolution.carryForward,
            ],
            Resolution.corrected,
          ]),
        ],
      ]),
    );
  }
}
