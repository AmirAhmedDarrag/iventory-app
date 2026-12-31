import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'other_screens.dart';

/// Everything representatives have sent, decided or not.
Widget operationBadge(Strings s, String state) {
  final (label, tone) = switch (state) {
    'conflict' => (s.conflictState, StatusTone.danger),
    'clarification' => (s.stateClarification, StatusTone.warning),
    'flagged' => (s.stateFlagged, StatusTone.danger),
    'approved' => (s.posted, StatusTone.success),
    'rejected' => (s.rejected, StatusTone.danger),
    _ => (s.stateReceived, StatusTone.info),
  };
  return StatusBadge(label: label, tone: tone);
}

String operationTitle(Strings s, IncomingOperation op) => [
      switch (op.operation.type) {
        'sales_invoice' => s.invoiceWord,
        'collection' => s.collection,
        'customer_return' => s.returnWord,
        'expense' => s.expenseWord,
        'visit' => s.opVisit,
        'customer_request' => s.opCustomerRequest,
        'load_confirmation' => s.opLoadConfirmation,
        'settlement' => s.sendSettlement,
        'clarification_reply' => s.answeredWord,
        final other => other,
      },
      op.representative,
      if (op.payload['number'] != null) '\u2066${op.payload['number']}\u2069',
      if (op.payload['name'] != null) '${op.payload['name']}',
    ].join(' · ');

int? operationAmount(Map<String, Object?> payload) =>
    (payload['total'] ?? payload['amount'] ?? payload['credit_total']) as int?;

/// Where the representative was when they recorded it, and the way to its map.
class PlaceLine extends StatelessWidget {
  const PlaceLine(this.incoming, {super.key});
  final IncomingOperation incoming;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    // An answer to the office is not made anywhere in particular.
    if (incoming.operation.type == 'clarification_reply') return const SizedBox.shrink();
    final place = placeOf(incoming.payload);
    if (place == null) {
      return Padding(
          padding: const EdgeInsets.only(bottom: Space.s),
          child: Text('${s.placeWord}  ${s.placeMissing}', style: TextStyle(color: context.k.muted)));
    }
    final before = (incoming.operation.deviceCreatedAt - place.at) ~/ Duration.millisecondsPerMinute;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.s),
      child: Wrap(spacing: Space.m, runSpacing: Space.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(
            [
              s.placeWord,
              if (place.accuracy > 0) s.placeWithin(place.accuracy.round()),
              if (place.at > 0 && before >= 2) s.placeEarlier(before),
            ].join(' · '),
            style: TextStyle(color: context.k.muted)),
        if (place.mock)
          Tooltip(message: s.placeMockHint, child: StatusBadge(label: s.placeMock, tone: StatusTone.danger)),
        TextButton.icon(
            onPressed: () => openInMap(context, place),
            icon: const Icon(Icons.place_outlined),
            label: Text(s.openInMap)),
      ]),
    );
  }
}

class IncomingScreen extends ConsumerStatefulWidget {
  const IncomingScreen({super.key});

  @override
  ConsumerState<IncomingScreen> createState() => _IncomingState();
}

class _IncomingState extends ConsumerState<IncomingScreen> {
  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Loaded<List<IncomingOperation>>(
      load: () => ref.services.inbox.incoming(),
      builder: (context, operations, reload) => Padding(
        padding: pagePadding(context),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: OutlinedButton.icon(
                onPressed: reload, icon: const Icon(Icons.refresh), label: Text(s.refreshData)),
          ),
          const SizedBox(height: Space.m),
          Expanded(
            child: LedgerTable<IncomingOperation>(
              rows: operations,
              empty: EmptyState(icon: Icons.move_to_inbox_outlined, message: s.noIncoming),
              columns: [
                Col.text(s.auditWhat, (op) => operationTitle(s, op), width: 300, flex: 4),
                Col.text(s.auditWhen, (op) => formatTime(context, op.operation.receivedAt),
                    width: 180, muted: true, sortBy: (op) => op.operation.receivedAt),
                Col.text(s.deviceCode, (op) => code(op.deviceCode), width: 110, muted: true),
                Col(
                    s.placeWord,
                    (context, op) => switch (placeOf(op.payload)) {
                          final place? => IconButton(
                              tooltip: s.openInMap,
                              icon: Icon(Icons.place_outlined, color: place.mock ? context.k.bad.ink : null),
                              onPressed: () => openInMap(context, place)),
                          null => const Text('—'),
                        },
                    width: 80,
                    flex: 0),
                Col.text(s.photos, (op) => op.attachments == 0 ? '—' : '${op.attachmentsComplete}/${op.attachments}',
                    width: 80, flex: 0),
                Col.text(s.amount,
                    (op) => operationAmount(op.payload) == null ? '—' : money(operationAmount(op.payload)!),
                    width: 110, numeric: true),
                Col(s.condition, (_, op) => operationBadge(s, op.operation.state), width: 190),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
