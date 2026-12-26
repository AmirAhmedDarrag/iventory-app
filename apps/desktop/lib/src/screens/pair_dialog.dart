import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';
import 'package:khazanti_server/khazanti_server.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services.dart';
import 'common.dart';

/// Shows a code for one phone of [user] to scan, a representative's or an office
/// user's, and then the phone that scanned it, to be approved on the spot.
Future<void> pairPhone(BuildContext context, WidgetRef ref, User user, {Representative? representative}) async {
  final services = ref.services, actor = ref.actor, s = Strings.of(context);
  final hosts = await Services.localAddresses();
  if (!context.mounted) return;
  if (!services.license.value.isActive) return say(context, s.errLicense);
  final server = services.server;
  if (server == null) return say(context, s.serverStopped);
  if (hosts.isEmpty) return say(context, s.noNetwork);
  final before = {for (final d in await services.devices.all()) d.device.id};
  if (!context.mounted) return;
  final offer = representative == null
      ? server.createOfficeOffer(actor, user.id, hosts)
      : server.createPairingOffer(actor, representative.id, hosts);
  await showDialog<void>(
      context: context, builder: (_) => _PairDialog(user: user, offer: offer, server: server, before: before));
}

class _PairDialog extends ConsumerStatefulWidget {
  const _PairDialog({required this.user, required this.offer, required this.server, required this.before});
  final User user;
  final PairingOffer offer;
  final LocalServer server;

  /// The phones there were before the code was shown.
  final Set<String> before;

  @override
  ConsumerState<_PairDialog> createState() => _PairState();
}

class _PairState extends ConsumerState<_PairDialog> {
  late final void Function()? _others = widget.server.onPairingRequest;
  RegisteredDevice? _asking;
  var _done = false;

  @override
  void initState() {
    super.initState();
    widget.server.onPairingRequest = _asked;
  }

  @override
  void dispose() {
    widget.server.onPairingRequest = _others;
    super.dispose();
  }

  Future<void> _asked() async {
    _others?.call();
    final all = await ref.services.devices.all();
    final found = all.where((d) => d.user.id == widget.user.id && !widget.before.contains(d.device.id)).firstOrNull;
    if (mounted && found != null) setState(() => _asking = found.device);
  }

  Future<void> _approve() async {
    if (await attempt(context, () => ref.services.devices.confirm(ref.actor, _asking!.id)) && mounted) {
      setState(() => _done = true);
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.offer.encode()));
    if (mounted) say(context, Strings.of(context).copied);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final offer = widget.offer, asking = _asking;
    return AppDialog(
      title: Text('${s.pairPhone} · ${widget.user.displayName}'),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (asking == null) ...[
              Container(
                  color: Palette.paper,
                  padding: const EdgeInsets.all(Space.s),
                  child: QrImageView(data: offer.encode(), size: 260)),
              const SizedBox(height: Space.m),
              Text(offer.office ? s.scanOffice : s.scanThis, textAlign: TextAlign.center),
              const SizedBox(height: Space.s),
              SelectableText(code(shortFingerprint(offer.fingerprint)), style: context.type.bodySmall),
            ] else ...[
              Icon(_done ? Icons.check_circle_outline : Icons.smartphone,
                  size: 48, color: _done ? context.k.good.ink : context.k.action),
              const SizedBox(height: Space.sm),
              Text(_done ? s.phonePaired(code(widget.user.username)) : s.phoneAsks(code(asking.name)),
                  textAlign: TextAlign.center),
            ],
          ]),
        ),
      ),
      actions: [
        if (asking == null) TextButton(onPressed: _copy, child: Text(s.copyCode)),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close)),
        if (asking != null && !_done) FilledButton(onPressed: _approve, child: Text(s.approve)),
      ],
    );
  }
}
