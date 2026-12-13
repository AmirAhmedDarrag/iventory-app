import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';

import 'services.dart';

/// Opens the database and starts the local server, once.
final servicesProvider = FutureProvider<Services>((ref) async {
  final services = await Services.open();
  await services.startServer();
  final language = await services.settings.read(AppSettings.localeKey);
  if (language != null) ref.read(localeProvider.notifier).set(Locale(language));
  final theme = await services.settings.read(themeSettingKey);
  if (theme != null) ref.read(themeModeProvider.notifier).set(ThemeMode.values.byName(theme));
  return services;
}, retry: (_, _) => null);

final hasUsersProvider =
    FutureProvider<bool>((ref) async => (await ref.watch(servicesProvider.future)).accounts.hasUsers());

class Session extends Notifier<Actor?> {
  @override
  Actor? build() => null;
  void signIn(Actor actor) => state = actor;
  void signOut() => state = null;
}

final sessionProvider = NotifierProvider<Session, Actor?>(Session.new);

class AppLocale extends Notifier<Locale> {
  @override
  Locale build() => const Locale('ar');
  void set(Locale locale) => state = locale;
}

final localeProvider = NotifierProvider<AppLocale, Locale>(AppLocale.new);

const themeSettingKey = 'theme';

class AppThemeMode extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light;
  void set(ThemeMode mode) => state = mode;
}

final themeModeProvider = NotifierProvider<AppThemeMode, ThemeMode>(AppThemeMode.new);
