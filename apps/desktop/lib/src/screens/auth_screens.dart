import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../services.dart';
import '../state.dart';
import 'common.dart';
import 'language_button.dart';
import 'paper_head.dart';
import 'recover_screen.dart';
import 'restore.dart';

const minPassphraseLength = 12;

class FirstRunScreen extends ConsumerStatefulWidget {
  const FirstRunScreen({super.key});

  @override
  ConsumerState<FirstRunScreen> createState() => _FirstRunState();
}

class _FirstRunState extends ConsumerState<FirstRunScreen> {
  final _business = TextEditingController();
  final _line = TextEditingController();
  Uint8List? _logo;
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _passphrase = TextEditingController();
  var _written = false;
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_business, _line, _name, _username, _password, _passphrase]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _create() async {
    final s = Strings.of(context);
    final problem = [_business, _name, _username].any((c) => c.text.trim().isEmpty)
        ? s.requiredFields
        : _password.text.length < minPasswordLength
            ? s.passwordTooShort
            : _passphrase.text.length < minPassphraseLength
                ? s.passphraseTooShort
                : null;
    setState(() => _error = problem);
    if (problem != null) return;
    setState(() => _busy = true);
    try {
      final services = await ref.read(servicesProvider.future);
      // Stored first: if account creation fails, a retry overwrites it.
      await services.secrets.write(recoveryPassphraseName, _passphrase.text);
      final actor = await services.accounts.createOwner(
          username: _username.text, displayName: _name.text, password: _password.text);
      await services.officeInvoices.savePaperHead(actor, (
        business: _business.text,
        line: _line.text,
        logo: _logo == null ? '' : base64Encode(_logo!),
        warehouse: false,
      ));
      ref.invalidate(hasUsersProvider);
      ref.read(sessionProvider.notifier).signIn(actor);
    } catch (e, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      if (mounted) setState(() => _error = recordErrorText(s, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    Widget field(TextEditingController c, String label, {String? helper}) => TextField(
        controller: c,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(labelText: label, helperText: helper));
    Widget secret(TextEditingController c, String label, {String? helper}) => PasswordField(
        controller: c,
        label: label,
        helper: helper,
        showTooltip: s.showPassword,
        hideTooltip: s.hidePassword,
        textInputAction: TextInputAction.next);
    return FormPage(
        title: s.firstRunTitle,
        tagline: s.tagline,
        actions: const [AppearanceButton(), LanguageButton()],
        children: [
          field(_business, s.businessName),
          field(_line, s.paperLine, helper: s.paperLineHint),
          LogoField(value: _logo, onChanged: (logo) => setState(() => _logo = logo)),
          Text(s.firstRunMain, style: context.type.bodyMedium),
          Row(children: [
            Expanded(child: field(_name, s.displayName)),
            const SizedBox(width: Space.sm),
            Expanded(child: field(_username, s.username)),
          ]),
          secret(_password, s.password),
          secret(_passphrase, s.recoveryPassphrase),
          NoticeBar(s.recoveryWarning, tone: StatusTone.warning),
          CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _written,
              onChanged: (v) => setState(() => _written = v ?? false),
              title: Text(s.recoveryConfirm),
              controlAffinity: ListTileControlAffinity.leading),
          ErrorText(_error),
          FilledButton(onPressed: _written && !_busy ? _create : null, child: Text(s.create)),
          // Moving to a new computer: bring the data instead of starting again.
          TextButton(onPressed: _busy ? null : () => askToRestore(context), child: Text(s.restoreTitle)),
        ]);
  }
}

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInState();
}

class _SignInState extends ConsumerState<SignInScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _recover() async {
    final username =
        await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const RecoverScreen()));
    if (username == null || !mounted) return;
    _username.text = username;
    _password.clear();
    setState(() => _error = null);
  }

  Future<void> _signIn() async {
    if (_busy) return;
    final s = Strings.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final services = await ref.read(servicesProvider.future);
      final result = await services.accounts.signIn(_username.text, _password.text);
      final actor = result.actor;
      if (actor != null) {
        ref.read(sessionProvider.notifier).signIn(actor);
      } else if (mounted) {
        setState(() => _error = result.lockedUntil != null
            ? s.accountLocked
            : result.phoneOnly
                ? s.phoneOnlyUser
                : s.badCredentials);
      }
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
        title: s.signIn,
        tagline: s.tagline,
        actions: const [AppearanceButton(), LanguageButton()],
        children: [
          TextField(
              controller: _username,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: s.username)),
          PasswordField(
              controller: _password,
              label: s.password,
              showTooltip: s.showPassword,
              hideTooltip: s.hidePassword,
              onSubmitted: (_) => _signIn()),
          ErrorText(_error),
          FilledButton(onPressed: _busy ? null : _signIn, child: Text(s.signIn)),
          TextButton(onPressed: _busy ? null : _recover, child: Text(s.forgotLink)),
        ]);
  }
}
