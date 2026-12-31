import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../phone.dart';
import '../state.dart';

enum PageGroup { work, field, setup }

/// Every place in the side navigation, in order: what is used all day first.
enum DeskPlace {
  dashboard(PageGroup.work, Icons.space_dashboard_outlined),
  overview(PageGroup.work, Icons.insights_outlined),
  sales(PageGroup.work, Icons.point_of_sale_outlined),
  purchases(PageGroup.work, Icons.shopping_cart_outlined),
  finance(PageGroup.work, Icons.account_balance_wallet_outlined),
  customers(PageGroup.work, Icons.storefront_outlined),
  products(PageGroup.work, Icons.inventory_2_outlined),
  stock(PageGroup.work, Icons.warehouse_outlined),
  movement(PageGroup.work, Icons.swap_vert),
  valuation(PageGroup.work, Icons.price_check),
  reports(PageGroup.work, Icons.query_stats),
  distribution(PageGroup.field, Icons.local_shipping_outlined),
  approvals(PageGroup.field, Icons.fact_check_outlined),
  users(PageGroup.setup, Icons.manage_accounts_outlined),
  excel(PageGroup.setup, Icons.table_view_outlined),
  devices(PageGroup.setup, Icons.smartphone),
  backup(PageGroup.setup, Icons.save_outlined),
  audit(PageGroup.setup, Icons.history),
  license(PageGroup.setup, Icons.verified_outlined);

  const DeskPlace(this.group, this.icon);
  final PageGroup group;
  final IconData icon;

  /// Shown a step in, under the place before it.
  bool get under => this == overview || this == movement || this == valuation;

  /// Whether this person may open it.
  bool openTo(Actor actor) => switch (this) {
        // The main copy of the data, its licence and its workbooks are the computer's.
        excel || backup || license when onPhone => false,
        dashboard || overview || license => true,
        sales => actor.may(Permission.salesView),
        purchases => actor.may(Permission.purchasesView),
        finance => actor.may(Permission.financeManage),
        customers => actor.may(Permission.customersView) || actor.may(Permission.purchasesView),
        products => actor.may(Permission.productsView),
        stock => actor.may(Permission.stockView),
        // Who took a product, on which invoices and for how much.
        movement => actor.may(Permission.reportsView) && actor.may(Permission.salesView),
        valuation => actor.may(Permission.costsView),
        reports => reportsFor(actor).isNotEmpty,
        distribution => actor.may(Permission.tripsManage),
        approvals => actor.may(Permission.approvalsDecide),
        users => actor.may(Permission.usersManage),
        excel => ExcelImport.sheetsFor(actor).isNotEmpty,
        devices => actor.may(Permission.devicesManage),
        backup => actor.may(Permission.backupRun),
        audit => actor.may(Permission.auditView),
      };

  /// Short enough to stand under an icon.
  String phoneLabel(Strings s) => switch (this) {
        finance => s.treasuryShort,
        users => s.usersShort,
        customers => s.partiesShort,
        _ => label(s),
      };

  String label(Strings s) => switch (this) {
        dashboard => s.navDashboard,
        overview => s.navOverview,
        purchases => s.navPurchases,
        sales => s.navSales,
        approvals => s.navApprovals,
        distribution => s.navDistribution,
        stock => s.navStock,
        finance => s.navFinance,
        movement => s.navMovement,
        valuation => s.navValuation,
        products => s.navProducts,
        customers => s.navCustomers,
        reports => s.navReports,
        users => s.navUsers,
        excel => s.navExcel,
        devices => s.navDevices,
        backup => s.navBackup,
        audit => s.navAudit,
        license => s.navLicense,
      };
}

/// The reports this person may read: those of what they may see anyway.
List<ReportKind> reportsFor(Actor actor) => [
      if (actor.may(Permission.reportsView))
        for (final kind in ReportKind.values)
          if (actor.may(kind.permission)) kind
    ];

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
