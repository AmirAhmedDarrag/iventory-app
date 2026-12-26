import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'excel_screen.dart';
import 'pair_dialog.dart';

String _roleName(BuildContext context, Role role) => isArabic(context) ? role.nameAr : role.nameEn;

/// Who may open the application on this computer, and what each of them sees
/// and does. For the owner, whose account was made on the first run.
class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersState();
}

class _UsersState extends ConsumerState<UsersScreen> {
  var _round = 0;

  Accounts get _accounts => ref.services.accounts;
  void _reload() => setState(() => _round++);

  Future<void> _edit([User? user]) async {
    final s = Strings.of(context);
    final saved = await showForm(context, _UserDialog(user));
    if (!mounted || !saved) return;
    if (user != null) say(context, s.accessNextSignIn);
    _reload();
  }

  Future<void> _pair(User user) => pairPhone(context, ref, user);

  Future<void> _password(User user) async {
    final s = Strings.of(context);
    if (await showForm(context, ResetPasswordDialog(user)) && mounted) say(context, s.passwordChanged);
  }

  Future<void> _setActive(User user, {required bool active}) async {
    await attempt(context, () => _accounts.setActive(ref.actor, user.id, active: active));
    if (mounted) _reload();
  }

  Future<void> _remove(User user) async {
    final s = Strings.of(context);
    await removeItem(context, user.displayName, () => _accounts.remove(ref.actor, user.id),
        body: s.deleteUserConfirm, kept: s.suspendedInstead);
    if (mounted) _reload();
  }

  /// What they may see and do, in a line.
  String _access(Strings s, User user) {
    if (user.roleId == Role.owner.code) return s.everythingAllowed;
    final held = permissionsOf(user);
    final words = [
      for (final p in _subjects)
        if (held.contains(p)) s.permissionWord(p.code).$1
    ];
    return words.isEmpty ? s.nothingAllowed : words.join('، ');
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return DeskPage(
      title: s.navUsers,
      note: s.usersNote,
      actions: [
        const ExcelButton({ExcelSheet.users}),
        if (ref.enters) FilledButton.icon(
            onPressed: _edit, icon: const Icon(Icons.person_add_alt_1_outlined), label: Text(s.addStaff)),
      ],
      child: Padding(
        padding: pagePadding(context),
        child: Loaded<List<User>>(
          key: ValueKey(_round),
          load: () async {
            final users = await _accounts.officeUsers();
            // The owner first: everyone else answers to them.
            return [
              for (final owner in [true, false])
                for (final u in users)
                  if ((u.roleId == Role.owner.code) == owner) u
            ];
          },
          builder: (context, users, _) => LedgerTable<User>(
            rows: users,
            onTap: (u) {
              if (ref.enters && u.roleId != Role.owner.code) _edit(u);
            },
            columns: [
              Col(
                  s.name,
                  (_, u) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text(u.displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(code(u.username), style: context.type.bodySmall),
                      ]),
                  width: 140,
                  flex: 2),
              Col(
                  s.roleWord,
                  (context, u) => Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text(_roleName(context, Role.parse(u.roleId))),
                        if (u.permissions != null) Text(s.changedAccess, style: context.type.bodySmall),
                      ]),
                  width: 120),
              Col(
                  s.signsInFrom,
                  (context, u) => Row(mainAxisSize: MainAxisSize.min, children: [
                        if (SignsInFrom.of(u).onComputer)
                          Tooltip(message: s.onComputer, child: Icon(Icons.computer, color: context.k.muted)),
                        if (SignsInFrom.of(u) == SignsInFrom.both)
                          const SizedBox(width: Space.s),
                        if (SignsInFrom.of(u).onPhone)
                          Tooltip(message: s.onMobile, child: Icon(Icons.smartphone, color: context.k.muted)),
                      ]),
                  width: 90,
                  flex: 0),
              Col(
                  s.permissionsTitle,
                  (context, u) => Text(_access(s, u),
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: context.k.muted)),
                  width: 200,
                  flex: 4),
              Col(
                  s.condition,
                  (_, u) => StatusBadge(
                      label: u.isActive == 1 ? s.statusActive : s.statusSuspended,
                      tone: u.isActive == 1 ? StatusTone.success : StatusTone.warning),
                  width: 110),
              if (ref.enters) Col(
                  '',
                  // The owner's own password and sign-out are in the account menu.
                  (_, u) => Row(mainAxisSize: MainAxisSize.min, children: [
                        // Phones are paired with the computer they will reach.
                        if (SignsInFrom.of(u).onPhone && u.isActive == 1)
                          OutlinedButton.icon(
                              onPressed: () => _pair(u), icon: const Icon(Icons.qr_code), label: Text(s.pairPhone)),
                        if (u.roleId != Role.owner.code) ...[
                          IconButton(
                              tooltip: s.editUser, icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(u)),
                          PopupMenuButton<String>(
                              tooltip: s.more,
                              onSelected: (action) => switch (action) {
                                    'edit' => _edit(u),
                                    'password' => _password(u),
                                    'delete' => _remove(u),
                                    _ => _setActive(u, active: u.isActive == 0),
                                  },
                              itemBuilder: (context) => [
                                    PopupMenuItem(value: 'edit', child: Text(s.editUser)),
                                    PopupMenuItem(value: 'password', child: Text(s.newPassword)),
                                    PopupMenuItem(
                                        value: 'active', child: Text(u.isActive == 1 ? s.suspend : s.reactivate)),
                                    PopupMenuItem(value: 'delete', child: Text(s.deleteWord)),
                                  ]),
                        ],
                      ]),
                  width: 270,
                  flex: 0,
                  numeric: true),
            ],
          ),
        ),
      ),
    );
  }
}

/// The parts of the application that are seen or not, each with what changing it takes.
const _levels = {
  Permission.salesView: Permission.salesManage,
  Permission.customersView: Permission.customersManage,
  Permission.purchasesView: Permission.purchasesManage,
  Permission.productsView: Permission.catalogManage,
  Permission.stockView: Permission.inventoryManage,
};

/// Those that are had or not.
const _switches = [
  Permission.financeManage,
  Permission.costsView,
  Permission.profitView,
  Permission.reportsView,
  Permission.tripsManage,
  Permission.approvalsDecide,
  Permission.devicesManage,
  Permission.backupRun,
  Permission.auditView,
];

final _subjects = [..._levels.keys, ..._switches];

/// Adds an office user, or changes the name, role and permissions of [user].
class _UserDialog extends ConsumerStatefulWidget {
  const _UserDialog(this.user);
  final User? user;

  @override
  ConsumerState<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends ConsumerState<_UserDialog> {
  late final _name = TextEditingController(text: widget.user?.displayName);
  final _username = TextEditingController(), _password = TextEditingController();
  late var _role = widget.user == null ? Role.seller : Role.parse(widget.user!.roleId);
  late var _from = widget.user == null ? SignsInFrom.both : SignsInFrom.of(widget.user!);
  late var _waits = widget.user?.entriesWait == 1;
  late var _held = widget.user == null ? _role.permissions : permissionsOf(widget.user!);

  @override
  void dispose() {
    for (final c in [_name, _username, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final accounts = ref.services.accounts, user = widget.user;
    if (user == null) {
      await accounts.createUser(ref.actor,
          username: _username.text,
          displayName: _name.text,
          password: _password.text,
          role: _role,
          chosen: _held,
          from: _from,
          entriesWait: _waits);
      return;
    }
    if (_name.text.trim() != user.displayName) await accounts.rename(ref.actor, user.id, _name.text);
    await accounts.setAccess(ref.actor, user.id, role: _role, chosen: _held, from: _from, entriesWait: _waits);
  }

  void _give(Permission p, {required bool give}) =>
      setState(() => _held = give ? staffPermissions({..._held, p}) : withoutPermission(_held, p));

  /// 0 is hidden, 1 is seen, 2 is seen and changed.
  void _level(Permission view, int level) => setState(() {
        final rest = withoutPermission(_held, view);
        _held = staffPermissions({...rest, if (level > 0) view, if (level > 1) _levels[view]!});
      });

  Widget _line(Strings s, Permission p, Widget control) {
    final (name, detail) = s.permissionWord(p.code);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
      child: (control is Switch ? Row.new : ToolRow.new)(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(detail, style: context.type.bodySmall),
          ]),
        ),
        const SizedBox(width: Space.m),
        control,
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final user = widget.user;
    final lines = [
      for (final MapEntry(key: view, value: manage) in _levels.entries)
        _line(
            s,
            view,
            Segments<int>(
                key: ValueKey(view),
                value: _held.contains(manage) ? 2 : _held.contains(view) ? 1 : 0,
                options: {0: s.levelNone, 1: s.levelView, 2: s.levelManage},
                onChanged: (level) => _level(view, level))),
      for (final p in _switches)
        _line(s, p,
            Switch(key: ValueKey(p), value: _held.contains(p), onChanged: (give) => _give(p, give: give))),
    ];
    return FormDialog(
      title: user == null ? s.addStaff : '${s.editUser} · ${code(user.username)}',
      width: 720,
      onSave: _save,
      children: [
        ToolRow(children: [
          Expanded(child: field(_name, s.displayName, autofocus: user == null)),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Choice<Role>(
                label: s.roleWord,
                value: _role,
                options: {for (final r in Role.staff) r: _roleName(context, r)},
                onChanged: (r) => setState(() {
                      _role = r!;
                      _held = _role.permissions;
                    })),
          ),
        ]),
        if (user == null)
          ToolRow(top: true, children: [
            Expanded(child: field(_username, s.username)),
            const SizedBox(width: Space.sm),
            Expanded(
              child: PasswordField(
                  controller: _password,
                  label: s.password,
                  showTooltip: s.showPassword,
                  hideTooltip: s.hidePassword),
            ),
          ]),
        ToolRow(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.signsInFrom, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(_from.onPhone ? s.phoneUserHint : s.computerUserHint, style: context.type.bodySmall),
            ]),
          ),
          const SizedBox(width: Space.m),
          Segments<SignsInFrom>(
              key: const ValueKey('from'),
              value: _from,
              options: {
                SignsInFrom.both: s.onBoth,
                SignsInFrom.phone: s.onMobile,
                SignsInFrom.computer: s.onComputer,
              },
              onChanged: (from) => setState(() => _from = from)),
        ]),
        if (_from.onPhone)
          _held.contains(Permission.approvalsDecide)
              ? Text('${s.entriesWaitTitle}: ${s.entriesApproverHint}', style: context.type.bodySmall)
              : ToolRow(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.entriesWaitTitle, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(_waits ? s.entriesNeedApprovalHint : s.entriesAtOnceHint, style: context.type.bodySmall),
                    ]),
                  ),
                  const SizedBox(width: Space.m),
                  Segments<bool>(
                      key: const ValueKey('waits'),
                      value: _waits,
                      options: {false: s.entriesAtOnce, true: s.entriesNeedApproval},
                      onChanged: (waits) => setState(() => _waits = waits)),
                ]),
        Text('${s.roleCan(_role.code)} ${s.roleStart}', style: context.type.bodySmall),
        Panel(
          title: s.permissionsTitle,
          padding: EdgeInsets.zero,
          child: Column(children: [
            for (final (i, line) in lines.indexed) ...[if (i > 0) const Divider(), line],
          ]),
        ),
      ],
    );
  }
}

/// A new password for someone who lost theirs.
class ResetPasswordDialog extends ConsumerStatefulWidget {
  const ResetPasswordDialog(this.user, {super.key});
  final User user;

  @override
  ConsumerState<ResetPasswordDialog> createState() => _ResetPasswordState();
}

class _ResetPasswordState extends ConsumerState<ResetPasswordDialog> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: '${s.newPassword} · ${widget.user.displayName}',
      onSave: () => ref.services.accounts.resetPassword(ref.actor, widget.user.id, _password.text),
      children: [
        Text(s.tellNewPassword),
        PasswordField(
            controller: _password,
            label: s.newPassword,
            showTooltip: s.showPassword,
            hideTooltip: s.hidePassword),
      ],
    );
  }
}
