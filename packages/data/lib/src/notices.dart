/// What needs somebody's attention, worked out from the records each time.
/// Nothing is stored, so a notice goes away when its cause does.
library;

import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'dashboard.dart';
import 'desktop_database.dart';

enum NoticeKind { approvals, conflicts, devices, lowStock, expiring, noBackup }

typedef Notice = ({NoticeKind kind, int count});

class Notices {
  Notices(this._db, {DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const backupAge = Duration(hours: 48);

  final DesktopDatabase _db;
  final DateTime Function() _clock;

  Future<int> _count(String sql) async => (await _db.customSelect(sql).getSingle()).read<int?>('n') ?? 0;

  /// Only what this person can do something about.
  Future<List<Notice>> load(Actor actor) async {
    bool may(Permission p) => actor.role.permissions.contains(p);
    final figures = await Dashboard(_db, clock: _clock).load();
    final lastBackup = await _count("SELECT max(created_at) AS n FROM backup_history WHERE status = 'ok'");
    final stale = _clock().toUtc().millisecondsSinceEpoch - lastBackup > backupAge.inMilliseconds;
    return [
      if (may(Permission.approvalsDecide)) (kind: NoticeKind.approvals, count: figures.pendingApprovals),
      if (may(Permission.approvalsDecide))
        (
          kind: NoticeKind.conflicts,
          count: await _count("SELECT count(*) AS n FROM sync_operations WHERE state = 'conflict'")
        ),
      if (may(Permission.devicesManage))
        (
          kind: NoticeKind.devices,
          count: await _count("SELECT count(*) AS n FROM registered_devices WHERE status = 'pending'")
        ),
      if (may(Permission.inventoryManage)) (kind: NoticeKind.lowStock, count: figures.lowStock.length),
      if (may(Permission.inventoryManage)) (kind: NoticeKind.expiring, count: figures.expiring.length),
      if (may(Permission.backupRun) && stale) (kind: NoticeKind.noBackup, count: 1),
    ].where((n) => n.count > 0).toList();
  }
}
