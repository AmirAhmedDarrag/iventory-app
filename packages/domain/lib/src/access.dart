/// Desktop roles and permissions. Unrelated to product licensing.
library;

enum Permission {
  usersManage('users.manage'),
  devicesManage('devices.manage'),
  settingsManage('settings.manage'),
  backupRun('backup.run'),
  auditView('audit.view'),
  catalogManage('catalog.manage'),
  inventoryManage('inventory.manage'),
  customersManage('customers.manage'),
  tripsManage('trips.manage'),
  approvalsDecide('approvals.decide'),
  financeManage('finance.manage'),
  reportsView('reports.view');

  const Permission(this.code);
  final String code;
}

enum Role {
  owner('owner', 'المالك', 'Owner'),
  manager('manager', 'مدير', 'Manager'),
  accountant('accountant', 'محاسب', 'Accountant'),
  storekeeper('storekeeper', 'أمين مخزن', 'Storekeeper'),
  representative('representative', 'مندوب', 'Representative');

  const Role(this.code, this.nameAr, this.nameEn);
  final String code;
  final String nameAr;
  final String nameEn;

  static Role parse(String code) => values.firstWhere((r) => r.code == code);

  /// Representatives work from the phone only.
  bool get canUseDesktop => this != representative;

  Set<Permission> get permissions => switch (this) {
        owner => Permission.values.toSet(),
        manager => Permission.values.toSet()
          ..removeAll([Permission.usersManage, Permission.settingsManage]),
        accountant => {
            Permission.financeManage,
            Permission.approvalsDecide,
            Permission.customersManage,
            Permission.reportsView,
          },
        storekeeper => {
            Permission.catalogManage,
            Permission.inventoryManage,
            Permission.tripsManage,
            Permission.reportsView,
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

void requirePermission(Role role, Permission permission) {
  if (!role.permissions.contains(permission)) throw AccessDenied(permission);
}
