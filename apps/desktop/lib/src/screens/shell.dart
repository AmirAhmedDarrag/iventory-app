import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../state.dart';
import 'devices_screen.dart';
import 'language_button.dart';
import 'other_screens.dart';

class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});

  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  var _index = 0;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final role = ref.watch(sessionProvider)!.role;
    bool may(Permission p) => role.permissions.contains(p);
    final pages = <(IconData, String, Widget)>[
      (Icons.home_outlined, s.navHome, const HomeScreen()),
      if (may(Permission.devicesManage)) (Icons.smartphone, s.navDevices, const DevicesScreen()),
      if (may(Permission.backupRun)) (Icons.save_outlined, s.navBackup, const BackupScreen()),
      if (may(Permission.auditView)) (Icons.history, s.navAudit, const AuditScreen()),
    ];
    final index = _index < pages.length ? _index : 0;
    return Scaffold(
      appBar: AppBar(
        leading: const Padding(padding: EdgeInsets.all(10), child: BrandMark(size: 32)),
        title: Text(pages[index].$2),
        actions: [
          const AppearanceButton(),
          const LanguageButton(),
          BarButton(
              icon: Icons.logout,
              label: s.signOut,
              onPressed: () => ref.read(sessionProvider.notifier).signOut()),
          const SizedBox(width: Space.s),
        ],
      ),
      body: Row(children: [
        if (pages.length > 1)
          NavigationRail(
            selectedIndex: index,
            onDestinationSelected: (i) => setState(() => _index = i),
            labelType: NavigationRailLabelType.all,
            destinations: [
              for (final (icon, label, _) in pages)
                NavigationRailDestination(
                    icon: Icon(icon),
                    label: SizedBox(width: 110, child: Text(label, textAlign: TextAlign.center)))
            ],
          ),
        const VerticalDivider(width: 1),
        Expanded(child: pages[index].$3),
      ]),
    );
  }
}
