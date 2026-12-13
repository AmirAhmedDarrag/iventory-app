import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'incoming_screen.dart';
import 'other_screens.dart';

/// The Approval Center.
class ApprovalsScreen extends ConsumerWidget {
  const ApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return DefaultTabController(
      length: 3,
      child: Column(children: [
        TabBar(tabs: [Tab(text: s.tabPending), Tab(text: s.tabExceptions), Tab(text: s.navIncoming)]),
        const Expanded(child: TabBarView(children: [_Queue(), _Exceptions(), IncomingScreen()])),
      ]),
    );
  }
}

String _warning(Strings s, Warning w) => switch (w) {
      Warning.priceDiffers => s.warnPrice,
      Warning.discountAboveLimit => s.warnDiscount,
      Warning.creditLimitExceeded => s.warnCreditLimit,
      Warning.creditNotAllowed => s.warnCreditNotAllowed,
      Warning.totalsDoNotAdd => s.warnTotals,
      Warning.noAttachment => s.warnNoPhoto,
      Warning.attachmentsMissing => s.warnPhotosMissing,
      Warning.moreThanOwed => s.warnMoreThanOwed,
      Warning.conflict => s.warnConflict,
    };

/// Asks for the reason a decision needs; [onSave] receives it.
Future<bool> askReason(BuildContext context, String title, Future<void> Function(String) onSave) {
  final reason = TextEditingController();
  return showForm(
      context,
      FormDialog(
        title: title,
        onSave: () => onSave(reason.text),
        children: [field(reason, Strings.of(context).reason)],
      ));
}

class _Queue extends ConsumerStatefulWidget {
  const _Queue();

  @override
  ConsumerState<_Queue> createState() => _QueueState();
}

class _QueueState extends ConsumerState<_Queue> {
  var _round = 0;

  /// Condition chosen for a returned line, where it differs from what was declared.
  final _conditions = <String, String>{};
  String? _message;

  Approvals get _approvals => ref.services.approvals;
  void _reload() => setState(() => _round++);

  Future<void> _run(Future<String?> Function() action) async {
    final s = Strings.of(context);
    String? message;
    try {
      message = await action();
    } catch (e, stack) {
      message = recordErrorText(s, e);
      if (message == s.unexpectedError) {
        FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      }
    }
    _message = message;
    if (mounted) _reload();
  }

  Future<void> _decide(String title, Future<void> Function(String) action) async {
    if (await askReason(context, title, action) && mounted) {
      _message = null;
      _reload();
    }
  }

  List<Widget> _details(Strings s, ApprovalItem item) {
    final payload = item.incoming.payload;
    final lines = (payload['items'] as List? ?? const []).whereType<Map<String, Object?>>();
    Text row(String label, Object? value) => Text('$label: $value');
    String cash(Object? value) => value is int ? money(value) : '-';
    return [
      if (item.customer != null) row(s.customerWord, item.customer),
      for (final line in lines)
        Row(children: [
          Expanded(
            child: Text([
              line['product_name_snapshot'] ?? item.productNames[line['product_id']] ?? '',
              '× ${line['unit_qty'] ?? line['base_qty']}',
              if (line['unit_price'] != null) cash(line['unit_price']),
              if ((line['discount'] as int? ?? 0) > 0) '${s.discountWord} ${cash(line['discount'])}',
              if (line['reason'] != null) '${line['reason']}',
            ].join('  ')),
          ),
          Text(cash(line['line_total'] ?? line['credit'])),
          if (line['declared_condition'] != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: Space.m),
              child: DropdownButton<String>(
                value: _conditions[line['id']] ?? line['declared_condition']! as String,
                items: [
                  DropdownMenuItem(value: 'sellable', child: Text(s.conditionSellable)),
                  DropdownMenuItem(value: 'damaged', child: Text(s.conditionDamaged)),
                  DropdownMenuItem(value: 'expired', child: Text(s.conditionExpired)),
                ],
                onChanged: (v) => setState(() => _conditions[line['id']! as String] = v!),
              ),
            ),
        ]),
      if (payload['paid'] != null) row(s.paidNow, cash(payload['paid'])),
      if (payload['method'] != null)
        Text(payload['method'] == 'cash' ? s.methodCash : '${s.methodBank} ${payload['bank_reference'] ?? ''}'),
      for (final key in ['description', 'note', 'phone', 'address'])
        if (payload[key] != null) Text('${payload[key]}'),
      if (item.reason != null) row(s.reason, item.reason),
      if (item.incoming.problem != null) Text('\u2066${item.incoming.problem}\u2069'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Loaded<List<ApprovalItem>>(
      key: ValueKey(_round),
      load: _approvals.queue,
      builder: (context, items, _) => ListView(padding: const EdgeInsets.all(Space.l), children: [
        Row(children: [
          OutlinedButton.icon(
              onPressed: () {
                _message = null;
                _reload();
              },
              icon: const Icon(Icons.refresh),
              label: Text(s.refreshData)),
          const SizedBox(width: Space.m),
          if (_message != null) Flexible(child: StatusBadge(label: _message!, tone: StatusTone.danger)),
        ]),
        const SizedBox(height: Space.m),
        if (items.isEmpty) EmptyState(icon: Icons.fact_check_outlined, message: s.nothingPending),
        for (final item in items) _card(context, s, item),
      ]),
    );
  }

  Widget _card(BuildContext context, Strings s, ApprovalItem item) {
    final op = item.incoming.operation;
    final payload = item.incoming.payload;
    final total = (payload['total'] ?? payload['amount'] ?? payload['credit_total']) as int?;
    final reviewable = op.state == 'received' || op.state == 'under_review';
    final held = op.state == 'flagged' || op.state == 'clarification';
    return Card(
      key: ValueKey(op.opId),
      child: Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(operationTitle(s, item.incoming), style: Theme.of(context).textTheme.titleMedium)),
            if (total != null) Text(money(total), style: Theme.of(context).textTheme.titleLarge),
          ]),
          Text('${formatTime(context, op.deviceCreatedAt)} · \u2066${item.incoming.deviceCode}\u2069'),
          Wrap(spacing: Space.s, runSpacing: Space.xs, children: [
            operationBadge(s, op.state),
            for (final w in item.warnings) StatusBadge(label: _warning(s, w), tone: StatusTone.warning),
          ]),
          ..._details(s, item),
          if (item.incoming.attachments > 0)
            FutureBuilder<List<File>>(
              future: ref.services.inbox.photos(op.opId),
              builder: (context, photos) => Wrap(spacing: Space.s, children: [
                for (final file in photos.data ?? const <File>[])
                  InkWell(
                    onTap: () => showDialog<void>(
                        context: context, builder: (_) => Dialog(child: InteractiveViewer(child: Image.file(file)))),
                    child: Image.file(file,
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined)),
                  ),
              ]),
            ),
          const SizedBox(height: Space.s),
          Wrap(spacing: Space.s, runSpacing: Space.s, children: [
            if (reviewable)
              FilledButton(
                  onPressed: () => _run(() async {
                        await _approvals.approve(ref.actor, op.opId, conditions: _conditions);
                        return null;
                      }),
                  child: Text(s.approve)),
            if (op.state == 'conflict')
              FilledButton(
                  onPressed: () => _run(() async =>
                      await _approvals.retryConflict(ref.actor, op.opId) == null ? null : s.warnConflict),
                  child: Text(s.retryRecord)),
            OutlinedButton(
                onPressed: () => _decide(s.reject, (r) => _approvals.reject(ref.actor, op.opId, r)),
                child: Text(s.reject)),
            if (reviewable) ...[
              TextButton(
                  onPressed: () => _decide(
                      s.askClarification, (r) => _approvals.hold(ref.actor, op.opId, flag: false, reason: r)),
                  child: Text(s.askClarification)),
              TextButton(
                  onPressed: () =>
                      _decide(s.flagIt, (r) => _approvals.hold(ref.actor, op.opId, flag: true, reason: r)),
                  child: Text(s.flagIt)),
            ],
            if (held)
              TextButton(
                  onPressed: () => _run(() async {
                        await _approvals.release(ref.actor, op.opId);
                        return null;
                      }),
                  child: Text(s.backToReview)),
          ]),
        ]),
      ),
    );
  }
}

class _Exceptions extends ConsumerWidget {
  const _Exceptions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return Loaded<List<ExceptionInvoice>>(
      load: ref.services.approvals.exceptions,
      builder: (context, items, reload) => items.isEmpty
          ? EmptyState(icon: Icons.check_circle_outline, message: s.noExceptions)
          : ListView(padding: const EdgeInsets.all(Space.l), children: [
              Text(s.rejectedInvoiceGoods, style: Theme.of(context).textTheme.titleMedium),
              for (final item in items)
                Card(
                  child: ListTile(
                    title: Text(
                        '\u2066${item.invoice.number}\u2069 · ${item.customer} · ${item.representative}'),
                    subtitle: Wrap(spacing: Space.s, children: [
                      for (final (how, label) in [
                        (ExceptionResolution.recover, s.recoverGoods),
                        (ExceptionResolution.chargeRepresentative, s.chargeRep),
                        (ExceptionResolution.writeOff, s.writeOffGoods),
                      ])
                        TextButton(
                            onPressed: () async {
                              if (await askReason(
                                  context,
                                  label,
                                  (r) => ref.services.approvals
                                      .resolveException(ref.actor, item.invoice.id, how, r))) {
                                reload();
                              }
                            },
                            child: Text(label)),
                    ]),
                    trailing: Text(money(item.invoice.total)),
                  ),
                ),
            ]),
    );
  }
}
