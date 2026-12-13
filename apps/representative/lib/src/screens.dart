import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'app.dart';
import 'rep_controller.dart';

String errorText(Strings s, Object error) => switch (error) {
      FormatException() => s.invalidPairingCode,
      WrongCredentials() => s.badCredentials,
      NeedsNetwork() => s.firstSignInNeedsNetwork,
      ApiException(code: ApiErrorCode.unreachable) => s.unreachable,
      ApiException(code: ApiErrorCode.untrustedServer) => s.untrusted,
      ApiException(code: ApiErrorCode.deviceNotAuthorized) => s.notAuthorized,
      ApiException(code: ApiErrorCode.unauthenticated) => s.pairingExpired,
      _ => s.unexpectedError,
    };

class LanguageButton extends ConsumerWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => BarButton(
        icon: Icons.language,
        label: Strings.of(context).language,
        onPressed: () async {
          final next = ref.read(localeProvider).languageCode == 'ar' ? 'en' : 'ar';
          ref.read(localeProvider.notifier).set(Locale(next));
          await ref.read(databaseProvider)?.setSetting('locale', next);
        },
      );
}

class AppearanceButton extends ConsumerWidget {
  const AppearanceButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return ThemeModeButton(
      mode: ref.watch(themeModeProvider),
      tooltip: s.appearance,
      labels: {ThemeMode.system: s.themeSystem, ThemeMode.light: s.themeLight, ThemeMode.dark: s.themeDark},
      onChanged: (mode) async {
        ref.read(themeModeProvider.notifier).set(mode);
        await ref.read(databaseProvider)?.setSetting('theme', mode.name);
      },
    );
  }
}

/// Runs one action at a time and shows what went wrong in the user's language.
mixin Busy<T extends StatefulWidget> on State<T> {
  var busy = false;
  String? error;

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    final s = Strings.of(context);
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
    } catch (e, stack) {
      final message = errorText(s, e);
      if (message == s.unexpectedError) {
        FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      }
      if (mounted) setState(() => error = message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

class PairScreen extends StatefulWidget {
  const PairScreen(this.controller, {super.key});
  final RepController controller;

  @override
  State<PairScreen> createState() => _PairState();
}

class _PairState extends State<PairScreen> with Busy {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _pair(String text) => run(() async {
        final offer = PairingOffer.parse(text);
        final s = Strings.of(context);
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('\u2066${shortFingerprint(offer.fingerprint)}\u2069', textAlign: TextAlign.center),
            content: Text(s.confirmFingerprint),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(s.pair)),
            ],
          ),
        );
        if (confirmed != true) return;
        await widget.controller.pair(offer,
            platform: Platform.isIOS ? 'ios' : 'android',
            deviceName: Platform.isIOS ? 'iPhone / iPad' : 'Android');
      });

  Future<void> _scan() async {
    final text = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const _Scanner()));
    if (text != null) await _pair(text);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormPage(title: s.pairTitle, actions: const [AppearanceButton(), LanguageButton()], children: [
      FilledButton.icon(
          onPressed: busy ? null : _scan, icon: const Icon(Icons.qr_code_scanner), label: Text(s.scanCode)),
      TextField(
          controller: _code,
          textDirection: TextDirection.ltr,
          autocorrect: false,
          enableSuggestions: false,
          // The code is JSON; curly quotes would break it.
          smartQuotesType: SmartQuotesType.disabled,
          smartDashesType: SmartDashesType.disabled,
          decoration: InputDecoration(labelText: s.pasteCode)),
      ErrorText(error),
      OutlinedButton(onPressed: busy ? null : () => _pair(_code.text), child: Text(s.pair)),
    ]);
  }
}

class _Scanner extends StatefulWidget {
  const _Scanner();

  @override
  State<_Scanner> createState() => _ScannerState();
}

class _ScannerState extends State<_Scanner> {
  var _done = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(Strings.of(context).scanCode)),
        body: MobileScanner(
          onDetect: (capture) {
            final value = capture.barcodes.firstOrNull?.rawValue;
            if (value == null || _done) return;
            _done = true;
            Navigator.pop(context, value);
          },
        ),
      );
}

class WaitingScreen extends StatefulWidget {
  const WaitingScreen(this.controller, {super.key});
  final RepController controller;

  @override
  State<WaitingScreen> createState() => _WaitingState();
}

class _WaitingState extends State<WaitingScreen> with Busy {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => run(widget.controller.checkApproval));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormPage(title: s.waitingApproval, actions: const [AppearanceButton(), LanguageButton()], children: [
      const Center(child: CircularProgressIndicator()),
      ErrorText(error),
      TextButton(onPressed: () => run(widget.controller.unpair), child: Text(s.cancel)),
    ]);
  }
}

Future<bool> _confirmUnpair(BuildContext context) async {
  final s = Strings.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          content: Text(s.forgetConfirm),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(s.cancel)),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(s.forgetPairing)),
          ],
        ),
      ) ??
      false;
}

class SignInScreen extends StatefulWidget {
  const SignInScreen(this.controller, {super.key});
  final RepController controller;

  @override
  State<SignInScreen> createState() => _SignInState();
}

class _SignInState extends State<SignInScreen> with Busy {
  final _username = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  void _signIn() => run(() => widget.controller.signIn(_username.text, _password.text));

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormPage(title: s.appName, actions: const [AppearanceButton(), LanguageButton()], children: [
      TextField(
          controller: _username,
          autocorrect: false,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: s.username)),
      TextField(
          controller: _password,
          obscureText: true,
          onSubmitted: (_) => _signIn(),
          decoration: InputDecoration(labelText: s.password)),
      ErrorText(error),
      FilledButton(onPressed: busy ? null : _signIn, child: Text(s.signIn)),
      TextButton(
          onPressed: () async {
            if (await _confirmUnpair(context)) await run(widget.controller.unpair);
          },
          child: Text(s.forgetPairing)),
    ]);
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen(this.controller, {super.key});
  final RepController controller;

  @override
  State<HomeScreen> createState() => _HomeState();
}

class _HomeState extends State<HomeScreen> with Busy {
  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = widget.controller;
    return Scaffold(
      appBar: AppBar(
        title: Text(c.displayName),
        actions: const [AppearanceButton(), LanguageButton()],
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(Space.m), children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(Space.m),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                StatusBadge(
                    label: c.connected ? s.connected : s.offline,
                    tone: c.connected ? StatusTone.success : StatusTone.neutral),
                const SizedBox(height: Space.s),
                Text('\u2066${c.representativeCode} · ${c.deviceCode}\u2069'),
              ]),
            ),
          ),
          const SizedBox(height: Space.m),
          Text(s.workLater),
          const SizedBox(height: Space.m),
          ErrorText(error),
          FilledButton.icon(
              onPressed: busy
                  ? null
                  : () => run(() async {
                        if (!await c.checkConnection()) c.signOut();
                      }),
              icon: const Icon(Icons.wifi_find),
              label: Text(s.checkConnection)),
          const SizedBox(height: Space.s),
          OutlinedButton(onPressed: c.signOut, child: Text(s.signOut)),
        ]),
      ),
    );
  }
}
