import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_license_format/khazanti_license_format.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'common.dart';
import 'other_screens.dart';

String licenseStateText(Strings s, LicenseStatus status) => switch (status.state) {
      LicenseState.unlicensed => s.licNone,
      LicenseState.notStarted => s.licNotStarted,
      LicenseState.valid => s.licValid,
      LicenseState.expiringSoon => '${s.licExpiring} ${status.daysLeft}',
      LicenseState.grace => s.licGrace,
      LicenseState.expired => s.licExpired,
      LicenseState.revoked => s.licRevoked,
      LicenseState.otherComputer => s.licOtherComputer,
    };

String _rejection(Strings s, LicenseRejection reason) => switch (reason) {
      LicenseRejection.malformed => s.licBadFile,
      LicenseRejection.badSignature || LicenseRejection.unknownKey => s.licBadSignature,
      LicenseRejection.oldSequence => s.licOld,
      _ => s.licNotForHere,
    };

StatusTone licenseTone(LicenseState state) => switch (state) {
      LicenseState.valid => StatusTone.success,
      LicenseState.expiringSoon || LicenseState.grace => StatusTone.warning,
      _ => StatusTone.danger,
    };

class LicenseScreen extends ConsumerStatefulWidget {
  const LicenseScreen({super.key});

  @override
  ConsumerState<LicenseScreen> createState() => _LicenseState();
}

class _LicenseState extends ConsumerState<LicenseScreen> {
  final _business = TextEditingController();
  final _code = TextEditingController();
  String? _request;

  @override
  void initState() {
    super.initState();
    ref.services.settings.read(AppSettings.businessNameKey).then((name) {
      if (mounted && name != null) _business.text = name;
    });
  }

  @override
  void dispose() {
    _business.dispose();
    _code.dispose();
    super.dispose();
  }

  /// A bar at the bottom, so the answer is seen wherever the page is scrolled.
  void _say(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _createRequest() async {
    final name = _business.text.trim();
    if (name.isEmpty) return _say(Strings.of(context).errRequired);
    await ref.services.settings.write(AppSettings.businessNameKey, name);
    final request = await ref.services.licensing.createRequest(name);
    if (mounted) setState(() => _request = request);
  }

  Future<void> _saveRequest() async {
    final s = Strings.of(context);
    final place = await getSaveLocation(suggestedName: 'khazanti-request.kzreq');
    if (place == null) return;
    try {
      await File(place.path).writeAsString(_request!, flush: true);
      _say(s.saved);
    } on FileSystemException catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      _say(s.unexpectedError);
    }
  }

  Future<void> _openFile() async {
    final file = await openFile();
    if (file == null) return;
    // A licence is a few hundred characters; anything large is the wrong file.
    if (await file.length() > 64 * 1024) {
      if (mounted) _say(Strings.of(context).licBadFile);
      return;
    }
    _code.text = await file.readAsString();
    await _import();
  }

  Future<void> _import() async {
    final s = Strings.of(context);
    try {
      await ref.services.licensing.import(_code.text);
    } on LicenseException catch (e) {
      return _say(_rejection(s, e.reason));
    }
    await ref.services.refreshLicense();
    _code.clear();
    _say(s.licImported);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final mayChange = ref.may(Permission.settingsManage);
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
          return ListView(key: const ValueKey('license-page'), padding: pagePadding, children: [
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
                for (final (shown, text, tone) in [
                  (status.clockBehind, s.licClock, StatusTone.danger),
                  (!status.allowsWork, s.licBlockedHint, StatusTone.warning),
                  (ref.services.licensing.trustedKeys.isEmpty, s.licNoKey, StatusTone.warning),
                ])
                  if (shown)
                    Padding(padding: const EdgeInsets.only(top: Space.s), child: NoticeBar(text, tone: tone)),
              ]),
            )),
            if (mayChange) ...[
              narrow(Panel(
                title: s.licRequestTitle,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: field(_business, s.licBusinessName)),
                    const SizedBox(width: Space.sm),
                    OutlinedButton(onPressed: _createRequest, child: Text(s.licCreateRequest)),
                  ]),
                  if (_request != null) ...[
                    const SizedBox(height: Space.m),
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        color: Palette.paper,
                        padding: const EdgeInsets.all(Space.s),
                        child: QrImageView(data: _request!, size: 220),
                      ),
                      const SizedBox(width: Space.m),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          SelectableText(_request!,
                              key: const ValueKey('license-request'),
                              maxLines: 8,
                              style: context.type.bodySmall,
                              textDirection: TextDirection.ltr),
                          const SizedBox(height: Space.s),
                          TextButton.icon(
                              onPressed: _saveRequest,
                              icon: const Icon(Icons.save_outlined),
                              label: Text(s.licSaveRequest)),
                        ]),
                      ),
                    ]),
                  ],
                ]),
              )),
              narrow(Panel(
                title: s.licImportTitle,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  TextField(
                      key: const ValueKey('license-code'),
                      controller: _code,
                      maxLines: 3,
                      textDirection: TextDirection.ltr,
                      decoration: InputDecoration(labelText: s.licPaste, alignLabelWithHint: true)),
                  const SizedBox(height: Space.sm),
                  Wrap(spacing: Space.s, children: [
                    FilledButton(onPressed: _import, child: Text(s.licImport)),
                    OutlinedButton.icon(
                        onPressed: _openFile, icon: const Icon(Icons.folder_open), label: Text(s.licOpenFile)),
                  ]),
                ]),
              )),
            ],
          ]);
        },
      ),
    );
  }
}
