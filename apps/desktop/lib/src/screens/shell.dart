import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../state.dart';
import 'common.dart';
import 'customers_screen.dart';
import 'dashboard_screen.dart';
import 'devices_screen.dart';
import 'distribution_screen.dart';
import 'approvals_screen.dart';
import 'finance_screen.dart';
import 'language_button.dart';
import 'license_screen.dart';
import 'notices_button.dart';
import 'reports_screen.dart';
import 'other_screens.dart';
import 'products_screen.dart';
import 'stock_screen.dart';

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
      (Icons.dashboard_outlined, s.navDashboard, const DashboardScreen()),
      (Icons.inventory_2_outlined, s.navProducts, const ProductsScreen()),
      (Icons.warehouse_outlined, s.navStock, const StockScreen()),
      (Icons.storefront_outlined, s.navCustomers, const CustomersScreen()),
      if (may(Permission.approvalsDecide))
        (Icons.fact_check_outlined, s.navApprovals, const ApprovalsScreen()),
      if (may(Permission.financeManage))
        (Icons.account_balance_wallet_outlined, s.navFinance, const FinanceScreen()),
      if (may(Permission.tripsManage))
        (Icons.local_shipping_outlined, s.navDistribution, const DistributionScreen()),
      if (may(Permission.reportsView)) (Icons.query_stats, s.navReports, const ReportsScreen()),
      if (may(Permission.devicesManage)) (Icons.smartphone, s.navDevices, const DevicesScreen()),
      if (may(Permission.backupRun)) (Icons.save_outlined, s.navBackup, const BackupScreen()),
      if (may(Permission.auditView)) (Icons.history, s.navAudit, const AuditScreen()),
      (Icons.verified_outlined, s.navLicense, const LicenseScreen()),
    ];
    final index = _index < pages.length ? _index : 0;
    return Scaffold(
      appBar: AppBar(
        leading: const Padding(padding: EdgeInsets.all(10), child: BrandMark(size: 32)),
        title: Text(pages[index].$2),
        actions: [
          NoticesButton(
              page: index,
              onOpen: (kind) {
                final icon = switch (kind) {
                  NoticeKind.approvals || NoticeKind.conflicts => Icons.fact_check_outlined,
                  NoticeKind.devices => Icons.smartphone,
                  NoticeKind.lowStock || NoticeKind.expiring => Icons.dashboard_outlined,
                  NoticeKind.noBackup => Icons.save_outlined,
                };
                final target = pages.indexWhere((p) => p.$1 == icon);
                if (target >= 0) setState(() => _index = target);
              }),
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
            scrollable: true,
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
        Expanded(
          child: Column(children: [
            ValueListenableBuilder<LicenseStatus>(
              valueListenable: ref.services.license,
              builder: (context, status, _) => status.state == LicenseState.valid
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.all(Space.s),
                      child: StatusBadge(label: licenseStateText(s, status), tone: licenseTone(status.state)),
                    ),
            ),
            Expanded(child: pages[index].$3),
          ]),
        ),
      ]),
    );
  }
}
