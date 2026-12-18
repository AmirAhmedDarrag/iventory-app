import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'account.dart';
import 'demo.dart';
import 'rep_controller.dart';

String errorText(Strings s, Object error) => switch (error) {
      FormatException() => s.invalidPairingCode,
      WrongCredentials() => s.badCredentials,
      UnsentWork() => s.unsentWork,
      NeedsNetwork() => s.firstSignInNeedsNetwork,
      ApiException(code: ApiErrorCode.unreachable) => s.unreachable,
      ApiException(code: ApiErrorCode.untrustedServer) => s.untrusted,
      ApiException(code: ApiErrorCode.deviceNotAuthorized) => s.notAuthorized,
      ApiException(code: ApiErrorCode.unauthenticated) => s.pairingExpired,
      _ => s.unexpectedError,
    };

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

class PairScreen extends ConsumerStatefulWidget {
  const PairScreen(this.controller, {super.key});
  final RepController controller;

  @override
  ConsumerState<PairScreen> createState() => _PairState();
}

class _PairState extends ConsumerState<PairScreen> with Busy {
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
    final text = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const BarcodeScanner()));
    if (text != null) await _pair(text);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormPage(
        title: s.pairTitle,
        lead: s.pairLead,
        tagline: s.tagline,
        tile: BrandTile.representative,
        actions: const [AppearanceButton(), LanguageButton()],
        children: [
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
      const SizedBox(height: Space.s),
      Text(s.demoLead, style: context.type.bodySmall, textAlign: TextAlign.center),
      TextButton.icon(
          onPressed: busy
              ? null
              : () => run(() => ref.read(demoProvider.notifier).start(arabic: s.locale.languageCode == 'ar')),
          icon: const Icon(Icons.play_circle_outline),
          label: Text(s.demoStart)),
    ]);
  }
}

class BarcodeScanner extends StatefulWidget {
  const BarcodeScanner({super.key});

  @override
  State<BarcodeScanner> createState() => _ScannerState();
}

class _ScannerState extends State<BarcodeScanner> {
  var _done = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(Strings.of(context).scanCode)),
        body: Stack(fit: StackFit.expand, children: [
          MobileScanner(
            onDetect: (capture) {
              final value = capture.barcodes.firstOrNull?.rawValue;
              if (value == null || _done) return;
              _done = true;
              Navigator.pop(context, value);
            },
          ),
          const IgnorePointer(child: CustomPaint(painter: _Viewfinder())),
        ]),
      );
}

/// The mark's tile, as a window to hold the code in.
class _Viewfinder extends CustomPainter {
  const _Viewfinder();

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide * .68;
    final window = bowlRadius(side * .22)
        .resolve(TextDirection.ltr)
        .toRRect(Rect.fromCenter(center: size.center(Offset.zero), width: side, height: side));
    canvas
      ..drawPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(Offset.zero & size)
            ..addRRect(window),
          Paint()..color = Palette.ink.withValues(alpha: .6))
      ..drawRRect(
          window,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = Palette.mango);
  }

  @override
  bool shouldRepaint(_Viewfinder old) => false;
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
    return FormPage(
        title: s.waitingApproval,
        lead: s.waitingLead,
        tagline: s.tagline,
        tile: BrandTile.representative,
        actions: const [AppearanceButton(), LanguageButton()],
        children: [
      const LinearProgressIndicator(),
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
    return FormPage(
        title: s.signIn,
        tagline: s.tagline,
        tile: BrandTile.representative,
        actions: const [AppearanceButton(), LanguageButton()],
        children: [
      TextField(
          controller: _username,
          autocorrect: false,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: s.username)),
      PasswordField(
          controller: _password,
          label: s.password,
          showTooltip: s.showPassword,
          hideTooltip: s.hidePassword,
          onSubmitted: (_) => _signIn()),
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
