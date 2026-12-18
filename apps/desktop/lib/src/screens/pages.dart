import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../state.dart';

enum PageGroup { work, records, setup }

/// Every place in the side navigation, in order.
enum DeskPlace {
  dashboard(PageGroup.work, Icons.space_dashboard_outlined),
  approvals(PageGroup.work, Icons.fact_check_outlined, Permission.approvalsDecide),
  distribution(PageGroup.work, Icons.local_shipping_outlined, Permission.tripsManage),
  stock(PageGroup.work, Icons.warehouse_outlined),
  finance(PageGroup.work, Icons.account_balance_wallet_outlined, Permission.financeManage),
  products(PageGroup.records, Icons.inventory_2_outlined),
  customers(PageGroup.records, Icons.storefront_outlined),
  reports(PageGroup.records, Icons.query_stats, Permission.reportsView),
  excel(PageGroup.records, Icons.table_view_outlined),
  devices(PageGroup.setup, Icons.smartphone, Permission.devicesManage),
  backup(PageGroup.setup, Icons.save_outlined, Permission.backupRun),
  audit(PageGroup.setup, Icons.history, Permission.auditView),
  license(PageGroup.setup, Icons.verified_outlined);

  const DeskPlace(this.group, this.icon, [this.permission]);
  final PageGroup group;
  final IconData icon;

  /// Who may open it; null is everyone.
  final Permission? permission;

  bool openTo(Role role) => permission == null || role.permissions.contains(permission);

  String label(Strings s) => switch (this) {
        dashboard => s.navDashboard,
        approvals => s.navApprovals,
        distribution => s.navDistribution,
        stock => s.navStock,
        finance => s.navFinance,
        products => s.navProducts,
        customers => s.navCustomers,
        reports => s.navReports,
        excel => s.navExcel,
        devices => s.navDevices,
        backup => s.navBackup,
        audit => s.navAudit,
        license => s.navLicense,
      };
}

/// Which place is open. Signing in again starts from the dashboard.
class OpenPlace extends Notifier<DeskPlace> {
  @override
  DeskPlace build() {
    ref.watch(sessionProvider);
    return DeskPlace.dashboard;
  }

  void open(DeskPlace place) => state = place;

  @override
  // Pressing the open place again returns to its first page.
  bool updateShouldNotify(DeskPlace previous, DeskPlace next) => true;
}

final placeProvider = NotifierProvider<OpenPlace, DeskPlace>(OpenPlace.new);

String noticeText(Strings s, NoticeKind kind) => switch (kind) {
      NoticeKind.approvals => s.noticeApprovals,
      NoticeKind.conflicts => s.noticeConflicts,
      NoticeKind.devices => s.noticeDevices,
      NoticeKind.lowStock => s.noticeLowStock,
      NoticeKind.expiring => s.noticeExpiring,
      NoticeKind.noBackup => s.noticeNoBackup,
    };

/// Where a notice is dealt with.
DeskPlace noticePlace(NoticeKind kind) => switch (kind) {
      NoticeKind.approvals || NoticeKind.conflicts => DeskPlace.approvals,
      NoticeKind.devices => DeskPlace.devices,
      NoticeKind.lowStock || NoticeKind.expiring => DeskPlace.stock,
      NoticeKind.noBackup => DeskPlace.backup,
    };

IconData noticeIcon(NoticeKind kind) => switch (kind) {
      NoticeKind.approvals => Icons.fact_check_outlined,
      NoticeKind.conflicts => Icons.sync_problem,
      NoticeKind.devices => Icons.smartphone,
      NoticeKind.lowStock => Icons.trending_down,
      NoticeKind.expiring => Icons.event_busy_outlined,
      NoticeKind.noBackup => Icons.save_outlined,
    };
