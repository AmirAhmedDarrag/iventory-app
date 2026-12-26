import 'dart:async';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_protocol/khazanti_protocol.dart';

import '../phone.dart';
import '../phone_link.dart';
import '../state.dart';
import 'common.dart';
import 'entries_screen.dart';
import 'other_screens.dart' show formatTime;
import 'language_button.dart';
import 'pages.dart';

String linkErrorText(Strings s, Object error) => switch (error) {
      FormatException() => s.invalidPairingCode,
      NotOfficeCode() => s.notOfficeCode,
      WrongCredentials() => s.badCredentials,
      NeedsNetwork() => s.firstSignInNeedsNetwork,
      PhoneSuspended() => s.phoneSuspended,
      CopyVersionException() => s.copyVersion,
      ApiException(code: ApiErrorCode.unreachable) => s.unreachable,
      ApiException(code: ApiErrorCode.untrustedServer) => s.untrusted,
      ApiException(code: ApiErrorCode.deviceNotAuthorized) => s.phoneRevoked,
      ApiException(code: ApiErrorCode.unauthenticated) => s.pairingExpired,
      ApiException(code: ApiErrorCode.rateLimited) => s.tooManyTries,
      ApiException(code: ApiErrorCode.notFound) => s.copyVersion,
      _ => s.unexpectedError,
    };

/// On a phone: pairing with the computer first, then [child].
class PhoneGate extends StatelessWidget {
  const PhoneGate({super.key, required this.link, required this.child});
  final PhoneLink link;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: link,
      builder: (context, _) => switch (link.stage) {
            LinkStage.unpaired => PairPage(link),
            LinkStage.waitingApproval => WaitingPage(link),
            LinkStage.paired => child,
          });
}

/// Runs one action at a time and shows what went wrong in the user's language.
mixin _Busy<T extends StatefulWidget> on State<T> {
  var busy = false;
  String? error;

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    final s = Strings.of(context);
    setState(() {
      busy = true;
      error = null;
    });
    String? problem;
    try {
      await action();
    } catch (e, stack) {
      problem = linkErrorText(s, e);
      if (problem == s.unexpectedError) {
        FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      }
    }
    if (mounted) {
      setState(() {
        busy = false;
        error = problem;
      });
    }
  }
}

const _bar = [AppearanceButton(), LanguageButton()];

class PairPage extends StatefulWidget {
  const PairPage(this.link, {super.key});
  final PhoneLink link;

  @override
  State<PairPage> createState() => _PairPageState();
}

class _PairPageState extends State<PairPage> with _Busy {
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _pair(String text) => run(() async {
        final offer = PairingOffer.parse(text);
        if (!offer.office) throw const NotOfficeCode();
        final s = Strings.of(context);
        if (!await confirm(context,
            title: code(shortFingerprint(offer.fingerprint)), body: s.confirmFingerprint, action: s.pair)) {
          return;
        }
        await widget.link.pair(offer, phone: await phoneModel());
      });

  Future<void> _scan() async {
    final s = Strings.of(context);
    final String? text;
    try {
      text = await scanCode(s.pointAtCode);
    } on PlatformException {
      // No camera, or it may not be used: the code can still be pasted.
      if (mounted) setState(() => error = s.noCamera);
      return;
    }
    if (text != null && mounted) _pair(text);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormPage(title: s.pairOfficeTitle, lead: s.pairOfficeLead, tagline: s.tagline, actions: _bar, children: [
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

class WaitingPage extends StatefulWidget {
  const WaitingPage(this.link, {super.key});
  final PhoneLink link;

  @override
  State<WaitingPage> createState() => _WaitingPageState();
}

class _WaitingPageState extends State<WaitingPage> with _Busy {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) => run(widget.link.checkApproval));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormPage(title: s.waitingApproval, lead: s.waitingLead, tagline: s.tagline, actions: _bar, children: [
      const LinearProgressIndicator(),
      ErrorText(error),
      TextButton(onPressed: widget.link.unpair, child: Text(s.cancel)),
    ]);
  }
}

/// With the name and password the owner gave them on the computer.
class PhoneSignIn extends ConsumerStatefulWidget {
  const PhoneSignIn(this.link, {super.key});
  final PhoneLink link;

  @override
  ConsumerState<PhoneSignIn> createState() => _PhoneSignInState();
}

class _PhoneSignInState extends ConsumerState<PhoneSignIn> with _Busy {
  final _username = TextEditingController(), _password = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  void _signIn() => run(() async {
        final actor = await widget.link.signIn(_username.text, _password.text);
        if (mounted) ref.read(sessionProvider.notifier).signIn(actor);
      });

  Future<void> _unpair() async {
    final s = Strings.of(context);
    final counts = widget.link.counts, unsent = counts.waiting + counts.refused;
    final body = '${unsent == 0 ? '' : s.forgetWithEntries(unsent)}${s.forgetOfficeConfirm}';
    if (!await confirm(context, title: s.forgetPairing, body: body, action: s.forgetPairing)) return;
    await run(widget.link.unpair);
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormPage(title: s.signIn, tagline: s.tagline, actions: _bar, children: [
      TextField(
          controller: _username,
          autofocus: true,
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
      if (busy) const LinearProgressIndicator(),
      FilledButton(onPressed: busy ? null : _signIn, child: Text(s.signIn)),
      TextButton(onPressed: busy ? null : _unpair, child: Text(s.forgetPairing)),
    ]);
  }
}

/// Over every page of a phone: how old its copy is, and a button that fetches
/// it again. It is also fetched by itself every little while; what that brings
/// waits for a tap, so that nobody loses the page they are reading.
class CopyBar extends ConsumerStatefulWidget {
  const CopyBar(this.link, {super.key});
  final PhoneLink link;

  @override
  ConsumerState<CopyBar> createState() => _CopyBarState();
}

class _CopyBarState extends ConsumerState<CopyBar> {
  static const _every = Duration(minutes: 1);
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  var _fresh = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () {
      _start();
      unawaited(_update());
    }, onPause: () {
      _timer?.cancel();
    });
    widget.link.onEntered = _sendNow;
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    if (widget.link.onEntered == _sendNow) widget.link.onEntered = null;
    super.dispose();
  }

  /// Something was entered: it goes now if the computer is there, and with the
  /// next update if it is not.
  Future<void> _sendNow() async {
    if (widget.link.refreshing) {
      try {
        // Under way since before it was entered.
        await widget.link.refresh();
      } catch (_) {
        // Said by whoever began it.
      }
    }
    if (mounted) await _update();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(_every, (_) => _update());
  }

  Future<void> _update({bool asked = false}) async {
    final s = Strings.of(context), link = widget.link;
    if (link.refreshing) return;
    final own = link.counts;
    try {
      final changed = await link.refresh();
      if (!mounted) return;
      // The bar says so itself: a message would lie over the buttons of an invoice.
      final refused = link.counts.refused > own.refused;
      final before = ref.read(sessionProvider), now = link.actor!;
      if (before != null &&
          (before.role != now.role ||
              before.displayName != now.displayName ||
              !setEquals(before.permissions, now.permissions))) {
        // They may see other things now: whatever is open may not be theirs.
        _closeAll();
        ref.read(sessionProvider.notifier).signIn(now);
      } else if (asked) {
        _show();
        say(context, changed ? s.copyUpdated : s.copySame);
      } else if (changed && (own.waiting == 0 || refused)) {
        // What was entered here has been on the page since, unless it was refused.
        setState(() => _fresh = true);
      }
    } catch (e, stack) {
      if (!mounted) return;
      final (message, out) = switch (e) {
        WrongCredentials() => (s.passwordChangedThere, true),
        PhoneSuspended() || ApiException(code: ApiErrorCode.deviceNotAuthorized) => (linkErrorText(s, e), true),
        _ => (linkErrorText(s, e), false),
      };
      if (message == s.unexpectedError) FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
      if (asked || out) say(context, message);
      if (out) {
        _closeAll();
        link.signOut();
        ref.read(sessionProvider.notifier).signOut();
      }
    }
  }

  void _closeAll() => Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);

  /// The open page again, from what is here now.
  void _show() {
    setState(() => _fresh = false);
    ref.read(placeProvider.notifier).open(ref.read(placeProvider));
  }

  @override
  Widget build(BuildContext context) {
    // Every page opened from the navigation reads the data as it is now.
    ref.listen(placeProvider, (_, __) {
      if (_fresh) setState(() => _fresh = false);
    });
    final s = Strings.of(context), k = context.k;
    return Material(
      color: _fresh ? k.actionGround : k.surface,
      shape: Border(bottom: BorderSide(color: k.rule)),
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
            listenable: widget.link,
            builder: (context, _) {
              final link = widget.link, at = link.takenAt;
              final (:waiting, :held, :refused) = link.counts;
              final (icon, ink) = refused > 0
                  ? (Icons.error_outline, k.bad.ink)
                  : waiting > 0
                      ? (Icons.cloud_upload_outlined, k.warn.ink)
                      : held > 0
                      ? (Icons.hourglass_top, k.warn.ink)
                      : link.connected
                          ? (Icons.cloud_done_outlined, k.good.ink)
                          : (Icons.cloud_off_outlined, k.muted);
              final own = [
                if (refused > 0) s.entriesRefused(refused),
                if (waiting > 0) s.entriesWaiting(waiting),
                if (held > 0) s.entriesHeld(held),
              ].join(' · ');
              return SizedBox(
                height: 36,
                child: Row(children: [
                  const SizedBox(width: Space.m),
                  Expanded(
                    child: InkWell(
                      onTap: () => EntriesScreen.open(context, link),
                      child: Row(children: [
                        Icon(icon, size: IconSize.small, color: ink),
                        const SizedBox(width: Space.s),
                        Expanded(
                          child: Text(
                              own.isNotEmpty
                                  ? own
                                  : _fresh
                                      ? s.copyArrived
                                      : at == null
                                          ? ''
                                          : s.copyFrom(formatTime(context, at.millisecondsSinceEpoch)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.type.labelSmall!
                                  .copyWith(color: own.isNotEmpty ? ink : _fresh ? k.action : k.muted)),
                        ),
                      ]),
                    ),
                  ),
                  if (_fresh)
                    TextButton(onPressed: _show, child: Text(s.showNew))
                  else if (link.refreshing)
                    const Padding(
                        padding: EdgeInsets.symmetric(horizontal: Space.m),
                        child: SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)))
                  else
                    TextButton(onPressed: () => _update(asked: true), child: Text(s.reload)),
                ]),
              );
            }),
      ),
    );
  }
}
