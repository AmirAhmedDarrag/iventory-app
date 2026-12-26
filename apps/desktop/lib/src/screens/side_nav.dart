import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../state.dart';
import 'common.dart';
import 'language_button.dart';
import 'other_screens.dart';
import 'pages.dart';
import 'quick_actions.dart';

/// The ink column: where everything is, what waits, and who is signed in.
class SideNav extends ConsumerStatefulWidget {
  const SideNav({super.key, required this.narrow, required this.notices, required this.onNoticesOpened});
  final bool narrow;
  final List<Notice> notices;
  final VoidCallback onNoticesOpened;

  @override
  ConsumerState<SideNav> createState() => _SideNavState();
}

class _SideNavState extends ConsumerState<SideNav> {
  /// What is set up once stays folded away.
  var _setup = false;
  final _list = ScrollController();

  @override
  void dispose() {
    _list.dispose();
    super.dispose();
  }

  void _unfold(bool open) {
    setState(() => _setup = open);
    if (!open) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_list.hasClients) _list.jumpTo(_list.position.maxScrollExtent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final SideNav(:narrow, :notices) = widget;
    final s = Strings.of(context);
    final role = ref.watch(sessionProvider)?.role;
    final open = ref.watch(placeProvider);
    final k = context.k;
    if (role == null) return const SizedBox.shrink();
    final waiting = notices.where((n) => n.kind == NoticeKind.approvals).firstOrNull?.count ?? 0;

    Widget group(PageGroup group) {
      final places = DeskPlace.values.where((p) => p.group == group && p.openTo(role));
      if (places.isEmpty) return const SizedBox.shrink();
      final folds = group == PageGroup.setup;
      final title = switch (group) {
        PageGroup.work => s.navGroupWork,
        PageGroup.field => s.navGroupRecords,
        PageGroup.setup => s.navGroupSetup,
      };
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (narrow)
          if (group == PageGroup.field)
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
                child: Divider(color: k.panelRule))
          else
            const SizedBox.shrink()
        else if (group == PageGroup.field)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(Space.m, Space.sm, Space.m, Space.xs),
            child: Text(title, style: context.type.labelSmall!.copyWith(color: k.onPanelMuted)),
          ),
        if (!folds || _setup || open.group == PageGroup.setup)
        for (final place in places)
          NavEntry(
              icon: place.icon,
              label: place.label(s),
              narrow: narrow,
              under: place.under || folds,
              selected: place == open,
              count: place == DeskPlace.approvals ? waiting : 0,
              onTap: () => ref.read(placeProvider.notifier).open(place)),
      ]);
    }

    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Material(
        color: k.panel,
        child: SizedBox(
          width: narrow ? Sizes.sideNavNarrow : Sizes.sideNav,
          child: SafeArea(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(Space.m, Space.m, narrow ? Space.m : Space.s, Space.xs),
                child: narrow
                    ? Column(children: [
                        const BrandLetter(size: 36, color: Palette.paper),
                        const SizedBox(height: Space.s),
                        _bell(s),
                      ])
                    : Row(children: [
                        const Wordmark(height: 30, color: Palette.paper),
                        const Spacer(),
                        _bell(s),
                      ]),
              ),
              NewButton(narrow: narrow),
              Expanded(
                child: ListView(controller: _list, padding: const EdgeInsets.only(bottom: Space.s), children: [
                  for (final g in PageGroup.values) group(g),
                ]),
              ),
              Divider(color: k.panelRule),
              const SizedBox(height: Space.xs),
              NavEntry(
                  icon: Icons.settings_outlined,
                  label: s.navGroupSetup,
                  narrow: narrow,
                  trailing: Icon(_setup ? Icons.expand_less : Icons.expand_more,
                      size: IconSize.normal, color: k.onPanelMuted),
                  onTap: () => _unfold(!_setup)),
              ServerEntry(narrow: narrow),
              _Account(narrow: narrow),
              const SizedBox(height: Space.s),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _bell(Strings s) => PopupMenuButton<NoticeKind>(
        tooltip: s.notices,
        onOpened: widget.onNoticesOpened,
        onSelected: (kind) => ref.read(placeProvider.notifier).open(noticePlace(kind)),
        icon: Badge(
          isLabelVisible: widget.notices.isNotEmpty,
          label: Text('${widget.notices.length}'),
          child: const Icon(Icons.notifications_outlined, color: Palette.paper),
        ),
        itemBuilder: (context) => [
          if (widget.notices.isEmpty) PopupMenuItem(enabled: false, child: Text(s.noNotices)),
          for (final n in widget.notices)
            PopupMenuItem(
                value: n.kind,
                child: Row(children: [
                  Icon(noticeIcon(n.kind)),
                  const SizedBox(width: Space.sm),
                  Expanded(child: Text(noticeText(s, n.kind))),
                  if (n.kind != NoticeKind.noBackup) ...[
                    const SizedBox(width: Space.m),
                    Text('${n.count}', style: context.type.titleSmall),
                  ],
                ])),
        ],
      );
}

/// One line of the side navigation.
class NavEntry extends StatelessWidget {
  const NavEntry(
      {super.key,
      required this.icon,
      required this.label,
      required this.narrow,
      required this.onTap,
      this.selected = false,
      this.count = 0,
      this.under = false,
      this.trailing,
      this.leading});
  final IconData icon;
  final String label;
  final bool narrow, selected;

  /// Belongs to the line above it.
  final bool under;
  final Widget? trailing;
  final int count;
  final VoidCallback? onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final color = selected ? Palette.ink : k.onPanel;
    final badge = count == 0
        ? null
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
                color: selected ? Palette.ink : Palette.mango, borderRadius: BorderRadius.circular(Radii.small)),
            child: Text('$count',
                style: context.type.labelSmall!
                    .copyWith(color: selected ? Palette.paper : Palette.ink, fontWeight: FontWeight.w700)),
          );
    final shape = selected ? bowlRadius(14) : BorderRadiusDirectional.circular(Radii.card);
    final entry = Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 1),
      child: Material(
        color: selected ? Palette.paper : Colors.transparent,
        borderRadius: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: selected ? null : k.panelRule.withOpacity(.7),
          focusColor: selected ? null : k.panelRule,
          child: SizedBox(
            height: 36,
            child: narrow
                ? Center(
                    child: Stack(clipBehavior: Clip.none, children: [
                    leading ?? Icon(icon, size: IconSize.normal, color: color),
                    if (badge != null) PositionedDirectional(top: -8, start: 15, child: badge),
                  ]))
                : Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(under ? Space.l : Space.s, 0, Space.s, 0),
                    child: Row(children: [
                      leading ?? Icon(icon, size: IconSize.normal, color: color),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Text(label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.type.labelLarge!.copyWith(
                                color: color, fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
                      ),
                      if (badge != null) badge,
                      if (trailing != null) trailing!,
                    ]),
                  ),
          ),
        ),
      ),
    );
    return Semantics(
        button: true,
        selected: selected,
        label: narrow ? label : null,
        child: narrow ? Tooltip(message: label, child: entry) : entry);
  }
}

/// Phones can only reach the warehouse while this is running, so it is always
/// in sight. Pressing it shows the address.
class ServerEntry extends ConsumerWidget {
  const ServerEntry({super.key, required this.narrow});
  final bool narrow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final running = ref.watch(servicesProvider).value?.server != null;
    return NavEntry(
        icon: Icons.lan_outlined,
        leading: Icon(running ? Icons.wifi_tethering : Icons.wifi_tethering_off,
            size: IconSize.normal, color: running ? context.k.onPanelMuted : Palette.mango),
        label: running ? s.serverRunning : s.serverStopped,
        narrow: narrow,
        onTap: () => showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
                  title: Text(running ? s.serverRunning : s.serverStopped),
                  content: const SizedBox(width: 420, child: ServerDetails()),
                  actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close))],
                )));
  }
}

enum _AccountChoice { language, system, light, dark, password, signOut }

Future<void> _changePassword(BuildContext context) async {
  final s = Strings.of(context);
  if (await showForm(context, const _PasswordDialog()) && context.mounted) say(context, s.passwordChanged);
}

class _PasswordDialog extends ConsumerStatefulWidget {
  const _PasswordDialog();

  @override
  ConsumerState<_PasswordDialog> createState() => _PasswordState();
}

class _PasswordState extends ConsumerState<_PasswordDialog> {
  final _current = TextEditingController(), _next = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    Widget secret(TextEditingController controller, String label) => PasswordField(
        controller: controller, label: label, showTooltip: s.showPassword, hideTooltip: s.hidePassword);
    return FormDialog(
      title: s.changePassword,
      onSave: () =>
          ref.services.accounts.changePassword(ref.actor, current: _current.text, next: _next.text),
      children: [secret(_current, s.currentPassword), secret(_next, s.newPassword)],
    );
  }
}

class _Account extends ConsumerWidget {
  const _Account({required this.narrow});
  final bool narrow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final actor = ref.watch(sessionProvider);
    if (actor == null) return const SizedBox.shrink();
    final k = context.k;
    final mode = ref.watch(themeModeProvider);
    final initial = actor.displayName.characters.firstOrNull ?? '';
    PopupMenuItem<_AccountChoice> item(_AccountChoice value, IconData icon, String text, {bool chosen = false}) =>
        PopupMenuItem(
            value: value,
            child: Row(children: [
              Icon(icon),
              const SizedBox(width: Space.sm),
              Expanded(child: Text(text)),
              if (chosen) Icon(Icons.check, color: k.action),
            ]));
    final avatar = Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: k.panelRule, borderRadius: bowlRadius(10)),
        child: Text(initial, style: context.type.labelLarge!.copyWith(color: k.onPanel, height: 1.1)));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.s),
      child: PopupMenuButton<_AccountChoice>(
        tooltip: s.account,
        position: PopupMenuPosition.over,
        onSelected: (choice) => switch (choice) {
          _AccountChoice.language => switchLanguage(ref),
          _AccountChoice.system => setAppearance(ref, ThemeMode.system),
          _AccountChoice.light => setAppearance(ref, ThemeMode.light),
          _AccountChoice.dark => setAppearance(ref, ThemeMode.dark),
          _AccountChoice.password => unawaited(_changePassword(context)),
          _AccountChoice.signOut => ref.read(sessionProvider.notifier).signOut(),
        },
        itemBuilder: (context) => [
          item(_AccountChoice.language, Icons.language, s.language),
          const PopupMenuDivider(),
          item(_AccountChoice.light, ThemeModeButton.icon(ThemeMode.light), s.themeLight,
              chosen: mode == ThemeMode.light),
          item(_AccountChoice.dark, ThemeModeButton.icon(ThemeMode.dark), s.themeDark, chosen: mode == ThemeMode.dark),
          item(_AccountChoice.system, ThemeModeButton.icon(ThemeMode.system), s.themeSystem,
              chosen: mode == ThemeMode.system),
          const PopupMenuDivider(),
          item(_AccountChoice.password, Icons.password, s.changePassword),
          item(_AccountChoice.signOut, Icons.logout, s.signOut),
        ],
        child: SizedBox(
          height: 48,
          child: narrow
              ? Center(child: avatar)
              : Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                  child: Row(children: [
                    avatar,
                    const SizedBox(width: Space.s),
                    Expanded(
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(actor.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.type.labelLarge!.copyWith(color: k.onPanel, height: 1.3)),
                            Text(isArabic(context) ? actor.role.nameAr : actor.role.nameEn,
                                style: context.type.labelSmall!.copyWith(color: k.onPanelMuted)),
                          ]),
                    ),
                    Icon(Icons.unfold_more, size: IconSize.small, color: k.onPanelMuted),
                  ]),
                ),
        ),
      ),
    );
  }
}
