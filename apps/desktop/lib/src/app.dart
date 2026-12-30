import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'screens/auth_screens.dart';
import 'screens/common.dart';
import 'screens/license_screen.dart';
import 'screens/link_screens.dart';
import 'screens/parked.dart';
import 'screens/shell.dart';
import 'services.dart';
import 'state.dart';

class DesktopApp extends ConsumerStatefulWidget {
  const DesktopApp({super.key});

  @override
  ConsumerState<DesktopApp> createState() => _DesktopAppState();
}

class _DesktopAppState extends ConsumerState<DesktopApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The local server must not outlive the application.
    _lifecycle = AppLifecycleListener(onExitRequested: () async {
      if (!await _mayClose()) return AppExitResponse.cancel;
      await ref.read(servicesProvider).value?.close();
      return AppExitResponse.exit;
    });
  }

  final _navigator = GlobalKey<NavigatorState>();
  var _asking = false;

  /// Asks before the window closes. What failed to open is closed without asking.
  Future<bool> _mayClose() async {
    if (_asking) return false;
    final context = _navigator.currentContext;
    if (context == null || !ref.read(servicesProvider).hasValue) return true;
    final s = Strings.of(context);
    final parked = ref.read(parkedProvider).length;
    _asking = true;
    try {
      return await confirm(context,
          title: s.closeProgram,
          body: parked == 0 ? s.closeProgramBody : s.closeProgramParked(parked),
          action: s.closeProgramYes);
    } finally {
      _asking = false;
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        navigatorKey: _navigator,
        debugShowCheckedModeBanner: false,
        onGenerateTitle: (context) => Strings.of(context).appName,
        locale: ref.watch(localeProvider),
        supportedLocales: supportedLocales,
        localizationsDelegates: Strings.delegates,
        theme: khazantiTheme(Brightness.light),
        darkTheme: khazantiTheme(Brightness.dark),
        themeMode: ref.watch(themeModeProvider),
        // The phone's own bars take the colours of the page behind them.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
            value: (Theme.of(context).brightness == Brightness.dark
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark)
                .copyWith(
                    statusBarColor: Colors.transparent,
                    systemNavigationBarColor: context.k.surface,
                    systemNavigationBarIconBrightness:
                        Theme.of(context).brightness == Brightness.dark ? Brightness.light : Brightness.dark),
            child: child!),
        home: const _Root(),
      );
}

class _Root extends ConsumerWidget {
  const _Root();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(restoreFailureProvider, (_, error) {
      if (error != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(Strings.of(context).restoreFailed)));
      }
    });
    if (ref.watch(restoringProvider)) return const _Opening();
    return ref.watch(servicesProvider).when(
          // Reopening after a restore must not show the old data.
          skipLoadingOnRefresh: false,
          loading: () => const _Opening(),
          error: (error, _) => FormPage(
              title: Strings.of(context).startupFailed,
              children: [SelectableText(error is DatabaseOpenException ? error.reason : '$error')]),
          data: (Services services) => switch (services.link) {
            final link? => PhoneGate(link: link, child: const _Home()),
            // Another data set has its own gate.
            null => LicenseGate(key: ObjectKey(services), child: const _Home()),
          },
        );
  }
}

class _Home extends ConsumerWidget {
  const _Home();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(sessionProvider) != null) return const Shell();
    if (ref.services.link case final link?) return PhoneSignIn(link);
    return ref.watch(hasUsersProvider).maybeWhen(
          data: (hasUsers) => hasUsers ? const SignInScreen() : const FirstRunScreen(),
          orElse: () => const _Opening(),
        );
  }
}

/// While the data opens: the mark, so starting looks like one movement.
class _Opening extends StatelessWidget {
  const _Opening();

  @override
  Widget build(BuildContext context) => const Scaffold(
          body: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
        BrandMark(size: 96),
        SizedBox(height: Space.l),
        Waiting(),
      ])));
}
