import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'entry_card.dart';
import 'incoming_screen.dart';
import 'other_screens.dart';
import 'settlement_page.dart';
import 'stock_screen.dart' show bucketText;

/// The Approval Center.
class ApprovalsScreen extends StatelessWidget {
  const ApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return TabbedPage(title: s.navApprovals, tabs: [
      (s.tabPending, const _Queue()),
      (s.tabExceptions, const _Exceptions()),
      (s.navIncoming, const IncomingScreen()),
    ]);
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
      Warning.differsFromPrepared => s.warnPrepared,
      Warning.conflict => s.warnConflict,
    };

/// Asks for the reason a decision needs; [onSave] receives it.
Future<bool> askReason(BuildContext context, String title, Future<void> Function(String) onSave,
    {String? hint}) {
  final reason = TextEditingController();
  return showForm(
      context,
      FormDialog(
        title: title,
        onSave: () => onSave(reason.text),
        children: [
          if (hint != null) Text(hint, style: TextStyle(color: context.k.muted)),
          field(reason, Strings.of(context).reason),
        ],
      ));
}

typedef _Count = ({StockCount count, String warehouse, List<CountLine> lines});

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
  Entering get _entering => ref.services.entering;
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

  String _past(Strings s, ({String action, String reason}) entry) {
    final label = switch (entry.action) {
      'request_clarification' => s.askedWord,
      'clarify' => s.answeredWord,
      'flag' => s.flagIt,
      'reject' => s.reject,
      _ => s.reason,
    };
    return '$label: ${entry.reason}';
  }

  List<Widget> _details(Strings s, ApprovalItem item) {
    final payload = item.incoming.payload;
    final lines = (payload['items'] as List? ?? const []).whereType<Map<String, Object?>>();
    String cash(Object? value) => value is int ? money(value) : '—';
    final facts = <(String, String)>[
      if (item.trip != null) (s.tripWord, code(item.trip!)),
      if (item.customer != null) (s.customerWord, item.customer!),
      if (item.related.isNotEmpty) (s.relatedOps, code(item.related.join('  '))),
      if (payload['actualCash'] != null) (s.cashToHandOver, cash(payload['actualCash'])),
      if (payload['method'] != null)
        (
          s.method,
          payload['method'] == 'cash' ? s.methodCash : '${s.methodBank} ${code(payload['bank_reference'] ?? '')}'
        ),
      if (payload['phone'] != null) (s.phone, code(payload['phone']!)),
      if (payload['address'] != null) (s.address, '${payload['address']}'),
      if (payload['description'] != null) (s.description, '${payload['description']}'),
      if (payload['note'] != null) (s.note, '${payload['note']}'),
      if (payload['paid'] != null) (s.paidNow, cash(payload['paid'])),
    ];
    Widget line(Widget text, List<Widget> end) => Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.k.rule))),
          child: Row(children: [Expanded(child: text), ...end]),
        );
    return [
      if (facts.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.s),
          child: Wrap(spacing: Space.l, runSpacing: Space.xs, children: [
            for (final (label, value) in facts)
              Text.rich(TextSpan(children: [
                TextSpan(text: '$label  ', style: TextStyle(color: context.k.muted)),
                TextSpan(text: value, style: const TextStyle(fontWeight: FontWeight.w500)),
              ])),
          ]),
        ),
      PlaceLine(item.incoming),
      for (final l in lines.where((l) => l['qty'] != null))
        line(Text(item.productNames[l['product_id']] ?? ''), [Text('× ${l['qty']}')]),
      for (final l in lines.where((l) => l['qty'] == null))
        line(
            Text([
              l['product_name_snapshot'] ?? item.productNames[l['product_id']] ?? '',
              '× ${l['unit_qty'] ?? l['base_qty']}',
              if (l['unit_price'] != null) cash(l['unit_price']),
              if ((l['discount'] as int? ?? 0) > 0) '${s.discountWord} ${cash(l['discount'])}',
              if (l['reason'] != null) '${l['reason']}',
            ].join('  ')),
            [
              if (l['declared_condition'] != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: Space.m),
                  child: DropdownButton<String>(
                    isDense: true,
                    value: _conditions[l['id']] ?? l['declared_condition']! as String,
                    items: [
                      DropdownMenuItem(value: 'sellable', child: Text(s.conditionSellable)),
                      DropdownMenuItem(value: 'damaged', child: Text(s.conditionDamaged)),
                      DropdownMenuItem(value: 'expired', child: Text(s.conditionExpired)),
                    ],
                    onChanged: (v) => setState(() => _conditions[l['id']! as String] = v!),
                  ),
                ),
              Text(cash(l['line_total'] ?? l['credit']), style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
      for (final entry in item.history)
        Padding(padding: const EdgeInsets.only(top: Space.xs), child: Text(_past(s, entry))),
      if (item.incoming.problem != null)
        Text(code(item.incoming.problem!), style: TextStyle(color: context.k.bad.ink)),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Loaded<(List<ApprovalItem>, List<_Count>, List<PendingAdjustment>, List<EntryToDecide>)>(
      key: ValueKey(_round),
      load: () async => (
        await _approvals.queue(),
        await _waitingCounts(),
        await ref.services.inventory.pendingAdjustments(),
        await _entering.review.queue(),
      ),
      builder: (context, data, _) {
        final waiting = data.$1.length + data.$2.length + data.$3.length + data.$4.length;
        final cards = [
          for (final entry in data.$4) _entryCard(s, entry),
          for (final count in data.$2) _countCard(context, s, count),
          for (final adjustment in data.$3) _adjustmentCard(context, s, adjustment),
          for (final item in data.$1) _card(context, s, item),
        ];
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.m),
            child: Row(children: [
              Expanded(
                  child: _message != null
                      ? ErrorText(_message)
                      : waiting == 0
                          ? const SizedBox.shrink()
                          : Text('${s.tabPending}: $waiting', style: context.type.titleSmall)),
              if (ref.enters) ...[const SizedBox(width: Space.m),
              OutlinedButton.icon(
                  onPressed: () {
                    _message = null;
                    _reload();
                  },
                  icon: const Icon(Icons.refresh),
                  label: Text(s.refreshData)),
              ],
            ]),
          ),
          Expanded(
            child: waiting == 0
                ? EmptyState(icon: Icons.task_alt, message: s.nothingPending, hint: s.nothingPendingHint)
                : ListView.separated(
                    padding: pagePadding(context),
                    itemCount: cards.length,
                    separatorBuilder: (_, __) => const SizedBox(height: Space.sm),
                    itemBuilder: (_, i) => cards[i]),
          ),
        ]);
      },
    );
  }

  Future<List<_Count>> _waitingCounts() async {
    final inventory = ref.services.inventory;
    final warehouses = {for (final w in await inventory.warehouses()) w.id: w.name};
    return [
      for (final count in await inventory.counts())
        if (count.status == 'counted')
          (
            count: count,
            warehouse: warehouses[count.warehouseId] ?? '',
            lines: await inventory.countLines(count.id),
          )
    ];
  }

  Widget _entryCard(Strings s, EntryToDecide item) {
    final id = item.entry.opId, name = EntryCard.nameOf(item);
    return EntryCard(
      item,
      onApprove: () => _run(() async {
        await _entering.approveEntry(ref.actor, id, force: item.conflicts.isNotEmpty, name: name);
        return null;
      }),
      onReject: () => _decide(s.reject, (r) => _entering.rejectEntry(ref.actor, id, r, name: name)),
    );
  }

  Widget _countCard(BuildContext context, Strings s, _Count count) {
    final different = [for (final l in count.lines) if (l.item.countedQty != l.item.expectedQty) l];
    final moved = count.lines.any((l) => l.held != l.item.expectedQty);
    return ApprovalCard(
      title: '${s.stockCountWord} · ${code(count.count.number)} · ${count.warehouse}',
      body: [
        if (moved) ...[NoticeBar(s.goodsMoved, tone: StatusTone.warning), const SizedBox(height: Space.sm)],
        if (different.isNotEmpty)
          LedgerTable<CountLine>(shrink: true, framed: false, rows: different, columns: [
            Col.text(s.product, (l) => l.productName, width: 180, flex: 3),
            Col.text(s.expectedWord, (l) => '${l.item.expectedQty}', width: 90, numeric: true),
            Col.text(s.countedWord, (l) => '${l.item.countedQty}', width: 90, numeric: true),
            Col(
                s.differenceWord,
                (context, l) => StatusBadge(
                    label: code((l.item.countedQty ?? 0) - l.item.expectedQty),
                    tone: (l.item.countedQty ?? 0) < l.item.expectedQty ? StatusTone.danger : StatusTone.warning),
                width: 100,
                numeric: true),
            if (moved) Col.text(s.balanceNow, (l) => '${l.held}', width: 100, numeric: true),
          ]),
      ],
      actions: [
        FilledButton(
            onPressed: () => _run(() async {
                  await _entering.approveCount(ref.actor, count.count.id);
                  return null;
                }),
            child: Text(s.approve)),
        OutlinedButton(
            onPressed: () =>
                _decide(s.reject, (r) => _entering.rejectCount(ref.actor, count.count.id, r)),
            child: Text(s.reject)),
      ],
    );
  }

  Widget _adjustmentCard(BuildContext context, Strings s, PendingAdjustment a) {
    final what = switch (a.kind) {
      'transfer' => s.transferWord,
      'write_off' => s.writeOff,
      _ => s.setAside,
    };
    return ApprovalCard(
      title: '$what · ${code(a.number)}',
      subtitle: [a.warehouse, if (a.target != null) '${s.toWarehouse} ${a.target}'].join(' · '),
      body: [
        Text([
          '${a.product} × ${a.quantity}',
          if (a.toBucket != null) bucketText(s, Bucket.values.byName(a.toBucket!)),
          if (a.reason.isNotEmpty) a.reason,
        ].join(' · ')),
      ],
      actions: [
        FilledButton(
            onPressed: () => _run(() async {
                  await _entering.approveAdjustment(ref.actor, a.id);
                  return null;
                }),
            child: Text(s.approve)),
        OutlinedButton(
            onPressed: () =>
                _decide(s.reject, (r) => _entering.rejectAdjustment(ref.actor, a.id, r)),
            child: Text(s.reject)),
      ],
    );
  }

  Widget _card(BuildContext context, Strings s, ApprovalItem item) {
    final op = item.incoming.operation;
    final total = operationAmount(item.incoming.payload);
    final reviewable = op.state == 'received' || op.state == 'under_review';
    final held = op.state == 'flagged' || op.state == 'clarification';
    return ApprovalCard(
      key: ValueKey(op.opId),
      title: operationTitle(s, item.incoming),
      subtitle: '${formatTime(context, op.deviceCreatedAt)} · ${code(item.incoming.deviceCode)}',
      amount: total,
      badges: [
        operationBadge(s, op.state),
        for (final w in item.warnings) StatusBadge(label: _warning(s, w), tone: StatusTone.warning),
      ],
      body: [
        ..._details(s, item),
        if (item.incoming.attachments > 0 && !ref.enters)
          Padding(
              padding: const EdgeInsets.only(top: Space.s),
              child: Text(s.photosOnComputer, style: context.type.bodySmall))
        else if (item.incoming.attachments > 0)
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: FutureBuilder<List<File>>(
              future: ref.services.inbox.photos(op.opId),
              builder: (context, photos) => Wrap(spacing: Space.s, runSpacing: Space.s, children: [
                for (final file in photos.data ?? const <File>[])
                  ClipRRect(
                    borderRadius: BorderRadius.circular(Radii.small),
                    child: InkWell(
                      onTap: () => showDialog<void>(
                          context: context,
                          builder: (_) => Dialog(child: InteractiveViewer(child: Image.file(file)))),
                      child: Image.file(file,
                          width: 80,
                          height: 80,
                          cacheWidth: 240,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined)),
                    ),
                  ),
              ]),
            ),
          ),
      ],
      actions: [
        if (reviewable && op.type == 'settlement' && ref.may(Permission.financeManage) && op.tripId != null)
          FilledButton(
              onPressed: () async {
                await Navigator.push(
                    context, MaterialPageRoute<bool>(builder: (_) => SettlementPage(tripId: op.tripId!)));
                if (mounted) _reload();
              },
              child: Text(s.openSettlement))
        else if (reviewable && op.type != 'settlement')
          FilledButton(
              onPressed: () => _run(() async {
                    await _entering.approve(ref.actor, op.opId, conditions: _conditions);
                    return null;
                  }),
              child: Text(s.approve)),
        if (op.state == 'conflict')
          FilledButton(
              onPressed: () => _run(() async =>
                  await _entering.retryConflict(ref.actor, op.opId) == null ? null : s.warnConflict),
              child: Text(s.retryRecord)),
        if (held)
          FilledButton(
              onPressed: () => _run(() async {
                    await _entering.release(ref.actor, op.opId);
                    return null;
                  }),
              child: Text(s.backToReview)),
        OutlinedButton(
            onPressed: () => _decide(s.reject, (r) => _entering.reject(ref.actor, op.opId, r)),
            child: Text(s.reject)),
        if (reviewable) ...[
          TextButton(
              onPressed: () =>
                  _decide(s.askClarification, (r) => _entering.hold(ref.actor, op.opId, flag: false, reason: r)),
              child: Text(s.askClarification)),
          TextButton(
              onPressed: () => _decide(s.flagIt, (r) => _entering.hold(ref.actor, op.opId, flag: true, reason: r)),
              child: Text(s.flagIt)),
        ],
      ],
    );
  }
}

/// One thing to decide: what it is, its amount, what is unusual, then the answers.
class ApprovalCard extends StatelessWidget {
  const ApprovalCard(
      {super.key,
      required this.title,
      this.subtitle,
      this.amount,
      this.badges = const [],
      required this.body,
      required this.actions});
  final String title;
  final String? subtitle;
  final int? amount;
  final List<Widget> badges, body, actions;

  @override
  Widget build(BuildContext context) => Card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.all(Space.m),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: context.type.titleMedium),
                    if (subtitle != null) Text(subtitle!, style: context.type.bodySmall),
                  ]),
                ),
                if (amount != null) ...[
                  const SizedBox(width: Space.m),
                  Text(money(amount!), style: context.type.headlineSmall),
                ],
              ]),
              if (badges.isNotEmpty) ...[
                const SizedBox(height: Space.s),
                Wrap(spacing: 6, runSpacing: 6, children: badges),
              ],
              if (body.isNotEmpty) const SizedBox(height: Space.sm),
              ...body,
            ]),
          ),
          if (actions.isNotEmpty) ColoredBox(
            color: context.k.sunken,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
              child: Wrap(spacing: Space.s, runSpacing: Space.s, children: actions),
            ),
          ),
        ]),
      );
}

class _Exceptions extends ConsumerWidget {
  const _Exceptions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return Loaded<List<ExceptionInvoice>>(
      load: ref.services.approvals.exceptions,
      builder: (context, items, reload) => items.isEmpty
          ? EmptyState(icon: Icons.task_alt, message: s.noExceptions)
          : ListView.separated(
              padding: pagePadding(context),
              itemCount: items.length + 1,
              separatorBuilder: (_, __) => const SizedBox(height: Space.sm),
              itemBuilder: (context, i) {
                if (i == 0) return NoticeBar(s.rejectedInvoiceGoods, tone: StatusTone.warning);
                final item = items[i - 1];
                return ApprovalCard(
                  title: '${s.invoiceWord} ${code(item.invoice.number)}',
                  subtitle: '${item.customer} · ${item.representative}',
                  amount: item.invoice.total,
                  body: const [],
                  actions: [
                    for (final (how, label) in [
                      (ExceptionResolution.recover, s.recoverGoods),
                      (ExceptionResolution.chargeRepresentative, s.chargeRep),
                      (ExceptionResolution.writeOff, s.writeOffGoods),
                    ])
                      OutlinedButton(
                          onPressed: () async {
                            if (await askReason(context, label,
                                (r) => ref.services.entering.resolveException(ref.actor, item.invoice.id, how, r))) {
                              reload();
                            }
                          },
                          child: Text(label)),
                  ],
                );
              }),
    );
  }
}
