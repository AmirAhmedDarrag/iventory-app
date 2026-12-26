import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';

import 'phone.dart';
import 'services.dart';

/// Opens the database and starts the local server, once.
final servicesProvider = FutureProvider<Services>((ref) async {
  final services = onPhone ? await Services.openCopy() : await Services.open();
  if (!onPhone) await services.startServer();
  final language = await services.preference(AppSettings.localeKey);
  if (language != null) ref.read(localeProvider.notifier).set(Locale(language));
  final theme = await services.preference(themeSettingKey);
  if (theme != null) ref.read(themeModeProvider.notifier).set(ThemeMode.values.byName(theme));
  return services;
});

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

/// True while a backup is being put in place, when nothing may use the database.
class Restoring extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool value) => state = value;
}

final restoringProvider = NotifierProvider<Restoring, bool>(Restoring.new);

/// Why the last restore failed, shown once by the application.
final restoreFailureProvider = NotifierProvider<RestoreFailure, Object?>(RestoreFailure.new);

class RestoreFailure extends Notifier<Object?> {
  @override
  Object? build() => null;
  void set(Object? error) => state = error;
}

/// Signs out, replaces the data and opens the application again.
Future<void> restoreBackup(ProviderContainer container, File backup, String passphrase) async {
  final services = container.read(servicesProvider).requireValue;
  container.read(restoringProvider.notifier).set(true);
  container.read(restoreFailureProvider.notifier).set(null);
  container.read(sessionProvider.notifier).signOut();
  try {
    await services.restore(backup, passphrase);
  } catch (error, stack) {
    FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
    container.read(restoreFailureProvider.notifier).set(error);
  } finally {
    await services.close();
    container
      ..invalidate(servicesProvider)
      ..invalidate(hasUsersProvider);
    container.read(restoringProvider.notifier).set(false);
  }
}
