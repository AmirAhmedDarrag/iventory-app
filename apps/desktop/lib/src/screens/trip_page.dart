import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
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

  Future<bool> _ask(String question) async {
    final s = Strings.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            content: Text(question),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(s.confirm)),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _open(Widget dialog) async {
    if (!await showForm(context, dialog)) return;
    // The last scan's message no longer describes what is on screen.
    _message = null;
    await _load();
  }

  Future<void> _onScan(String orderId, String code) async {
    _scan.clear();
    // A scanner types the next code straight away.
    _scanFocus.requestFocus();
    if (code.trim().isEmpty) return;
    await _do(() => _distribution.scan(ref.actor, orderId: orderId, barcode: code));
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final data = _data;
    if (data == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final trip = data.summary.trip;
    final status = TripStatus.parse(trip.status);
    final mayLoad = status == TripStatus.planned || status == TripStatus.loading || status == TripStatus.inProgress;
    final order = data.order;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text('${data.summary.representative} · \u2066${trip.number}\u2069')),
      body: ListView(padding: const EdgeInsets.all(Space.l), children: [
        Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
          tripBadge(s, status),
          Text(['\u2066${trip.scheduledDate}\u2069', data.summary.warehouse, ?data.summary.route].join(' · ')),
          if (status == TripStatus.planned || status == TripStatus.loading)
            TextButton(
                onPressed: () async {
                  if (await _ask(s.cancelTripConfirm)) {
                    await _do(() async {
                      await _distribution.cancelTrip(ref.actor, trip.id);
                      return null;
                    });
                  }
                },
                child: Text(s.cancelTrip)),
          if (status == TripStatus.inProgress)
            FilledButton(
                onPressed: () => _do(() async {
                      await _distribution.markReturned(ref.actor, trip.id);
                      return null;
                    }),
                child: Text(s.markReturned)),
          if (status == TripStatus.returned) ...[
            if (ref.may(Permission.financeManage))
              FilledButton(
                  onPressed: () async {
                    await Navigator.push(
                        context, MaterialPageRoute<bool>(builder: (_) => SettlementPage(tripId: trip.id)));
                    _message = null;
                    await _load();
                  },
                  child: Text(s.settlement)),
            TextButton(
                onPressed: () => _do(() async {
                      await _distribution.closeTrip(ref.actor, trip.id);
                      return null;
                    }),
                child: Text(s.closeTrip)),
          ],
        ]),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: Space.s),
            child: StatusBadge(label: _message!, tone: _failed ? StatusTone.danger : StatusTone.success),
          ),
        if (data.customers.isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text('${s.visitOrder} (${data.customers.length})'),
            children: [
              for (final (i, c) in data.customers.indexed)
                ListTile(dense: true, title: Text('${i + 1}. ${c.name}')),
            ],
          ),
        const SizedBox(height: Space.m),
        if (mayLoad) ...[
          Wrap(spacing: Space.m, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(order == null ? s.loadOrder : '${s.loadOrder} \u2066${order.number}\u2069',
                style: theme.textTheme.titleLarge),
            OutlinedButton.icon(
                onPressed: () => _open(_LoadDialog(tripId: trip.id)),
                icon: const Icon(Icons.add),
                label: Text(s.addToLoad)),
          ]),
          if (order != null && data.lines.isNotEmpty) ...[
            const SizedBox(height: Space.s),
            TextField(
              controller: _scan,
              focusNode: _scanFocus,
              autofocus: true,
              textDirection: TextDirection.ltr,
              decoration:
                  InputDecoration(prefixIcon: const Icon(Icons.qr_code_scanner), labelText: s.scanBarcode),
              onSubmitted: (code) => _onScan(order.id, code),
            ),
            DataGrid(columns: [
              s.product,
              s.requested,
              s.loaded,
              ''
            ], rows: [
              for (final line in data.lines)
                [
                  Text(line.productName),
                  Text('${line.requested}'),
                  Text('${line.loaded}'),
                  Row(children: [
                    IconButton(
                        tooltip: s.setLoaded,
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _open(_LoadedDialog(orderId: order.id, line: line))),
                    IconButton(
                        tooltip: s.remove,
                        icon: const Icon(Icons.close),
                        onPressed: () => _do(() async {
                              await _distribution.requestLoad(ref.actor,
                                  tripId: trip.id, productId: line.productId, quantity: 0);
                              return null;
                            })),
                  ]),
                ],
            ]),
            const SizedBox(height: Space.s),
            Wrap(spacing: Space.s, runSpacing: Space.s, children: [
              OutlinedButton(
                  onPressed: () => _do(() async {
                        for (final line in data.lines) {
                          await _distribution.load(ref.actor,
                              orderId: order.id, productId: line.productId, quantity: line.requested - line.loaded);
                        }
                        return null;
                      }),
                  child: Text(s.loadAll)),
              FilledButton.icon(
                  onPressed: () => _open(_HandoverDialog(
                      orderId: order.id, short: data.lines.any((l) => l.loaded < l.requested))),
                  icon: const Icon(Icons.how_to_reg),
                  label: Text(s.handOver)),
            ]),
          ],
          const Divider(height: Space.xl),
        ],
        for (final h in data.handovers)
          ListTile(
            dense: true,
            leading: const Icon(Icons.how_to_reg_outlined),
            title: Text('${s.handedOver} \u2066${h.number}\u2069'),
            subtitle: Text([
              formatTime(context, h.handover.handedAt),
              h.handover.confirmation == Confirmation.paperSignature.code ? s.paperSignature : s.adminOverride,
              ?h.handover.confirmationNote,
            ].join(' · ')),
          ),
        for (final c in data.confirmations)
          ListTile(
            dense: true,
            leading: const Icon(Icons.phone_iphone),
            title: Text('${s.confirmedOnPhone} \u2066${c.payload['number']}\u2069'),
            subtitle: c.payload['note'] == null ? null : Text('${c.payload['note']}'),
          ),
        Text(s.withRepresentative, style: theme.textTheme.titleLarge),
        if (data.custody.isEmpty) Padding(padding: const EdgeInsets.all(Space.m), child: Text(s.nothingHere)),
        for (final row in data.custody)
          ListTile(
            title: Text(row.productName),
            subtitle: row.expiryDate == null ? null : Text('\u2066${row.batchNo} · ${row.expiryDate}\u2069'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('${row.quantity}', style: theme.textTheme.titleMedium),
              if (status == TripStatus.returned) ...[
                const SizedBox(width: Space.m),
                OutlinedButton(
                    onPressed: () => _open(_TakeBackDialog(tripId: trip.id, row: row)), child: Text(s.takeBack)),
              ],
            ]),
          ),
      ]),
    );
  }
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
        await ref.services.distribution.requestLoad(ref.actor,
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
  const _LoadedDialog({required this.orderId, required this.line});
  final String orderId;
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
        await ref.services.distribution.load(ref.actor,
            orderId: widget.orderId, productId: widget.line.productId, quantity: value - widget.line.loaded);
      },
      children: [field(_quantity, s.quantityBase, number: true)],
    );
  }
}

class _HandoverDialog extends ConsumerStatefulWidget {
  const _HandoverDialog({required this.orderId, required this.short});
  final String orderId;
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
      onSave: () => ref.services.distribution.handOver(ref.actor,
          orderId: widget.orderId, confirmation: _how, note: _note.text, shortageNote: _shortage.text),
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
      onSave: () => ref.services.distribution.takeBack(ref.actor,
          tripId: widget.tripId,
          productId: widget.row.productId,
          batchId: widget.row.batchId,
          quantity: whole(_quantity) ?? 0),
      children: [field(_quantity, s.quantityBase, number: true)],
    );
  }
}
