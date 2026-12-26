/// Desktop roles and permissions. Unrelated to product licensing.
library;

/// What someone may see or do. Seeing a place and changing it are two things:
/// [needs] is what makes no sense without the other.
enum Permission {
  // The owner's alone; see [forStaff].
  usersManage('users.manage'),
  settingsManage('settings.manage'),

  salesView('sales.view'),
  salesManage('sales.manage', needs: salesView),
  customersView('customers.view'),
  customersManage('customers.manage', needs: customersView),

  /// Suppliers belong here, and so do the prices goods are bought at.
  purchasesView('purchases.view'),
  purchasesManage('purchases.manage', needs: purchasesView),

  productsView('products.view'),
  catalogManage('catalog.manage', needs: productsView),
  stockView('stock.view'),
  inventoryManage('inventory.manage', needs: stockView),

  financeManage('finance.manage'),
  costsView('costs.view'),
  profitView('profit.view', needs: costsView),
  reportsView('reports.view'),

  tripsManage('trips.manage'),
  approvalsDecide('approvals.decide'),
  devicesManage('devices.manage'),
  backupRun('backup.run'),
  auditView('audit.view');

  const Permission(this.code, {this.needs});
  final String code;
  final Permission? needs;

  /// What the owner can give to someone else.
  bool get forStaff => this != usersManage && this != settingsManage;
}

/// [chosen] as it can be given to staff: without what is the owner's alone, and
/// with what each of them needs.
Set<Permission> staffPermissions(Iterable<Permission> chosen) {
  final held = <Permission>{};
  for (Permission? p in chosen) {
    if (!p!.forStaff) continue;
    for (; p != null; p = p.needs) {
      held.add(p);
    }
  }
  return held;
}

/// The other way round: [held] without [gone] and what cannot do without it.
Set<Permission> withoutPermission(Set<Permission> held, Permission gone) => {
      for (final p in held)
        if (!staffPermissions([p]).contains(gone)) p
    };

/// A place to start from. What an office user may do is their role's, unless the
/// owner has chosen for them.
enum Role {
  owner('owner', 'المالك', 'Owner'),
  manager('manager', 'مدير', 'Manager'),
  accountant('accountant', 'محاسب', 'Accountant'),
  storekeeper('storekeeper', 'أمين مخزن', 'Storekeeper'),
  seller('seller', 'بائع', 'Seller'),
  representative('representative', 'مندوب', 'Representative');

  const Role(this.code, this.nameAr, this.nameEn);
  final String code;
  final String nameAr;
  final String nameEn;

  static Role parse(String code) => values.firstWhere((r) => r.code == code);

  /// Those the owner can give to someone who works on the computer.
  static const staff = [seller, storekeeper, accountant, manager];

  /// Representatives work from the phone only.
  bool get canUseDesktop => this != representative;

  Set<Permission> get permissions => switch (this) {
        owner => Permission.values.toSet(),
        manager => {for (final p in Permission.values) if (p.forStaff) p},
        accountant => {
            Permission.financeManage,
            Permission.approvalsDecide,
            Permission.salesView,
            Permission.salesManage,
            Permission.customersView,
            Permission.customersManage,
            Permission.purchasesView,
            Permission.productsView,
            Permission.stockView,
            Permission.costsView,
            Permission.profitView,
            Permission.reportsView,
          },
        storekeeper => {
            Permission.productsView,
            Permission.catalogManage,
            Permission.stockView,
            Permission.inventoryManage,
            Permission.purchasesView,
            Permission.purchasesManage,
            Permission.tripsManage,
            Permission.salesView,
            Permission.customersView,
            Permission.costsView,
            Permission.reportsView,
          },
        seller => {
            Permission.salesView,
            Permission.salesManage,
            Permission.customersView,
            Permission.productsView,
          },
        representative => const {},
      };
}

class AccessDenied implements Exception {
  const AccessDenied(this.permission);
  final Permission permission;
  @override
  String toString() => 'AccessDenied(${permission.code})';
}

void requirePermission(Set<Permission> held, Permission permission) {
  if (!held.contains(permission)) throw AccessDenied(permission);
}
