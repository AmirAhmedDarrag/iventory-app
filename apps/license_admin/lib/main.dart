import 'package:flutter/material.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

void main() => runApp(const LicenseAdminApp());

/// Placeholder shell. Licence administration is Phase 8.
class LicenseAdminApp extends StatelessWidget {
  const LicenseAdminApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Khazanti Admin',
        locale: const Locale('ar'),
        supportedLocales: supportedLocales,
        localizationsDelegates: Strings.delegates,
        // Light by default, like the other two apps.
        theme: khazantiTheme(Brightness.light),
        home: Builder(
          builder: (context) => Scaffold(
            body: EmptyState(icon: Icons.key, message: Strings.of(context).adminPlaceholder),
          ),
        ),
      );
}
