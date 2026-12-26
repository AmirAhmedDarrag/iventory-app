import 'package:flutter/material.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'approvals_screen.dart' show ApprovalCard;
import 'common.dart';
import 'entries_screen.dart' show entryRefusalText;
import 'other_screens.dart' show formatTime;

/// An entry from somebody's phone, laid out for whoever decides it: a new
/// record or paper with what is in it, or a change with how it was before.
class EntryCard extends StatelessWidget {
  const EntryCard(this.item, {super.key, required this.onApprove, required this.onReject});
  final EntryToDecide item;
  final VoidCallback onApprove, onReject;

  /// Who or what it is about.
  static String? nameOf(EntryToDecide item) {
    final args = item.args;
    for (final key in const ['name', 'id', 'party', 'trip', 'representative', 'warehouse']) {
      final value = args[key];
      if (value is! String) continue;
      final name = key == 'name' ? value : item.names[value];
      if (name != null && name.isNotEmpty) return name;
    }
    return null;
  }

  /// What a new one is told by, in this order. The rest has its own place or
  /// says nothing to anyone.
  static const _told = [
    'party', 'phone', 'phone2', 'address', 'credit_limit', 'representative', 'sku', 'category', 'brand', 'units', //
    'code', 'warehouse', 'to', 'customers', 'date', 'route', 'trip', 'product', 'quantity', 'paid', 'reference',
    'reason', 'note',
  ];
  static const _money = {'amount', 'credit_limit', 'due', 'paid', 'price'};

  String _say(Strings s, String field, Object? value) => switch (value) {
        null || '' || [] => '—',
        final bool yes => yes ? s.yesWord : s.noWord,
        final int n when _money.contains(field) => money(n),
        final int bp when field == 'tax' => code('${bp / 100}%'),
        'active' when field == 'status' => s.activeWord,
        'blocked' when field == 'status' => s.blocked,
        'archived' when field == 'status' => s.archived,
        final String text => item.names[text] ?? (RegExp(r'^[\d+\- :.A-Z]+$').hasMatch(text) ? code(text) : text),
        final List<Object?> list => [for (final x in list) _say(s, field, x)].join('، '),
        {'unit': final String unit} => [
            item.names[unit] ?? '',
            if (value['quantity'] != null) '× ${value['quantity']}',
            if (value['factor'] case final int factor when factor != 1) '($factor)',
            if (value['price'] case final int price) money(price),
            if (value['barcode'] case final String barcode when barcode.isNotEmpty) code(barcode),
          ].join(' '),
        final Map<String, Object?> amounts => [
            for (final MapEntry(key: id, value: n) in amounts.entries) '${item.names[id] ?? ''} × $n'
          ].join('، '),
        _ => code(value),
      };

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context), k = context.k;
    final e = item.entry, args = item.args, was = item.was, clash = item.conflicts.isNotEmpty;
    final refused = e.state == EntryState.refused, name = nameOf(item);
    // A place moves both ways at once, and its numbers tell nobody anything.
    final changed = {...item.conflicts, ...item.changed}.where((f) => f != 'longitude').toList();
    final facts = [
      if (was == null || changed.isEmpty)
        for (final field in _told)
          if (args[field] case final value?
              when value != '' && !(field == 'credit_limit' && value == 0) && _say(s, field, value) != name)
            (field, _say(s, field, value))
          // Nothing said about it is all of it.
          else if (field == 'paid' && args.containsKey('paid'))
            (field, s.inFull),
    ];
    return ApprovalCard(
      key: ValueKey(e.opId),
      title: [s.entryKind(e.type), if (name != null) name].join(' · '),
      subtitle: '${s.whoEntered}: ${item.person} · ${formatTime(context, e.deviceCreatedAt)}',
      amount: item.total,
      badges: [
        clash
            ? StatusBadge(label: s.entryClash, tone: StatusTone.danger)
            : refused
                ? StatusBadge(label: s.couldNotEnter, tone: StatusTone.danger)
                : StatusBadge(label: s.entryHeld, tone: StatusTone.warning),
      ],
      body: [
        if (clash) ...[
          Text(s.clashHint, style: TextStyle(color: k.bad.ink)),
          const SizedBox(height: Space.sm),
        ] else if (refused) ...[
          Text(entryRefusalText(s, e), style: TextStyle(color: k.bad.ink)),
          const SizedBox(height: Space.sm),
        ],
        if (was != null)
          for (final field in changed)
            _Change(
              title: s.entryField(field),
              clash: item.conflicts.contains(field),
              says: [
                (s.wasBefore, _say(s, field, was[field])),
                if (item.conflicts.contains(field)) (s.isNow, _say(s, field, item.now?[field])),
                if (args.containsKey(field)) (s.isWanted, _say(s, field, args[field])),
              ],
            ),
        if (facts.isNotEmpty)
          Wrap(spacing: Space.l, runSpacing: Space.xs, children: [
            for (final (field, value) in facts)
              Text.rich(TextSpan(children: [
                TextSpan(text: '${s.entryField(field)}  ', style: TextStyle(color: k.muted)),
                TextSpan(text: value, style: const TextStyle(fontWeight: FontWeight.w500)),
              ])),
          ]),
        if (item.lines.isNotEmpty) const SizedBox(height: Space.s),
        for (final l in item.lines)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: k.rule))),
            child: Row(children: [
              Expanded(
                  child: Text([
                l.product,
                '× ${l.quantity} ${l.unit}',
                if (l.price case final price?) money(price),
                if (l.discount > 0) '${s.discountWord} ${money(l.discount)}',
              ].join('  '))),
              const SizedBox(width: Space.s),
              Text(money(l.amount), style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ),
      ],
      actions: [
        if (EntryReview.canCarryOut(e)) FilledButton(
            onPressed: onApprove,
            child: Text(clash
                ? s.carryOutAnyway
                : refused
                    ? s.tryAgain
                    : s.approve)),
        OutlinedButton(onPressed: onReject, child: Text(s.reject)),
      ],
    );
  }
}

/// One part of a record: how it was, how it is, and what is asked for.
class _Change extends StatelessWidget {
  const _Change({required this.title, required this.says, required this.clash});
  final String title;
  final List<(String, String)> says;
  final bool clash;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: Space.s),
        padding: const EdgeInsets.all(Space.s),
        decoration: BoxDecoration(
            border: Border.all(color: clash ? context.k.bad.ink : context.k.rule),
            borderRadius: BorderRadius.circular(Radii.small)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: context.type.titleSmall),
          const SizedBox(height: Space.xs),
          Wrap(spacing: Space.l, runSpacing: Space.xs, children: [
            for (final (i, (label, value)) in says.indexed)
              Text.rich(TextSpan(children: [
                TextSpan(text: '$label  ', style: TextStyle(color: context.k.muted)),
                TextSpan(text: value, style: TextStyle(fontWeight: i == says.length - 1 ? FontWeight.w700 : null)),
              ])),
          ]),
        ]),
      );
}
