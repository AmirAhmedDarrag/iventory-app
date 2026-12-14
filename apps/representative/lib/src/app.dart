import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'demo.dart';
import 'rep_controller.dart';
import 'field/home.dart';
import 'screens.dart';
import 'secrets.dart';

class OpenDatabase extends Notifier<RepresentativeDatabase?> {
  @override
  RepresentativeDatabase? build() => null;
  void set(RepresentativeDatabase database) => state = database;
}

/// For saving display choices.
final databaseProvider = NotifierProvider<OpenDatabase, RepresentativeDatabase?>(OpenDatabase.new);

final controllerProvider = FutureProvider<RepController>((ref) async {
  final secrets = KeychainStore();
  final directory = await getApplicationSupportDirectory();
  await directory.create(recursive: true);
  final file = File(p.join(directory.path, 'khazanti-rep.db'));
  var key = await secrets.read(databaseKeyName);
  if (key == null) {
    if (file.existsSync()) {
      throw const DatabaseOpenException('The key for this database is missing from the secure storage.');
    }
    final random = Random.secure();
    key = List.generate(32, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    await secrets.write(databaseKeyName, key);
  }
  final database = await openRepresentativeDatabase(file, key);
  final controller = RepController(database: database, secrets: secrets);
  ref.read(databaseProvider.notifier).set(database);
  final language = await database.setting('locale');
  if (language != null) ref.read(localeProvider.notifier).set(Locale(language));
  final theme = await database.setting('theme');
  if (theme != null) ref.read(themeModeProvider.notifier).set(ThemeMode.values.byName(theme));
  await controller.load();
  ref.onDispose(() {
    controller.dispose();
    database.close();
  });
  return controller;
}, retry: (_, _) => null);

class AppLocale extends Notifier<Locale> {
  @override
  Locale build() => const Locale('ar');
  void set(Locale locale) => state = locale;
}

final localeProvider = NotifierProvider<AppLocale, Locale>(AppLocale.new);

class AppThemeMode extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.light;
  void set(ThemeMode mode) => state = mode;
}

final themeModeProvider = NotifierProvider<AppThemeMode, ThemeMode>(AppThemeMode.new);

class RepresentativeApp extends ConsumerWidget {
  const RepresentativeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
        debugShowCheckedModeBanner: false,
        onGenerateTitle: (context) => Strings.of(context).appName,
        locale: ref.watch(localeProvider),
        supportedLocales: supportedLocales,
        localizationsDelegates: Strings.delegates,
        theme: khazantiTheme(Brightness.light),
        darkTheme: khazantiTheme(Brightness.dark),
        themeMode: ref.watch(themeModeProvider),
        home: switch (ref.watch(demoProvider)) {
          final demo? => HomeScreen(demo.controller),
          null => ref.watch(controllerProvider).when(
              loading: () => const Scaffold(
                  body: Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                BrandMark(size: 96, tile: BrandTile.representative),
                SizedBox(height: Space.l),
                Waiting(),
              ]))),
              error: (error, _) => Builder(
                  builder: (context) => FormPage(
                      title: Strings.of(context).startupFailed,
                      tile: BrandTile.representative,
                      children: [SelectableText('$error', textDirection: TextDirection.ltr)])),
              data: (controller) => ListenableBuilder(
                listenable: controller,
                builder: (context, _) => switch (controller.stage) {
                  Stage.unpaired => PairScreen(controller),
                  Stage.waitingApproval => WaitingScreen(controller),
                  Stage.signedOut => SignInScreen(controller),
                  Stage.signedIn => HomeScreen(controller),
                },
              ),
            ),
        },
      );
}
