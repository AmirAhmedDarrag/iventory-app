import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_license_format/khazanti_license_format.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'common.dart';
import 'language_button.dart';
import 'other_screens.dart';

String licenseStateText(Strings s, LicenseStatus status) => switch (status.state) {
      LicenseState.unlicensed => s.licNone,
      LicenseState.notStarted => s.licNotStarted,
      LicenseState.valid => s.licValid,
      LicenseState.expiringSoon => '${s.licExpiring} ${status.daysLeft}',
      LicenseState.expired => s.licExpired,
      LicenseState.revoked => s.licRevoked,
      LicenseState.otherComputer => s.licOtherComputer,
    };

String _rejection(Strings s, LicenseRejection reason) => switch (reason) {
      LicenseRejection.malformed => s.licBadFile,
      LicenseRejection.badSignature || LicenseRejection.unknownKey => s.licBadSignature,
      LicenseRejection.oldSequence => s.licOld,
      LicenseRejection.expired => s.licFileExpired,
      LicenseRejection.wrongDevice => s.licWrongDevice,
      LicenseRejection.wrongProduct || LicenseRejection.unknownLicense => s.licNotForHere,
    };

StatusTone licenseTone(LicenseState state) => switch (state) {
      LicenseState.valid => StatusTone.success,
      LicenseState.expiringSoon => StatusTone.warning,
      _ => StatusTone.danger,
    };

/// Keeps the application shut until a licence for this computer is running, and
/// shuts it again when that licence ends or is revoked.
class LicenseGate extends ConsumerStatefulWidget {
  const LicenseGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<LicenseGate> createState() => _LicenseGateState();
}

class _LicenseGateState extends ConsumerState<LicenseGate> {
  late final ValueNotifier<LicenseStatus> _license = ref.services.license;
  late var _open = _license.value.isActive;

  @override
  void initState() {
    super.initState();
    _license.addListener(_changed);
  }

  @override
  void dispose() {
    _license.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (_open == _license.value.isActive) return;
    // Pages and dialogs open over the first page must not stay reachable.
    if (_open) Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() => _open = _license.value.isActive);
  }

  @override
  Widget build(BuildContext context) => _open ? widget.child : const ActivationPage();
}

class ActivationPage extends ConsumerWidget {
  const ActivationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final services = ref.services;
    return FormPage(
      title: s.licActivateTitle,
      lead: s.licActivateLead,
      tagline: s.tagline,
      actions: const [AppearanceButton(), LanguageButton()],
      children: [
        ValueListenableBuilder<LicenseStatus>(
          valueListenable: services.license,
          builder: (context, status, _) => Column(children: [
            if (status.state != LicenseState.unlicensed)
              NoticeBar('${licenseStateText(s, status)}. ${s.licDataSafe}', tone: StatusTone.danger),
            if (status.clockBehind) ...[
              const SizedBox(height: Space.s),
              NoticeBar(s.licClock, tone: StatusTone.danger),
            ],
          ]),
        ),
        if (services.licensing.trustedKeys.isEmpty)
          NoticeBar(s.licNoKey, tone: StatusTone.danger)
        else ...[
          NumberedStep(1, s.licStepCode, s.licStepCodeHint),
          const DeviceCodeBox(),
          NumberedStep(2, s.licStepFile, s.licStepFileHint),
          const LicenseInput(activating: true),
        ],
      ],
    );
  }
}

class NumberedStep extends StatelessWidget {
  const NumberedStep(this.number, this.title, this.hint, {super.key});
  final int number;
  final String title, hint;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(
            radius: 14,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
            child: Text('$number', style: context.type.labelLarge)),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: context.type.titleMedium),
            Text(hint, style: context.type.bodySmall),
          ]),
        ),
      ]);
}

/// A code to copy or to scan with the product owner's phone: this computer's,
/// or with [reset] the one that asks for a new password.
class DeviceCodeBox extends ConsumerStatefulWidget {
  const DeviceCodeBox({super.key, this.reset = false});
  final bool reset;

  @override
  ConsumerState<DeviceCodeBox> createState() => _DeviceCodeBoxState();
}

class _DeviceCodeBoxState extends ConsumerState<DeviceCodeBox> {
  late final _code = widget.reset ? ref.services.recovery.code() : ref.services.licensing.deviceCode();

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FutureBuilder<String>(
      future: _code,
      builder: (context, read) {
        if (read.hasError) return NoticeBar(s.licNoDeviceCode, tone: StatusTone.danger);
        final value = read.data;
        if (value == null) return const LinearProgressIndicator();
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
              color: Palette.paper,
              padding: const EdgeInsets.all(Space.s),
              child: QrImageView(data: value, size: 112, padding: EdgeInsets.zero)),
          const SizedBox(width: Space.m),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SelectableText(value,
                  key: ValueKey(widget.reset ? 'reset-code' : 'device-code'),
                  textDirection: TextDirection.ltr,
                  style: context.type.titleSmall),
              const SizedBox(height: Space.s),
              OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: value));
                    if (context.mounted) say(context, s.copied);
                  },
                  icon: const Icon(Icons.copy),
                  label: Text(widget.reset ? s.forgotCopy : s.licCopyCode)),
            ]),
          ),
        ]);
      },
    );
  }
}

/// Takes something the product owner signed, as a file or as pasted text.
class SignedInput extends StatefulWidget {
  const SignedInput({
    super.key,
    required this.fileLabel,
    required this.pasteLabel,
    required this.useLabel,
    required this.emptyError,
    required this.badFile,
    required this.onText,
  });
  final String fileLabel, pasteLabel, useLabel, emptyError, badFile;

  /// Uses the text and returns what is wrong with it, or null.
  final Future<String?> Function(String text) onText;

  @override
  State<SignedInput> createState() => _SignedInputState();
}

class _SignedInputState extends State<SignedInput> {
  final _code = TextEditingController();
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _openFile() async {
    final file = await openFile(acceptedTypeGroups: const [
      XTypeGroup(label: 'kzlic', extensions: ['kzlic', 'txt']),
    ]);
    if (file == null) return;
    try {
      // A few hundred characters; anything large is the wrong file.
      if (await file.length() > 64 * 1024) throw const FormatException();
      await _use(await file.readAsString());
    } on Exception {
      // Not text, or it cannot be read.
      if (mounted) setState(() => _error = widget.badFile);
    }
  }

  Future<void> _use(String text) async {
    if (_busy) return;
    if (text.trim().isEmpty) return setState(() => _error = widget.emptyError);
    setState(() {
      _busy = true;
      _error = null;
    });
    String? problem;
    try {
      problem = await widget.onText(text);
      if (problem == null && mounted) _code.clear();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = problem;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_error != null) ...[
        NoticeBar(_error!, tone: StatusTone.danger),
        const SizedBox(height: Space.sm),
      ],
      FilledButton.icon(
          onPressed: _busy ? null : _openFile,
          icon: const Icon(Icons.upload_file),
          label: Text(widget.fileLabel)),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Row(children: [
          const Expanded(child: Divider()),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.sm),
              child: Text(s.licOr, style: context.type.bodySmall)),
          const Expanded(child: Divider()),
        ]),
      ),
      TextField(
          key: const ValueKey('license-code'),
          controller: _code,
          minLines: 2,
          maxLines: 4,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(labelText: widget.pasteLabel, alignLabelWithHint: true)),
      const SizedBox(height: Space.sm),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: OutlinedButton(onPressed: _busy ? null : () => _use(_code.text), child: Text(widget.useLabel)),
      ),
    ]);
  }
}

/// Takes a licence; a renewal and a revocation come the same way.
class LicenseInput extends ConsumerStatefulWidget {
  const LicenseInput({super.key, this.activating = false});

  /// Opens the application afterwards, so success is said before it does.
  final bool activating;

  @override
  ConsumerState<LicenseInput> createState() => _LicenseInputState();
}

class _LicenseInputState extends ConsumerState<LicenseInput> {
  Future<String?> _import(String text) async {
    final s = Strings.of(context);
    final services = ref.services;
    try {
      await services.licensing.import(text);
      final status = await services.licensing.status();
      if (widget.activating && status.isActive && mounted) await _celebrate(status.license!);
      await services.refreshLicense();
      if (!widget.activating && mounted && status.isActive) say(context, s.licImported);
      return null;
    } on LicenseException catch (e) {
      return _rejection(s, e.reason);
    } on DeviceFingerprintException {
      return s.licNoDeviceCode;
    }
  }

  Future<void> _celebrate(License license) => showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          final s = Strings.of(context);
          final end = license.expiresAt;
          return AlertDialog(
            icon: Icon(Icons.verified, color: context.k.good.ink, size: Space.xxl),
            title: Text(s.licDone, textAlign: TextAlign.center),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              FactRow(s.licInName, license.customerName),
              FactRow(s.licEnds, end == null ? s.licNever : formatTime(context, end), last: true),
            ]),
            actions: [
              FilledButton(autofocus: true, onPressed: () => Navigator.pop(context), child: Text(s.licStart)),
            ],
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return SignedInput(
        fileLabel: s.licOpenFile,
        pasteLabel: s.licPaste,
        useLabel: s.licUseCode,
        emptyError: s.licPasteFirst,
        badFile: s.licBadFile,
        onText: _import);
  }
}

/// The running licence: what it allows, a copy to keep, and its renewal.
class LicenseScreen extends ConsumerWidget {
  const LicenseScreen({super.key});

  Future<void> _saveCopy(BuildContext context, WidgetRef ref) async {
    final s = Strings.of(context);
    final text = await ref.services.licensing.licenseText();
    final place = await getSaveLocation(suggestedName: 'khazanti-license.kzlic');
    if (text == null || place == null) return;
    var message = s.saved;
    try {
      await File(place.path).writeAsString(text, flush: true);
    } on FileSystemException catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      message = s.unexpectedError;
    }
    if (context.mounted) say(context, message);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    Widget narrow(Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: Space.m),
        child: Align(
            alignment: AlignmentDirectional.topStart,
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: Sizes.reading), child: child)));
    return DeskPage(
      title: s.navLicense,
      child: ValueListenableBuilder<LicenseStatus>(
        valueListenable: ref.services.license,
        builder: (context, status, _) {
          final license = status.license;
          return ListView(key: const ValueKey('license-page'), padding: pagePadding(context), children: [
            narrow(Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (license != null) ...[
                  Text(license.customerName, style: context.type.titleLarge),
                  const SizedBox(height: Space.xs),
                ],
                StatusBadge(label: licenseStateText(s, status), tone: licenseTone(status.state)),
                if (license != null) ...[
                  const SizedBox(height: Space.s),
                  FactRow(s.licType, s.licenseType(license.type.name)),
                  FactRow(s.licEnds,
                      license.expiresAt == null ? s.licNever : formatTime(context, license.expiresAt!)),
                  FactRow(s.licPhones, '${license.maxRepDevices}', last: true),
                ],
                if (status.clockBehind) ...[
                  const SizedBox(height: Space.s),
                  NoticeBar(s.licClock, tone: StatusTone.danger),
                ],
                const SizedBox(height: Space.m),
                OutlinedButton.icon(
                    onPressed: () => _saveCopy(context, ref),
                    icon: const Icon(Icons.save_outlined),
                    label: Text(s.licSaveCopy)),
                const SizedBox(height: Space.xs),
                Text(s.licSaveCopyHint, style: context.type.bodySmall),
              ]),
            )),
            narrow(Panel(title: s.licDeviceCode, child: const DeviceCodeBox())),
            if (ref.may(Permission.settingsManage))
              narrow(Panel(title: s.licRenewTitle, child: const LicenseInput())),
          ]);
        },
      ),
    );
  }
}
