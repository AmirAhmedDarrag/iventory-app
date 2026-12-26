import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../state.dart';
import 'common.dart';
import 'language_button.dart';
import 'pages.dart';
import 'quick_actions.dart';
import 'side_nav.dart' show changePassword;

/// The navigation of a phone, under the thumb: the first page, the two places
/// this person uses most, what is new, and everything else under "more".
class PhoneNav extends ConsumerWidget {
  const PhoneNav({super.key, required this.notices, required this.onNoticesOpened});
  final List<Notice> notices;
  final VoidCallback onNoticesOpened;

  static const _likely = [
    DeskPlace.sales,
    DeskPlace.customers,
    DeskPlace.stock,
    DeskPlace.products,
    DeskPlace.purchases,
    DeskPlace.finance,
    DeskPlace.approvals,
    DeskPlace.distribution,
    DeskPlace.reports,
  ];

  static List<DeskPlace> placesFor(Actor actor) =>
      [DeskPlace.dashboard, ..._likely.where((p) => p.openTo(actor)).take(2)];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final actor = ref.watch(sessionProvider);
    if (actor == null) return const SizedBox.shrink();
    final open = ref.watch(placeProvider);
    final k = context.k;
    final places = placesFor(actor);
    final actions = [for (final a in QuickAction.values) if (ref.may(a.permission)) a];

    Widget entry(IconData icon, String label, VoidCallback onTap, {bool selected = false, int count = 0}) {
      final color = selected ? k.action : k.muted;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: InkWell(
            onTap: onTap,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Badge(
                  isLabelVisible: count > 0,
                  label: Text('$count'),
                  child: Icon(icon, size: IconSize.large, color: color)),
              const SizedBox(height: 2),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.type.labelSmall!
                      .copyWith(color: color, fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
            ]),
          ),
        ),
      );
    }

    final entries = [
      for (final p in places)
        entry(p.icon, p.phoneLabel(s), () => ref.read(placeProvider.notifier).open(p), selected: p == open),
      entry(Icons.menu, s.more, () => _more(context, ref),
          selected: !places.contains(open), count: notices.fold(0, (sum, n) => sum + n.count.clamp(1, 99))),
    ];
    final fresh = Expanded(
      child: Center(
        child: Semantics(
          button: true,
          label: s.newWord,
          child: Material(
            color: Palette.mango,
            borderRadius: bowlRadius(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
                onTap: () => _new(context, ref, actions),
                child: const SizedBox.square(
                    dimension: 48, child: Icon(Icons.add, size: IconSize.hero, color: Palette.ink))),
          ),
        ),
      ),
    );
    if (actions.isNotEmpty) entries.insert((entries.length / 2).floor(), fresh);
    return Material(
      color: k.surface,
      shape: Border(top: BorderSide(color: k.rule)),
      child: SafeArea(top: false, child: SizedBox(height: 64, child: Row(children: entries))),
    );
  }

  static Future<void> _new(BuildContext context, WidgetRef ref, List<QuickAction> actions) async {
    final s = Strings.of(context);
    final chosen = await showModalBottomSheet<QuickAction>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (sheet) => SafeArea(
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  for (final a in actions)
                    ListTile(
                        leading: Icon(a.icon, color: sheet.k.action),
                        title: Text(a.label(s), style: sheet.type.titleSmall),
                        onTap: () => Navigator.pop(sheet, a)),
                  const SizedBox(height: Space.s),
                ]),
              ),
            ));
    if (chosen != null && context.mounted) await chosen.start(context, ref);
  }

  Future<void> _more(BuildContext context, WidgetRef ref) async {
    onNoticesOpened();
    final chosen = await showModalBottomSheet<Object>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => _More(notices));
    if (chosen is DeskPlace) ref.read(placeProvider.notifier).open(chosen);
    if (chosen == _password && context.mounted) await changePassword(context);
    if (chosen == _signOut) signOut(ref);
  }
}

const _password = 'password', _signOut = 'out';

/// Everywhere else, and what belongs to the person signed in.
class _More extends ConsumerWidget {
  const _More(this.notices);
  final List<Notice> notices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final actor = ref.watch(sessionProvider);
    if (actor == null) return const SizedBox.shrink();
    final k = context.k;
    final open = ref.watch(placeProvider);
    final mode = ref.watch(themeModeProvider);

    Widget tile(DeskPlace p) => Material(
          color: p == open ? k.actionGround : k.surface,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(Radii.card), side: BorderSide(color: p == open ? k.action : k.rule)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.pop(context, p),
            child: Padding(
              padding: const EdgeInsets.all(Space.s),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(p.icon, size: IconSize.large, color: k.action),
                const SizedBox(height: Space.xs),
                Text(p.phoneLabel(s),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.labelSmall!.copyWith(color: k.text)),
              ]),
            ),
          ),
        );

    return ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.m), children: [
      for (final n in notices)
        Padding(
          padding: const EdgeInsets.only(bottom: Space.s),
          child: Material(
            color: k.warn.ground,
            borderRadius: BorderRadius.circular(Radii.card),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
                dense: true,
                leading: Icon(noticeIcon(n.kind), color: k.warn.ink),
                title: Text(noticeText(s, n.kind)),
                trailing: n.kind == NoticeKind.noBackup ? null : Text('${n.count}', style: context.type.titleSmall),
                onTap: () => Navigator.pop(context, noticePlace(n.kind))),
          ),
        ),
      for (final group in PageGroup.values)
        if (DeskPlace.values.where((p) => p.group == group && p.openTo(actor)).toList() case final places
            when places.isNotEmpty) ...[
          Padding(
              padding: const EdgeInsets.only(top: Space.s, bottom: Space.s),
              child: Text(
                  switch (group) {
                    PageGroup.work => s.navGroupWork,
                    PageGroup.field => s.navGroupRecords,
                    PageGroup.setup => s.navGroupSetup,
                  },
                  style: context.type.labelMedium)),
          LayoutBuilder(builder: (context, box) {
            final across = box.maxWidth < 330 ? 3 : 4;
            final width = (box.maxWidth - Space.s * (across - 1)) / across - .01;
            return Wrap(spacing: Space.s, runSpacing: Space.s, children: [
              for (final p in places) SizedBox(width: width, height: 88, child: tile(p)),
            ]);
          }),
        ],
      const SizedBox(height: Space.m),
      Panel(
        title: '${actor.displayName} · ${isArabic(context) ? actor.role.nameAr : actor.role.nameEn}',
        padding: EdgeInsets.zero,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(Space.sm),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Segments<ThemeMode>(
                  value: mode,
                  options: {
                    ThemeMode.light: s.themeLight,
                    ThemeMode.dark: s.themeDark,
                    ThemeMode.system: s.themeSystem
                  },
                  onChanged: (m) => setAppearance(ref, m)),
            ),
          ),
          const Divider(),
          ListTile(
              dense: true,
              leading: const Icon(Icons.language),
              title: Text(s.language),
              onTap: () => switchLanguage(ref)),
          const Divider(),
          if (ref.enters) ...[
            ListTile(
                dense: true,
                leading: const Icon(Icons.password),
                title: Text(s.changePassword),
                onTap: () => Navigator.pop(context, _password)),
            const Divider(),
          ],
          ListTile(
              dense: true,
              leading: const Icon(Icons.logout),
              title: Text(s.signOut),
              onTap: () => Navigator.pop(context, _signOut)),
        ]),
      ),
    ]);
  }
}
