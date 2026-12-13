import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'other_screens.dart';

/// What representatives have sent. Reading only: deciding on it is the
/// approval step.
class IncomingScreen extends ConsumerStatefulWidget {
  const IncomingScreen({super.key});

  @override
  ConsumerState<IncomingScreen> createState() => _IncomingState();
}

class _IncomingState extends ConsumerState<IncomingScreen> {
  var _round = 0;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    String type(String value) => switch (value) {
          'sales_invoice' => s.invoiceWord,
          'collection' => s.collection,
          'customer_return' => s.returnWord,
          'expense' => s.expenseWord,
          'visit' => s.opVisit,
          'customer_request' => s.opCustomerRequest,
          'load_confirmation' => s.opLoadConfirmation,
          _ => value,
        };
    int? amount(Map<String, Object?> payload) =>
        (payload['total'] ?? payload['amount'] ?? payload['credit_total']) as int?;

    return Loaded<List<IncomingOperation>>(
      key: ValueKey(_round),
      load: () => ref.services.inbox.incoming(),
      builder: (context, operations, _) => ListView(padding: const EdgeInsets.all(Space.l), children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
              onPressed: () => setState(() => _round++),
              icon: const Icon(Icons.refresh),
              label: Text(s.refreshData)),
        ),
        const SizedBox(height: Space.m),
        if (operations.isEmpty) EmptyState(icon: Icons.move_to_inbox_outlined, message: s.noIncoming),
        for (final op in operations)
          Card(
            child: ListTile(
              title: Text([
                type(op.operation.type),
                op.representative,
                if (op.payload['number'] != null) '\u2066${op.payload['number']}\u2069',
                if (op.payload['name'] != null) '${op.payload['name']}',
              ].join(' · ')),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text([
                  formatTime(context, op.operation.receivedAt),
                  '\u2066${op.deviceCode}\u2069',
                  if (op.attachments > 0) '${s.photosArrived}: ${op.attachmentsComplete}/${op.attachments}',
                ].join(' · ')),
                StatusBadge(
                    label: op.operation.state == 'conflict' ? s.conflictState : s.stateReceived,
                    tone: op.operation.state == 'conflict' ? StatusTone.danger : StatusTone.info),
              ]),
              trailing: amount(op.payload) == null
                  ? null
                  : Text(money(amount(op.payload)!), style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
      ]),
    );
  }
}
