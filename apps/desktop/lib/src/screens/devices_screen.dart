import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_server/khazanti_server.dart';

import '../services.dart';
import '../state.dart';
import 'common.dart';
import 'excel_screen.dart';
import 'other_screens.dart';
import 'pair_dialog.dart';
import 'users_screen.dart' show ResetPasswordDialog;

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
    await pairPhone(context, ref, account.user, representative: account.representative);
    await _load();
  }

  Future<void> _revoke(String deviceId) async {
    final s = Strings.of(context);
    if (!await confirm(context, title: s.revoke, body: s.revokeConfirm, action: s.revoke)) return;
    if (!mounted) return;
    await attempt(context, () => _services.devices.revoke(_actor, deviceId));
    await _load();
  }

  Future<void> _act(Future<void> Function(Actor, String) change, String deviceId) async {
    await attempt(context, () => change(_actor, deviceId));
    await _load();
  }

  Future<void> _password(User user) async {
    final s = Strings.of(context);
    if (await showForm(context, ResetPasswordDialog(user)) && mounted) say(context, s.passwordChanged);
  }

  Future<void> _rename(User user) async {
    final name = TextEditingController(text: user.displayName);
    final s = Strings.of(context);
    final done = await showForm(
        context,
        FormDialog(
          title: '${s.editName} · ${user.username}',
          onSave: () => _services.accounts.rename(_actor, user.id, name.text),
          children: [field(name, s.displayName, autofocus: true)],
        ));
    name.dispose();
    if (done) await _load();
  }

  Future<void> _setActive(User user, {required bool active}) async {
    await attempt(context, () => _services.accounts.setActive(_actor, user.id, active: active));
    await _load();
  }

  Future<void> _removeUser(User user) async {
    final s = Strings.of(context);
    await removeItem(context, user.displayName, () => _services.accounts.remove(_actor, user.id),
        body: s.deleteUserConfirm, kept: s.suspendedInstead);
    await _load();
  }

  static Widget _status(Strings s, DeviceStatus status) {
    final (label, tone) = switch (status) {
      DeviceStatus.pending => (s.statusPending, StatusTone.warning),
      DeviceStatus.active => (s.statusActive, StatusTone.success),
      DeviceStatus.suspended => (s.statusSuspended, StatusTone.warning),
      DeviceStatus.revoked => (s.statusRevoked, StatusTone.danger),
    };
    return StatusBadge(label: label, tone: tone);
  }

  Widget _answers(Strings s, PairedDevice d) {
    final status = DeviceStatus.parse(d.device.status);
    final devices = _services.devices;
    return Wrap(spacing: Space.xs, crossAxisAlignment: WrapCrossAlignment.center, children: [
      if (status == DeviceStatus.pending)
        FilledButton(onPressed: () => _act(devices.confirm, d.device.id), child: Text(s.approve)),
      if (status == DeviceStatus.active)
        TextButton(onPressed: () => _act(devices.suspend, d.device.id), child: Text(s.suspend)),
      if (status == DeviceStatus.suspended)
        OutlinedButton(onPressed: () => _act(devices.confirm, d.device.id), child: Text(s.reactivate)),
      if (status != DeviceStatus.revoked)
        TextButton(
            style: TextButton.styleFrom(foregroundColor: context.k.bad.ink),
            onPressed: () => _revoke(d.device.id),
            child: Text(s.revoke)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final representatives = _representatives;
    // Creating a representative creates a user account.
    final mayAdd = ref.enters && ref.may(Permission.usersManage);
    return DeskPage(
      title: s.navDevices,
      actions: [
        const ExcelButton({ExcelSheet.representatives}),
        if (mayAdd)
          FilledButton.icon(onPressed: _add, icon: const Icon(Icons.add), label: Text(s.addRepresentative)),
      ],
      child: representatives == null
          ? const Waiting()
          : SingleChildScrollView(
              padding: pagePadding(context),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Panel(
                  title: s.representatives,
                  padding: EdgeInsets.zero,
                  child: LedgerTable<RepresentativeAccount>(
                    shrink: true,
                    framed: false,
                    rows: representatives,
                    empty: EmptyState(
                        icon: Icons.group_outlined, message: s.noRepresentatives, hint: s.noRepresentativesHint),
                    columns: [
                      Col(
                          s.name,
                          (context, r) => Row(children: [
                                Flexible(
                                    child: Text(r.user.displayName,
                                        style: const TextStyle(fontWeight: FontWeight.w500))),
                                if (r.user.isActive == 0) ...[
                                  const SizedBox(width: Space.s),
                                  StatusBadge(label: s.statusSuspended, tone: StatusTone.warning),
                                ],
                              ]),
                          width: 160,
                          flex: 3,
                          sortBy: (r) => r.user.displayName),
                      Col.text(s.representativeCode, (r) => code(r.representative.code), width: 120),
                      Col.text(s.username, (r) => code(r.user.username), width: 130, flex: 2, muted: true),
                      Col(
                          '',
                          (context, r) => Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                                if (mayAdd) ...[
                                  TextButton(onPressed: () => _password(r.user), child: Text(s.newPassword)),
                                  TextButton(onPressed: () => _terms(r), child: Text(s.terms)),
                                ],
                                // Phones are paired with the computer they will reach.
                                if (ref.enters)
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(start: Space.xs),
                                    child: OutlinedButton.icon(
                                        onPressed: () => _pair(r),
                                        icon: const Icon(Icons.qr_code),
                                        label: Text(s.pairPhone)),
                                  ),
                                if (mayAdd)
                                  PopupMenuButton<String>(
                                      tooltip: s.more,
                                      onSelected: (action) => switch (action) {
                                            'rename' => _rename(r.user),
                                            'delete' => _removeUser(r.user),
                                            _ => _setActive(r.user, active: r.user.isActive == 0),
                                          },
                                      itemBuilder: (context) => [
                                            PopupMenuItem(value: 'rename', child: Text(s.editName)),
                                            PopupMenuItem(
                                                value: 'active',
                                                child: Text(r.user.isActive == 1 ? s.suspend : s.reactivate)),
                                            PopupMenuItem(value: 'delete', child: Text(s.deleteWord)),
                                          ]),
                              ]),
                          width: 490,
                          flex: 0,
                          numeric: true),
                    ],
                  ),
                ),
                const SizedBox(height: Space.m),
                Panel(
                  title: s.devices,
                  trailing: !ref.enters ? null :
                      IconButton(tooltip: s.reload, onPressed: _load, icon: const Icon(Icons.refresh)),
                  padding: EdgeInsets.zero,
                  child: LedgerTable<PairedDevice>(
                    shrink: true,
                    framed: false,
                    rows: _devices,
                    empty: EmptyState(icon: Icons.smartphone, message: s.noDevices, hint: ref.enters ? s.noDevicesHint : null),
                    columns: [
                      Col(
                          s.phoneOwner,
                          (context, d) => Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(d.user.displayName, style: const TextStyle(fontWeight: FontWeight.w500)),
                                    Text(d.representative == null ? s.officeUser : s.representative,
                                        style: context.type.bodySmall),
                                  ]),
                          width: 160,
                          flex: 2),
                      Col.text(s.deviceCode, (d) => code(d.device.deviceCode), width: 110),
                      Col.text(s.deviceModel, (d) => d.device.name, width: 120, flex: 2, muted: true),
                      Col(s.condition, (_, d) => _status(s, DeviceStatus.parse(d.device.status)), width: 130),
                      if (ref.enters) Col('', (_, d) => _answers(s, d), width: 240, flex: 0, numeric: true),
                    ],
                  ),
                ),
                if (ref.enters) ...[
                  const SizedBox(height: Space.m),
                  Panel(title: s.networkWord, child: const ServerDetails()),
                ],
              ]),
            ),
    );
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
            : recordErrorText(s, e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    Widget gap(Widget child) => Padding(padding: const EdgeInsets.only(bottom: Space.m), child: child);
    return AppDialog(
      title: Text(s.addRepresentative),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: Space.s),
            gap(field(_name, s.displayName, autofocus: true)),
            gap(field(_code, s.representativeCode)),
            gap(field(_username, s.username)),
            gap(PasswordField(
                controller: _password,
                label: s.password,
                showTooltip: s.showPassword,
                hideTooltip: s.hidePassword)),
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
          maySellOnCredit: true,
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
        field(_sales, s.salesTarget, number: true),
        field(_collections, s.collectionTarget, number: true),
      ],
    );
  }
}
