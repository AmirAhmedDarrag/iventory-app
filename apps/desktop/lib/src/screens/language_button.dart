import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../state.dart';

class LanguageButton extends ConsumerWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => BarButton(
        icon: Icons.language,
        label: Strings.of(context).language,
        onPressed: () async {
          final next = ref.read(localeProvider).languageCode == 'ar' ? 'en' : 'ar';
          ref.read(localeProvider.notifier).set(Locale(next));
          await ref.read(servicesProvider).value?.settings.write(AppSettings.localeKey, next);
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
        await ref.read(servicesProvider).value?.settings.write(themeSettingKey, mode.name);
      },
    );
  }
}
