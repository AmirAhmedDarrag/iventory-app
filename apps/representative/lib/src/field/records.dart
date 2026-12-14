import 'package:flutter/material.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../rep_controller.dart';
import 'common.dart';
import 'forms.dart';
import 'receipt.dart';

/// Everything done on this phone, and what the warehouse said about it.
class RecordsTab extends StatelessWidget {
  const RecordsTab(this.controller, {super.key});
  final RepController controller;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Live<List<Activity>>(controller, load: controller.field.activity, builder: (context, records) {
      if (records.isEmpty) {
        return EmptyState(icon: Icons.receipt_long_outlined, message: s.noRecords, hint: s.syncLater);
      }
      return Material(
        color: context.k.surface,
        child: ListView.separated(
            itemCount: records.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (_, i) => ActivityTile(controller, records[i])),
      );
    });
  }
}

class ActivityTile extends StatelessWidget {
  const ActivityTile(this.controller, this.activity, {super.key});
  final RepController controller;
  final Activity activity;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final k = context.k;
    final (label, icon) = switch (activity.kind) {
      'invoice' => (s.invoiceWord, Icons.receipt_long_outlined),
      'collection' => (s.collection, Icons.payments_outlined),
      'return' => (s.returnWord, Icons.assignment_return_outlined),
      'settlement' => (s.sendSettlement, Icons.task_alt),
      _ => (s.expenseWord, Icons.local_gas_station_outlined),
    };
    final (state, tone) = switch (activity.state) {
      'received' => (s.received2, StatusTone.info),
      'conflict' => (s.conflictState, StatusTone.danger),
      'approved' => (s.posted, StatusTone.success),
      'rejected' => (s.rejected, StatusTone.danger),
      'clarification' => (s.stateClarification, StatusTone.warning),
      'flagged' => (s.stateFlagged, StatusTone.warning),
      'failed' => (s.failedState, StatusTone.danger),
      _ => (s.pendingSync, StatusTone.neutral),
    };
    final asked = activity.state == 'clarification';
    final open = asked
        ? () async {
            if (await push<Object>(context, ReplyForm(controller, activity)) != null) controller.changed();
          }
        : switch (activity.kind) {
            'invoice' => () => push<void>(context, ReceiptScreen(controller, activity.id)),
            'collection' || 'return' => () => push<void>(context, DocumentScreen(controller, activity)),
            _ => null,
          };
    return InkWell(
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.sm),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.only(top: 2), child: Icon(icon, color: k.muted)),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text([label, if (activity.customer.isNotEmpty) activity.customer].join(' · '),
                  style: context.type.titleSmall),
              Text('${ltr(activity.number)} · ${dateTime(activity.at)}', style: context.type.bodySmall),
              const SizedBox(height: 6),
              StatusBadge(label: state, tone: tone),
              if (asked)
                Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('${s.officeAsks}: ${activity.reason ?? ''} — ${s.replyWord}',
                        style: context.type.bodyMedium!.copyWith(color: k.warn.ink, fontWeight: FontWeight.w600))),
              if (activity.state == 'rejected' && activity.reason != null)
                Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(activity.reason!, style: TextStyle(color: k.bad.ink))),
            ]),
          ),
          const SizedBox(width: Space.sm),
          Text(money(activity.amount), style: context.type.titleMedium),
        ]),
      ),
    );
  }
}
