import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../state.dart';

enum PageGroup { work, field, setup }

/// Every place in the side navigation, in order: what is used all day first.
enum DeskPlace {
  dashboard(PageGroup.work, Icons.space_dashboard_outlined),
  sales(PageGroup.work, Icons.point_of_sale_outlined, Permission.reportsView),
  purchases(PageGroup.work, Icons.shopping_cart_outlined, Permission.reportsView),
  finance(PageGroup.work, Icons.account_balance_wallet_outlined, Permission.financeManage),
  customers(PageGroup.work, Icons.storefront_outlined),
  products(PageGroup.work, Icons.inventory_2_outlined),
  stock(PageGroup.work, Icons.warehouse_outlined),
  movement(PageGroup.work, Icons.swap_vert, Permission.reportsView),
  valuation(PageGroup.work, Icons.price_check, Permission.reportsView),
  reports(PageGroup.work, Icons.query_stats, Permission.reportsView),
  distribution(PageGroup.field, Icons.local_shipping_outlined, Permission.tripsManage),
  approvals(PageGroup.field, Icons.fact_check_outlined, Permission.approvalsDecide),
  excel(PageGroup.setup, Icons.table_view_outlined),
  devices(PageGroup.setup, Icons.smartphone, Permission.devicesManage),
  backup(PageGroup.setup, Icons.save_outlined, Permission.backupRun),
  audit(PageGroup.setup, Icons.history, Permission.auditView),
  license(PageGroup.setup, Icons.verified_outlined);

  const DeskPlace(this.group, this.icon, [this.permission]);
  final PageGroup group;
  final IconData icon;

  /// Who may open it; null is everyone.
  final Permission? permission;

  /// Shown a step in, under the place before it.
  bool get under => this == movement || this == valuation;

  bool openTo(Role role) => permission == null || role.permissions.contains(permission);

  String label(Strings s) => switch (this) {
        dashboard => s.navDashboard,
        purchases => s.navPurchases,
        sales => s.navSales,
        approvals => s.navApprovals,
        distribution => s.navDistribution,
        stock => s.navStock,
        finance => s.navFinance,
        movement => s.navMovement,
        valuation => s.navValuation,
        products => s.navProducts,
        customers => s.navParties,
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
