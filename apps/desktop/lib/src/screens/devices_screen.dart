import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';
import 'package:khazanti_server/khazanti_server.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services.dart';
import '../state.dart';
import 'auth_screens.dart';
import 'common.dart';

class DevicesScreen extends ConsumerStatefulWidget {
  const DevicesScreen({super.key});

  @override
  ConsumerState<DevicesScreen> createState() => _DevicesState();
}

class _DevicesState extends ConsumerState<DevicesScreen> {
  List<RepresentativeAccount>? _representatives;
  List<PairedDevice> _devices = const [];
  // Held so dispose does not have to read providers while unmounting.
  LocalServer? _server;

  Services get _services => ref.read(servicesProvider).requireValue;
  Actor get _actor => ref.read(sessionProvider)!;

  @override
  void initState() {
    super.initState();
    _server = _services.server;
    _server?.onPairingRequest = () => unawaited(_load());
    unawaited(_load());
  }

  @override
  void dispose() {
    _server?.onPairingRequest = null;
    super.dispose();
  }

  Future<void> _load() async {
    final representatives = await _services.accounts.representatives();
    final devices = await _services.devices.all();
    if (!mounted) return;
    setState(() {
      _representatives = representatives;
      _devices = devices;
    });
  }

  Future<void> _add() async {
    await showDialog<void>(context: context, builder: (_) => const _AddRepresentativeDialog());
    await _load();
  }

  Future<void> _terms(RepresentativeAccount account) async {
    final warehouses = await _services.inventory.warehouses();
    if (!mounted) return;
    await showForm(context,
        _TermsDialog(account: account, warehouses: {for (final w in warehouses) w.id: w.name}));
    await _load();
  }

  Future<void> _pair(RepresentativeAccount account) async {
    final server = _services.server;
    final hosts = await Services.localAddresses();
    if (!mounted) return;
    final s = Strings.of(context);
    if (!_services.license.value.allowsWork) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.errLicense)));
      return;
    }
    if (server == null || hosts.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(server == null ? s.serverStopped : s.noNetwork)));
      return;
    }
    final offer = server.createPairingOffer(_actor, account.representative.id, hosts);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${s.pairPhone} · ${account.user.displayName}'),
        content: SizedBox(
          width: 320,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                color: Colors.white,
                padding: const EdgeInsets.all(Space.s),
                child: QrImageView(data: offer.encode(), size: 260)),
            const SizedBox(height: Space.m),
            Text(s.scanThis, textAlign: TextAlign.center),
            const SizedBox(height: Space.s),
            SelectableText('\u2066${shortFingerprint(offer.fingerprint)}\u2069'),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: offer.encode()));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.copied)));
                }
              },
              child: Text(s.copyCode)),
          TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close)),
        ],
      ),
    );
    await _load();
  }

  Future<void> _revoke(String deviceId) async {
    final s = Strings.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(s.revokeConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(s.revoke)),
        ],
      ),
    );
    if (confirmed != true) return;
    await _services.devices.revoke(_actor, deviceId);
    await _load();
  }

  Widget _device(Strings s, PairedDevice d) {
    final status = DeviceStatus.parse(d.device.status);
    final (label, tone) = switch (status) {
      DeviceStatus.pending => (s.statusPending, StatusTone.warning),
      DeviceStatus.active => (s.statusActive, StatusTone.success),
      DeviceStatus.suspended => (s.statusSuspended, StatusTone.warning),
      DeviceStatus.revoked => (s.statusRevoked, StatusTone.danger),
    };
    Future<void> act(Future<void> Function(Actor, String) change) async {
      final messenger = ScaffoldMessenger.of(context);
      try {
        await change(_actor, d.device.id);
      } on LicenseBlocked catch (e) {
        messenger.showSnackBar(SnackBar(content: Text(recordErrorText(s, e))));
      }
      await _load();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: Space.m,
          runSpacing: Space.s,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${d.user.displayName} · \u2066${d.device.deviceCode}\u2069 · ${d.device.name}'),
              StatusBadge(label: label, tone: tone),
            ]),
            Wrap(spacing: Space.s, children: [
              if (status == DeviceStatus.pending)
                FilledButton(onPressed: () => act(_services.devices.confirm), child: Text(s.approve)),
              if (status == DeviceStatus.active)
                OutlinedButton(onPressed: () => act(_services.devices.suspend), child: Text(s.suspend)),
              if (status == DeviceStatus.suspended)
                OutlinedButton(onPressed: () => act(_services.devices.confirm), child: Text(s.reactivate)),
              if (status != DeviceStatus.revoked)
                TextButton(onPressed: () => _revoke(d.device.id), child: Text(s.revoke)),
            ]),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final representatives = _representatives;
    if (representatives == null) return const Center(child: CircularProgressIndicator());
    final title = Theme.of(context).textTheme.titleLarge;
    // Creating a representative creates a user account.
    final mayAdd = ref.watch(sessionProvider)!.role.permissions.any((p) => p.code == 'users.manage');
    return ListView(padding: const EdgeInsets.all(Space.l), children: [
      Row(children: [
        Expanded(child: Text(s.representatives, style: title)),
        if (mayAdd)
          FilledButton.icon(
              onPressed: _add, icon: const Icon(Icons.person_add), label: Text(s.addRepresentative)),
      ]),
      if (representatives.isEmpty) EmptyState(icon: Icons.group_outlined, message: s.noRepresentatives),
      for (final r in representatives)
        ListTile(
          leading: CircleAvatar(child: Text(r.representative.code, style: const TextStyle(fontSize: 11))),
          title: Text(r.user.displayName),
          subtitle: Text('\u2066${r.user.username}\u2069'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (mayAdd) TextButton(onPressed: () => _terms(r), child: Text(s.terms)),
            const SizedBox(width: Space.s),
            OutlinedButton.icon(
                onPressed: () => _pair(r), icon: const Icon(Icons.qr_code), label: Text(s.pairPhone)),
          ]),
        ),
      const Divider(height: Space.xl),
      Row(children: [
        Expanded(child: Text(s.devices, style: title)),
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
      ]),
      if (_devices.isEmpty) EmptyState(icon: Icons.smartphone, message: s.noDevices),
      for (final d in _devices) ...[_device(s, d), const SizedBox(height: Space.s)],
    ]);
  }
}

class _AddRepresentativeDialog extends ConsumerStatefulWidget {
  const _AddRepresentativeDialog();

  @override
  ConsumerState<_AddRepresentativeDialog> createState() => _AddRepresentativeState();
}

class _AddRepresentativeState extends ConsumerState<_AddRepresentativeDialog> {
  final _name = TextEditingController();
  final _code = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _code, _username, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final s = Strings.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(servicesProvider).requireValue.accounts.createRepresentative(
          ref.read(sessionProvider)!,
          username: _username.text,
          displayName: _name.text,
          password: _password.text,
          code: _code.text);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is AccountException && e.error == AccountError.invalidInput
            ? (_name.text.trim().isEmpty || _username.text.trim().isEmpty ? s.requiredFields : s.invalidCode)
            : accountErrorText(s, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    Widget field(TextEditingController c, String label, {bool secret = false}) => Padding(
        padding: const EdgeInsets.only(bottom: Space.m),
        child: TextField(
            controller: c, obscureText: secret, decoration: InputDecoration(labelText: label)));
    return AlertDialog(
      title: Text(s.addRepresentative),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: Space.s),
            field(_name, s.displayName),
            field(_code, s.representativeCode),
            field(_username, s.username),
            field(_password, s.password, secret: true),
            ErrorText(_error),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        FilledButton(onPressed: _busy ? null : _save, child: Text(s.save)),
      ],
    );
  }
}

class _TermsDialog extends ConsumerStatefulWidget {
  const _TermsDialog({required this.account, required this.warehouses});
  final RepresentativeAccount account;
  final Map<String, String> warehouses;

  @override
  ConsumerState<_TermsDialog> createState() => _TermsState();
}

class _TermsState extends ConsumerState<_TermsDialog> {
  late final Representative _old = widget.account.representative;
  late var _warehouse = _old.warehouseId;
  late var _override = _old.mayOverridePrice == 1;
  late var _credit = _old.maySellOnCredit == 1;
  late final _discount = TextEditingController(text: formatHundredths(_old.maxDiscountBp));
  late final _sales =
      TextEditingController(text: _old.salesTarget == null ? '' : formatHundredths(_old.salesTarget!));
  late final _collections =
      TextEditingController(text: _old.collectionTarget == null ? '' : formatHundredths(_old.collectionTarget!));

  @override
  void dispose() {
    for (final c in [_discount, _sales, _collections]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: '${s.terms} · ${widget.account.user.displayName}',
      onSave: () => ref.services.customers.setRepresentativeTerms(ref.actor, _old.id,
          warehouseId: _warehouse,
          maxDiscountBp: amount(_discount) ?? 0,
          mayOverridePrice: _override,
          maySellOnCredit: _credit,
          salesTarget: amount(_sales),
          collectionTarget: amount(_collections)),
      children: [
        Choice<String>(
            label: s.warehouse,
            value: widget.warehouses.containsKey(_warehouse) ? _warehouse : null,
            options: widget.warehouses,
            noneLabel: s.none,
            onChanged: (v) => _warehouse = v),
        field(_discount, s.maxDiscount, number: true),
        SwitchListTile(
            title: Text(s.mayOverride), value: _override, onChanged: (v) => setState(() => _override = v)),
        SwitchListTile(title: Text(s.mayCredit), value: _credit, onChanged: (v) => setState(() => _credit = v)),
        field(_sales, s.salesTarget, number: true),
        field(_collections, s.collectionTarget, number: true),
      ],
    );
  }
}
