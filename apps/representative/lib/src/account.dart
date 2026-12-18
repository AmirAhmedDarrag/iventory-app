import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'app.dart';
import 'field/common.dart';
import 'rep_controller.dart';

Future<void> switchLanguage(WidgetRef ref) async {
  final next = ref.read(localeProvider).languageCode == 'ar' ? 'en' : 'ar';
  ref.read(localeProvider.notifier).set(Locale(next));
  await ref.read(databaseProvider)?.setSetting('locale', next);
}

Future<void> setAppearance(WidgetRef ref, ThemeMode mode) async {
  ref.read(themeModeProvider.notifier).set(mode);
  await ref.read(databaseProvider)?.setSetting('theme', mode.name);
}

/// Before signing in there is no account to open, so these stand in the bar.
class LanguageButton extends ConsumerWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => BarButton(
      icon: Icons.language, label: Strings.of(context).language, onPressed: () => switchLanguage(ref));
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
      onChanged: (mode) => setAppearance(ref, mode),
    );
  }
}

/// Who is signed in; opens everything that is not part of the day's work.
class AccountButton extends StatelessWidget {
  const AccountButton(this.controller, {super.key, this.color});
  final RepController controller;
  final Color? color;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: Strings.of(context).account,
        color: color,
        icon: const Icon(Icons.account_circle_outlined),
        onPressed: () => showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            isScrollControlled: true,
            builder: (_) => _AccountSheet(controller)),
      );
}

class _AccountSheet extends ConsumerWidget {
  const _AccountSheet(this.controller);
  final RepController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.m),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(controller.displayName, style: context.type.titleLarge),
          const SizedBox(height: Space.s),
          FactRow(s.representativeCode, ltr(controller.representativeCode)),
          FactRow(s.deviceCode, ltr(controller.deviceCode)),
          const SizedBox(height: Space.m),
          Text(s.appearance, style: context.type.labelMedium),
          const SizedBox(height: Space.xs),
          Segments<ThemeMode>(
              value: ref.watch(themeModeProvider),
              options: {
                ThemeMode.light: s.themeLight,
                ThemeMode.dark: s.themeDark,
                ThemeMode.system: s.themeSystem,
              },
              onChanged: (mode) => setAppearance(ref, mode)),
          const SizedBox(height: Space.m),
          OutlinedButton.icon(
              onPressed: () => switchLanguage(ref), icon: const Icon(Icons.language), label: Text(s.language)),
          const SizedBox(height: Space.s),
          TextButton.icon(
              onPressed: () {
                Navigator.pop(context);
                controller.signOut();
              },
              icon: const Icon(Icons.logout),
              label: Text(s.signOut)),
        ]),
      ),
    );
  }
}
