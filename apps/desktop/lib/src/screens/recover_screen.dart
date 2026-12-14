import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_license_format/khazanti_license_format.dart';

import 'common.dart';
import 'language_button.dart';
import 'license_screen.dart';

/// For an owner who forgot the username or the password: a code goes to the
/// product owner, whose signed answer allows a new password. Closes with the
/// username to sign in with.
class RecoverScreen extends ConsumerStatefulWidget {
  const RecoverScreen({super.key});

  @override
  ConsumerState<RecoverScreen> createState() => _RecoverState();
}

class _RecoverState extends ConsumerState<RecoverScreen> {
  final _password = TextEditingController();
  String? _answer, _error;
  List<User> _owners = const [];
  User? _user;
  var _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<String?> _check(String text) async {
    final s = Strings.of(context);
    try {
      final owners = await ref.services.recovery.check(text);
      if (mounted) {
        setState(() {
          _answer = text;
          _owners = owners;
          _user = owners.firstOrNull;
        });
      }
      return null;
    } on LicenseException catch (e) {
      return switch (e.reason) {
        LicenseRejection.oldSequence => s.forgotOld,
        LicenseRejection.wrongDevice => s.forgotOtherComputer,
        LicenseRejection.badSignature || LicenseRejection.unknownKey => s.licBadSignature,
        _ => s.forgotBad,
      };
    } on DeviceFingerprintException {
      return s.licNoDeviceCode;
    }
  }

  Future<void> _save() async {
    final user = _user;
    if (_busy || user == null) return;
    final s = Strings.of(context);
    if (_password.text.length < minPasswordLength) return setState(() => _error = s.passwordTooShort);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.services.recovery.finish(_answer!, user.id, _password.text);
      if (!mounted) return;
      say(context, s.forgotDone);
      Navigator.pop(context, user.username);
    } catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      if (mounted) setState(() => _error = s.unexpectedError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormPage(
      title: _answer == null ? s.forgotTitle : s.forgotNew,
      lead: _answer == null ? s.forgotLead : null,
      tagline: s.tagline,
      actions: const [AppearanceButton(), LanguageButton()],
      children: _answer == null
          ? [
              NumberedStep(1, s.forgotStepCode, s.forgotStepCodeHint),
              const DeviceCodeBox(reset: true),
              NumberedStep(2, s.forgotStepAnswer, s.forgotStepAnswerHint),
              SignedInput(
                  fileLabel: s.forgotOpenFile,
                  pasteLabel: s.forgotPaste,
                  useLabel: s.forgotUse,
                  emptyError: s.forgotPasteFirst,
                  badFile: s.forgotBad,
                  onText: _check),
              NoticeBar(s.forgotStaff),
            ]
          : [
              RadioGroup<User>(
                groupValue: _user,
                onChanged: (user) => setState(() => _user = user),
                child: Column(children: [
                  for (final user in _owners)
                    _owners.length == 1
                        ? FactRow(s.username, user.username, last: true)
                        : RadioListTile<User>(
                            contentPadding: EdgeInsets.zero,
                            value: user,
                            title: Text(user.username),
                            subtitle: Text(user.displayName)),
                ]),
              ),
              PasswordField(
                  controller: _password,
                  label: s.newPassword,
                  showTooltip: s.showPassword,
                  hideTooltip: s.hidePassword,
                  onSubmitted: (_) => _save()),
              ErrorText(_error),
              FilledButton(onPressed: _busy ? null : _save, child: Text(s.forgotSave)),
            ],
    );
  }
}
