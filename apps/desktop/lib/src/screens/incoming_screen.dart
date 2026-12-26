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
