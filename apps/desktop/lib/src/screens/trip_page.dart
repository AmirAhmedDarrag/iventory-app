import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../phone.dart';
import 'common.dart';
import 'distribution_screen.dart' show tripForm;
import 'office_invoice.dart';
import 'other_screens.dart';
import 'settlement_page.dart';

Widget tripBadge(Strings s, TripStatus status) {
  final (label, tone) = switch (status) {
    TripStatus.planned => (s.tripPlanned, StatusTone.neutral),
    TripStatus.loading => (s.tripLoading, StatusTone.warning),
    TripStatus.inProgress => (s.tripInProgress, StatusTone.info),
    TripStatus.returned => (s.tripReturned, StatusTone.warning),
    TripStatus.closed => (s.tripClosed, StatusTone.success),
    TripStatus.cancelled => (s.tripCancelled, StatusTone.danger),
  };
  return StatusBadge(label: label, tone: tone);
}

typedef _Data = ({
  TripSummary summary,
  List<Customer> customers,
  DispatchOrder? order,
  List<LoadLine> lines,
  List<StockRow> custody,
  List<({String number, StockHandover handover})> handovers,
  List<IncomingOperation> confirmations,
  List<PreparedDetail> invoices,
});

class TripPage extends ConsumerStatefulWidget {
  const TripPage({super.key, required this.tripId});
  final String tripId;

  @override
  ConsumerState<TripPage> createState() => _TripPageState();
}

class _TripPageState extends ConsumerState<TripPage> {
  final _scan = TextEditingController();
  final _scanFocus = FocusNode();
  _Data? _data;
  String? _message;
  var _failed = false;

  Distribution get _distribution => ref.services.distribution;
  Entering get _entering => ref.services.entering;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scan.dispose();
    _scanFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final summary = (await _distribution.trips(id: widget.tripId)).single;
    final order = await _distribution.openOrder(widget.tripId);
    final data = (
      summary: summary,
      customers: await _distribution.tripCustomers(widget.tripId),
      order: order,
      lines: order == null ? <LoadLine>[] : await _distribution.lines(order.id),
      custody: await ref.services.inventory.representativeStock(summary.trip.representativeId),
      handovers: await _distribution.handovers(widget.tripId),
      confirmations: await ref.services.inbox.incoming(type: 'load_confirmation', tripId: widget.tripId),
      invoices: [
        for (final v in await ref.services.officeInvoices.ofTrip(widget.tripId))
          if (v.invoice.status != OfficeInvoices.cancelled) v
      ],
    );
    if (mounted) setState(() => _data = data);
  }

  /// Runs a change, says what happened and shows the new state.
  Future<void> _do(Future<String?> Function() action) async {
    final s = Strings.of(context);
    String? message;
    var failed = false;
    try {
      message = await action();
    } catch (e, stack) {
      failed = true;
      message = recordErrorText(s, e);
      if (message == s.unexpectedError) {
        FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      }
    }
    await _load();
    if (mounted) {
      setState(() {
        _message = message;
        _failed = failed;
      });
    }
  }

  Future<void> _refresh() async {
    _message = null;
    await _load();
  }

  Future<void> _open(Widget dialog) async {
    if (!await showForm(context, dialog)) return;
    // The last scan's message no longer describes what is on screen.
    await _refresh();
  }

  Future<void> _onScan(String code) async {
    _scan.clear();
    // A scanner types the next code straight away.
    _scanFocus.requestFocus();
    if (code.trim().isEmpty) return;
    await _do(() => _entering.scan(ref.actor, tripId: widget.tripId, barcode: code));
  }

  /// A change that answers with nothing but the new state.
  Future<void> _change(Future<void> Function() action) => _do(() async {
        await action();
        return null;
      });

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final data = _data;
    if (data == null) return const DeskPage(title: '', child: Waiting());
    final trip = data.summary.trip;
    final status = TripStatus.parse(trip.status);
    final mayLoad = status == TripStatus.planned || status == TripStatus.loading || status == TripStatus.inProgress;

    final goods = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (mayLoad || data.invoices.isNotEmpty) ...[
        OfficeInvoicesPanel(
            summary: data.summary, customers: data.customers, invoices: data.invoices, open: mayLoad, changed: _refresh),
        const SizedBox(height: Space.m),
      ],
      if (mayLoad) ...[_loadPanel(s, data), const SizedBox(height: Space.m)],
      _custody(s, data, status),
    ]);
    final side = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (data.customers.isNotEmpty)
        Panel(
          title: '${s.visitOrder} (${data.customers.length})',
          child: Column(children: [
            for (final (i, c) in data.customers.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  SizedBox(width: 28, child: Text('${i + 1}', style: context.type.labelMedium)),
                  Expanded(child: Text(c.name)),
                ]),
              ),
          ]),
        ),
      if (data.handovers.isNotEmpty || data.confirmations.isNotEmpty) ...[
        if (data.customers.isNotEmpty) const SizedBox(height: Space.m),
        Panel(
          title: s.tripLog,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final h in data.handovers)
              _Event(
                  icon: Icons.how_to_reg_outlined,
                  title: '${s.handedOver} ${code(h.number)}',
                  details: [
                    formatTime(context, h.handover.handedAt),
                    h.handover.confirmation == Confirmation.paperSignature.code
                        ? s.paperSignature
                        : s.adminOverride,
                    if (h.handover.confirmationNote != null) h.handover.confirmationNote!,
                  ].join(' · ')),
            for (final c in data.confirmations)
              _Event(
                  icon: Icons.phone_iphone,
                  title: '${s.confirmedOnPhone} ${code('${c.payload['number']}')}',
                  details: '${c.payload['note'] ?? ''}'),
          ]),
        ),
      ],
    ]);

    return DeskPage(
      title: data.summary.representative,
      badge: tripBadge(s, status),
      note: [code(trip.number), code(trip.scheduledDate), data.summary.warehouse, if (data.summary.route != null) data.summary.route!].join(' · '),
      actions: [
        if (status == TripStatus.planned && data.order == null)
          TextButton.icon(
              onPressed: () async {
                if (await tripForm(context, ref, trip)) await _refresh();
              },
              icon: const Icon(Icons.edit_outlined),
              label: Text(s.editTrip)),
        if (status == TripStatus.planned || status == TripStatus.loading)
          TextButton(
              onPressed: () async {
                if (await confirm(context,
                    title: s.cancelTrip, body: s.cancelTripConfirm, action: s.confirm)) {
                  await _change(() => _entering.cancelTrip(ref.actor, trip.id));
                }
              },
              child: Text(s.cancelTrip)),
        if (status == TripStatus.inProgress)
          FilledButton(
              onPressed: () => _change(() => _entering.markReturned(ref.actor, trip.id)),
              child: Text(s.markReturned)),
        if (status == TripStatus.returned) ...[
          TextButton(
              onPressed: () => _change(() => _entering.closeTrip(ref.actor, trip.id)),
              child: Text(s.closeTrip)),
          if (ref.may(Permission.financeManage))
            FilledButton(
                onPressed: () async {
                  await Navigator.push(
                      context, MaterialPageRoute<bool>(builder: (_) => SettlementPage(tripId: trip.id)));
                  _message = null;
                  await _load();
                },
                child: Text(s.settlement)),
        ],
      ],
      child: SingleChildScrollView(
        padding: pagePadding(context),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (status != TripStatus.cancelled) ...[_Stages(status), const SizedBox(height: Space.m)],
          if (_message != null) ...[
            NoticeBar(_message!, tone: _failed ? StatusTone.danger : StatusTone.success),
            const SizedBox(height: Space.m),
          ],
          LayoutBuilder(
            builder: (context, box) => box.maxWidth < 820
                ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    goods,
                    const SizedBox(height: Space.m),
                    side,
                  ])
                : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(flex: 5, child: goods),
                    const SizedBox(width: Space.m),
                    Expanded(flex: 2, child: side),
                  ]),
          ),
        ]),
      ),
    );
  }

  Widget _loadPanel(Strings s, _Data data) {
    final order = data.order;
    final trip = data.summary.trip;
    final requested = data.lines.fold(0, (sum, l) => sum + l.requested);
    final loaded = data.lines.fold(0, (sum, l) => sum + l.loaded);
    return Panel(
      title: order == null ? s.loadOrder : '${s.loadOrder} ${code(order.number)}',
      trailing: OutlinedButton.icon(
          onPressed: () => _open(_LoadDialog(tripId: trip.id)),
          icon: const Icon(Icons.add),
          label: Text(s.addToLoad)),
      padding: EdgeInsets.zero,
      child: order == null || data.lines.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(Space.m),
              child: Text(s.noLoad, style: TextStyle(color: context.k.muted)))
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.all(Space.m),
                child: TextField(
                  controller: _scan,
                  focusNode: _scanFocus,
                  // A phone would open its keyboard over the page.
                  autofocus: !onPhone,
                  textDirection: TextDirection.ltr,
                  decoration:
                      InputDecoration(prefixIcon: const Icon(Icons.qr_code_scanner), labelText: s.scanBarcode),
                  onSubmitted: (code) => _onScan(code),
                ),
              ),
              LedgerTable<LoadLine>(
                shrink: true,
                framed: false,
                rows: data.lines,
                columns: [
                  Col.text(s.product, (l) => l.productName, width: 180, flex: 4),
                  Col.text(s.requested, (l) => '${l.requested}', width: 90, numeric: true),
                  Col(
                      s.loaded,
                      (context, l) => Row(mainAxisSize: MainAxisSize.min, children: [
                            if (l.loaded >= l.requested) ...[
                              Icon(Icons.check_circle, size: IconSize.small, color: context.k.good.ink),
                              const SizedBox(width: 6),
                            ],
                            Text('${l.loaded}', style: const TextStyle(fontWeight: FontWeight.w700)),
                          ]),
                      width: 100,
                      numeric: true),
                  Col(
                      '',
                      (context, l) => Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(
                                tooltip: s.setLoaded,
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _open(_LoadedDialog(tripId: trip.id, line: l))),
                            IconButton(
                                tooltip: s.remove,
                                icon: const Icon(Icons.close),
                                onPressed: () => _change(() => _entering.requestLoad(ref.actor,
                                    tripId: trip.id, productId: l.productId, quantity: 0))),
                          ]),
                      width: 120,
                      flex: 0,
                      numeric: true),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(Space.m),
                child: ToolRow(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${s.loadedOf}: ${code('$loaded / $requested')}', style: context.type.labelMedium),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                          value: requested == 0 ? 0 : loaded / requested,
                          color: loaded >= requested ? context.k.good.ink : context.k.action),
                    ]),
                  ),
                  const SizedBox(width: Space.l),
                  OutlinedButton(
                      onPressed: () => _change(() async {
                            for (final line in data.lines) {
                              if (line.loaded == line.requested) continue;
                              await _entering.setLoaded(ref.actor,
                                  tripId: trip.id, productId: line.productId, quantity: line.requested);
                            }
                          }),
                      child: Text(s.loadAll)),
                  const SizedBox(width: Space.s),
                  FilledButton.icon(
                      onPressed: () => _open(_HandoverDialog(
                          tripId: trip.id, short: data.lines.any((l) => l.loaded < l.requested))),
                      icon: const Icon(Icons.how_to_reg_outlined),
                      label: Text(s.handOver)),
                ]),
              ),
            ]),
    );
  }

  Widget _custody(Strings s, _Data data, TripStatus status) => Panel(
        title: s.withRepresentative,
        padding: EdgeInsets.zero,
        child: data.custody.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(Space.m),
                child: Text(s.noCustody, style: TextStyle(color: context.k.muted)))
            : LedgerTable<StockRow>(
                shrink: true,
                framed: false,
                rows: data.custody,
                columns: [
                  Col(
                      s.product,
                      (context, r) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(r.productName),
                            if (r.expiryDate != null)
                              Text(code('${r.batchNo} · ${r.expiryDate}'), style: context.type.bodySmall),
                          ]),
                      width: 200,
                      flex: 4),
                  Col.text(s.quantity, (r) => '${r.quantity}', width: 90, numeric: true),
                  if (status == TripStatus.returned)
                    Col(
                        '',
                        (context, r) => OutlinedButton(
                            onPressed: () => _open(_TakeBackDialog(tripId: data.summary.trip.id, row: r)),
                            child: Text(s.takeBack)),
                        width: 170,
                        flex: 0,
                        numeric: true),
                ],
              ),
      );
}

/// How far the trip has come.
class _Stages extends StatelessWidget {
  const _Stages(this.status);
  final TripStatus status;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final k = context.k;
    const stages = [
      TripStatus.planned,
      TripStatus.loading,
      TripStatus.inProgress,
      TripStatus.returned,
      TripStatus.closed
    ];
    final at = stages.indexOf(status);
    String name(TripStatus stage) => switch (stage) {
          TripStatus.planned => s.tripPlanned,
          TripStatus.loading => s.tripLoading,
          TripStatus.inProgress => s.tripInProgress,
          TripStatus.returned => s.tripReturned,
          _ => s.tripClosed,
        };
    return ExcludeSemantics(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (i, stage) in stages.indexed) ...[
          if (i > 0) const SizedBox(width: Space.xs),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              AnimatedContainer(
                duration: Motion.of(context),
                height: 6,
                decoration: BoxDecoration(
                    color: i < at || status == TripStatus.closed
                        ? k.action
                        : i == at
                            ? Palette.mango
                            : k.rule,
                    borderRadius: BorderRadius.circular(Radii.small / 2)),
              ),
              const SizedBox(height: 6),
              Text(name(stage),
                  style: context.type.labelSmall!.copyWith(
                      color: i == at ? k.text : k.muted, fontWeight: i == at ? FontWeight.w700 : null)),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _Event extends StatelessWidget {
  const _Event({required this.icon, required this.title, required this.details});
  final IconData icon;
  final String title, details;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: IconSize.normal, color: context.k.muted),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: context.type.titleSmall),
              if (details.isNotEmpty) Text(details, style: context.type.bodySmall),
            ]),
          ),
        ]),
      );
}

/// Chooses a product, unit and quantity; the load is kept in base units.
class _LoadDialog extends ConsumerStatefulWidget {
  const _LoadDialog({required this.tripId});
  final String tripId;

  @override
  ConsumerState<_LoadDialog> createState() => _LoadDialogState();
}

class _LoadDialogState extends ConsumerState<_LoadDialog> {
  final _quantity = TextEditingController();
  Map<String, String> _products = {};
  List<ProductUnitDetail> _units = [];
  String? _product, _unit;

  @override
  void initState() {
    super.initState();
    ref.services.catalog.products().then((products) {
      if (!mounted) return;
      setState(() => _products = {
            for (final p in products)
              if (p.status == 'active') p.id: '${p.nameAr} (${p.sku})'
          });
    });
  }

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: s.addToLoad,
      onSave: () async {
        final unit = _units.where((u) => u.unit.id == _unit).firstOrNull;
        final quantity = whole(_quantity);
        if (_product == null || unit == null || quantity == null || quantity < 1) {
          throw const RecordException(RecordError.required);
        }
        await ref.services.entering.requestLoad(ref.actor,
            tripId: widget.tripId, productId: _product!, quantity: toBaseQuantity(quantity, unit.unit.factor));
      },
      children: [
        Choice<String>(
            label: s.product,
            value: _product,
            options: _products,
            onChanged: (id) async {
              final units =
                  id == null ? <ProductUnitDetail>[] : await ref.services.catalog.unitsOf(id);
              if (!mounted) return;
              setState(() {
                _product = id;
                _units = units;
                _unit = units.firstOrNull?.unit.id;
              });
            }),
        Row(children: [
          Expanded(
              child: Choice<String>(
                  label: s.unit,
                  value: _unit,
                  options: {for (final u in _units) u.unit.id: u.kind.nameAr},
                  onChanged: (v) => _unit = v)),
          const SizedBox(width: Space.s),
          Expanded(child: field(_quantity, s.quantity, number: true)),
        ]),
      ],
    );
  }
}

class _LoadedDialog extends ConsumerStatefulWidget {
  const _LoadedDialog({required this.tripId, required this.line});
  final String tripId;
  final LoadLine line;

  @override
  ConsumerState<_LoadedDialog> createState() => _LoadedDialogState();
}

class _LoadedDialogState extends ConsumerState<_LoadedDialog> {
  late final _quantity = TextEditingController(text: '${widget.line.loaded}');

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: '${s.setLoaded} · ${widget.line.productName}',
      onSave: () async {
        final value = whole(_quantity) ?? (throw const RecordException(RecordError.required));
        await ref.services.entering
            .setLoaded(ref.actor, tripId: widget.tripId, productId: widget.line.productId, quantity: value);
      },
      children: [field(_quantity, s.quantityBase, number: true)],
    );
  }
}

class _HandoverDialog extends ConsumerStatefulWidget {
  const _HandoverDialog({required this.tripId, required this.short});
  final String tripId;
  final bool short;

  @override
  ConsumerState<_HandoverDialog> createState() => _HandoverState();
}

class _HandoverState extends ConsumerState<_HandoverDialog> {
  final _note = TextEditingController();
  final _shortage = TextEditingController();
  var _how = Confirmation.paperSignature;

  @override
  void dispose() {
    _note.dispose();
    _shortage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: s.handOver,
      saveLabel: s.confirm,
      onSave: () => ref.services.entering.handOver(ref.actor,
          tripId: widget.tripId, confirmation: _how, note: _note.text, shortageNote: _shortage.text),
      children: [
        Choice<Confirmation>(
            label: s.confirmationMethod,
            value: _how,
            options: {
              Confirmation.paperSignature: s.paperSignature,
              Confirmation.adminOverride: s.adminOverride,
            },
            onChanged: (v) => _how = v ?? _how),
        field(_note, s.confirmationNote),
        if (widget.short) field(_shortage, s.shortageNote),
      ],
    );
  }
}

class _TakeBackDialog extends ConsumerStatefulWidget {
  const _TakeBackDialog({required this.tripId, required this.row});
  final String tripId;
  final StockRow row;

  @override
  ConsumerState<_TakeBackDialog> createState() => _TakeBackState();
}

class _TakeBackState extends ConsumerState<_TakeBackDialog> {
  late final _quantity = TextEditingController(text: '${widget.row.quantity}');

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: '${s.takeBack} · ${widget.row.productName}',
      saveLabel: s.confirm,
      onSave: () => ref.services.entering.takeBack(ref.actor,
          tripId: widget.tripId,
          productId: widget.row.productId,
          batchId: widget.row.batchId,
          quantity: whole(_quantity) ?? 0),
      children: [field(_quantity, s.quantityBase, number: true)],
    );
  }
}
