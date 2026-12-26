import 'dart:async';

import 'package:flutter/material.dart';

import 'brand.dart';
import 'tokens.dart';

enum StatusTone {
  neutral(Icons.circle_outlined),
  success(Icons.check_circle_outline),
  warning(Icons.schedule),
  danger(Icons.error_outline),
  info(Icons.info_outline);

  const StatusTone(this.icon);
  final IconData icon;

  Tint of(KColors k) => switch (this) {
        neutral => k.quiet,
        success => k.good,
        warning => k.warn,
        danger => k.bad,
        info => k.info,
      };
}

/// Status is always an icon and a word, never colour alone.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.tone});
  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final tint = tone.of(context.k);
    return DecoratedBox(
      decoration: BoxDecoration(color: tint.ground, borderRadius: BorderRadius.circular(Radii.small)),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(6, 2, Space.s, 2),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(tone.icon, size: 14, color: tint.ink),
          const SizedBox(width: Space.xs),
          Flexible(child: Text(label, style: context.type.labelSmall!.copyWith(color: tint.ink))),
        ]),
      ),
    );
  }
}

/// A sentence the person must not miss, with what to do about it.
class NoticeBar extends StatelessWidget {
  const NoticeBar(this.message, {super.key, this.tone = StatusTone.info, this.icon, this.action, this.onAction});

  /// In place of the tone's own.
  final IconData? icon;
  final String message;
  final StatusTone tone;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final tint = tone.of(context.k);
    return Semantics(
      liveRegion: true,
      container: true,
      child: DecoratedBox(
        decoration:
            BoxDecoration(color: tint.ground, borderRadius: BorderRadius.circular(Radii.input)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 10),
          child: Row(children: [
            Icon(icon ?? tone.icon, size: IconSize.normal, color: tint.ink),
            const SizedBox(width: Space.s),
            Expanded(child: Text(message, style: context.type.bodyMedium!.copyWith(color: tint.ink))),
            if (action != null)
              TextButton(
                  style: TextButton.styleFrom(foregroundColor: tint.ink),
                  onPressed: onAction,
                  child: Text(action!)),
          ]),
        ),
      ),
    );
  }
}

class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});
  final String? message;

  @override
  Widget build(BuildContext context) =>
      message == null ? const SizedBox.shrink() : NoticeBar(message!, tone: StatusTone.danger);
}

/// A white sheet with a hairline around it. With a [title] it is a section.
class Panel extends StatelessWidget {
  const Panel(
      {super.key,
      this.title,
      this.trailing,
      this.padding = const EdgeInsets.all(Space.m),
      required this.child});
  final String? title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          if (title != null) ...[
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(Space.m, Space.xs, Space.s, Space.xs),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: trailing == null ? 40 : 48),
                child: Row(children: [
                  Expanded(child: Text(title!, style: context.type.titleSmall)),
                  if (trailing != null) trailing!,
                ]),
              ),
            ),
            const Divider(),
          ],
          Padding(padding: padding, child: child),
        ]),
      );
}

/// The one headline of a screen: ink, with the deep curve of the mark.
class InkPanel extends StatelessWidget {
  const InkPanel({super.key, required this.child, this.padding = const EdgeInsets.all(Space.l), this.tile = false});
  final Widget child;
  final EdgeInsetsGeometry padding;

  /// Shows the letter, cropped, as the panel's ornament.
  final bool tile;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final radius = bowlRadius();
    return DecoratedBox(
      decoration: BoxDecoration(color: k.panel, borderRadius: radius),
      child: ClipRRect(
        borderRadius: radius.resolve(Directionality.of(context)),
        child: Stack(children: [
          if (tile)
            PositionedDirectional(
                end: -28,
                top: -26,
                bottom: -26,
                child: AspectRatio(
                    aspectRatio: 1,
                    child: LayoutBuilder(
                        builder: (context, box) =>
                            BrandLetter(size: box.maxHeight, color: k.panelRule, dot: k.panelRule)))),
          Padding(
            padding: padding,
            child: DefaultTextStyle.merge(
                style: TextStyle(color: k.onPanel),
                child: IconTheme.merge(data: IconThemeData(color: k.onPanel), child: child)),
          ),
        ]),
      ),
    );
  }
}

/// A number with its name above it.
class Figure extends StatelessWidget {
  const Figure({super.key, required this.label, required this.value, this.note, this.tone, this.large = false});
  final String label;
  final String value;
  final String? note;
  final StatusTone? tone;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final onInk = context.findAncestorWidgetOfExactType<InkPanel>() != null;
    final muted = onInk ? context.k.onPanelMuted : context.k.muted;
    final color = tone?.of(context.k).ink ?? (onInk ? context.k.onPanel : context.k.text);
    return MergeSemantics(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: context.type.labelMedium!.copyWith(color: muted)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(value,
              style: (large ? context.type.displayMedium! : context.type.headlineSmall!).copyWith(color: color)),
        ),
        if (note != null) Text(note!, style: context.type.labelSmall!.copyWith(color: muted)),
      ]),
    );
  }
}

/// Figures side by side on one sheet, parted by hairlines, as many to a row as fit.
class FigureStrip extends StatelessWidget {
  const FigureStrip({super.key, required this.figures, this.minWidth = 150});
  final List<Widget> figures;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    final rule = BorderSide(color: context.k.rule);
    return Card(
      child: LayoutBuilder(builder: (context, box) {
        final fit = (box.maxWidth / minWidth).floor().clamp(1, figures.length);
        // A last row with one lonely figure reads as a mistake.
        final perRow = fit < figures.length && figures.length % fit == 1 && fit > 2 ? fit - 1 : fit;
        return Column(mainAxisSize: MainAxisSize.min, children: [
          for (var start = 0; start < figures.length; start += perRow)
            DecoratedBox(
              decoration: BoxDecoration(border: start == 0 ? null : Border(top: rule)),
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (var i = start; i < start + perRow; i++)
                    Expanded(
                      child: DecoratedBox(
                        decoration:
                            BoxDecoration(border: BorderDirectional(start: i == start ? BorderSide.none : rule)),
                        child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.sm),
                            child: i < figures.length ? figures[i] : null),
                      ),
                    ),
                ]),
              ),
            ),
        ]);
      }),
    );
  }
}

/// A name and its value on one ruled line.
class FactRow extends StatelessWidget {
  const FactRow(this.label, this.value, {super.key, this.strong = false, this.tone, this.last = false});
  final String label;
  final String value;
  final bool strong;
  final StatusTone? tone;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final style = strong ? context.type.titleMedium! : context.type.bodyMedium!;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: context.k.rule))),
        // Both texts share one style, so the top is the baseline; a dialog of Flutter 3.19
        // measures its content and cannot do that with baseline alignment.
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Both may wrap; the shorter one gives its room to the other.
          Flexible(
              flex: label.length.clamp(1, 60),
              fit: FlexFit.tight,
              child: Text(label, style: style.copyWith(color: strong ? null : context.k.muted))),
          const SizedBox(width: Space.m),
          Flexible(
              flex: value.length.clamp(8, 60),
              fit: FlexFit.tight,
              child: Text(value,
                  textAlign: TextAlign.end,
                  style: style.copyWith(
                      fontWeight: strong ? FontWeight.w700 : FontWeight.w500, color: tone?.of(context.k).ink))),
        ]),
      ),
    );
  }
}

/// Nothing to show, and what would change that.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message, this.hint, this.action});
  final IconData icon;
  final String message;
  final String? hint;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.l),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // An empty shelf of the cabinet: the mark's curve and its waiting dot.
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: 72,
                  child: Stack(children: [
                    Positioned.fill(
                      child: DecoratedBox(
                          decoration:
                              BoxDecoration(color: context.k.actionGround, borderRadius: bowlRadius(28))),
                    ),
                    Center(child: Icon(icon, size: IconSize.hero, color: context.k.action)),
                    const PositionedDirectional(
                        top: 0,
                        start: 0,
                        child: ColoredBox(color: Palette.mango, child: SizedBox.square(dimension: 10))),
                  ]),
                ),
              ),
              const SizedBox(height: Space.m),
              Text(message, textAlign: TextAlign.center, style: context.type.titleMedium),
              if (hint != null) ...[
                const SizedBox(height: Space.xs),
                Text(hint!,
                    textAlign: TextAlign.center,
                    style: context.type.bodyMedium!.copyWith(color: context.k.muted)),
              ],
              if (action != null) ...[const SizedBox(height: Space.m), action!],
            ]),
          ),
        ),
      );
}

/// Waiting. Appears only if the wait is long enough to notice, so quick loads
/// do not flicker.
class Waiting extends StatefulWidget {
  const Waiting({super.key});

  @override
  State<Waiting> createState() => _WaitingState();
}

class _WaitingState extends State<Waiting> {
  var _shown = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
      child: _shown
          ? const SizedBox.square(dimension: 28, child: CircularProgressIndicator(strokeWidth: 3))
          : const SizedBox.square(dimension: 28));
}

/// A centred, scrollable column for sign-in and setup. On a wide window the
/// brand takes the other half.
class FormPage extends StatelessWidget {
  const FormPage(
      {super.key,
      required this.title,
      this.lead,
      required this.children,
      this.actions = const [],
      this.tile = BrandTile.desktop,
      this.tagline});
  final String title;

  /// One sentence under the title.
  final String? lead;
  final List<Widget> children;
  final List<Widget> actions;
  final BrandTile tile;

  /// Said beside the mark on wide windows.
  final String? tagline;

  @override
  Widget build(BuildContext context) {
    final form = SafeArea(
      child: Column(children: [
        SizedBox(
          height: Sizes.topBar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.s),
            child: Row(children: [
              // Not canPop: an open dialog would make the first page look like a second.
              if (ModalRoute.of(context)?.isFirst == false) const BackButton(),
              const Spacer(),
              ...actions,
            ]),
          ),
        ),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: Sizes.form),
                child: LayoutBuilder(
                  builder: (context, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (!_wide(context)) ...[
                      Align(alignment: AlignmentDirectional.centerStart, child: BrandMark(size: 64, tile: tile)),
                      const SizedBox(height: Space.l),
                    ],
                    Text(title, style: context.type.headlineMedium),
                    if (lead != null) ...[
                      const SizedBox(height: Space.xs),
                      Text(lead!, style: context.type.bodyLarge!.copyWith(color: context.k.muted)),
                    ],
                    const SizedBox(height: Space.l),
                    for (final child in children) ...[child, const SizedBox(height: Space.m)],
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
    return Scaffold(
      backgroundColor: context.k.surface,
      body: !_wide(context)
          ? form
          : Row(children: [
              Expanded(flex: 4, child: _BrandSide(tagline: tagline)),
              Expanded(flex: 5, child: form),
            ]),
    );
  }

  static bool _wide(BuildContext context) => MediaQuery.sizeOf(context).width >= 880;
}

class _BrandSide extends StatelessWidget {
  const _BrandSide({this.tagline});
  final String? tagline;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: context.k.panel,
        child: ClipRect(
          child: LayoutBuilder(
            builder: (context, box) {
              final side = box.maxHeight * .86;
              return Stack(children: [
                // The cabinet, larger than the window, standing on its floor.
                PositionedDirectional(
                    bottom: -side * .12,
                    end: -side * .16,
                    child: BrandLetter(size: side, color: context.k.panelRule, dot: Palette.mango)),
                PositionedDirectional(
                    top: Space.xl,
                    start: Space.xl,
                    end: Space.xl,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Wordmark(height: 44, color: Colors.white),
                      if (tagline != null) ...[
                        const SizedBox(height: Space.m),
                        Text(tagline!, style: context.type.titleLarge!.copyWith(color: context.k.onPanelMuted)),
                      ],
                    ])),
              ]);
            },
          ),
        ),
      );
}

/// A text button that takes the colour of the bar it sits in.
class BarButton extends StatelessWidget {
  const BarButton({super.key, required this.icon, required this.label, required this.onPressed});
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton.icon(
      style: TextButton.styleFrom(foregroundColor: IconTheme.of(context).color),
      icon: Icon(icon),
      label: Text(label),
      onPressed: onPressed);
}

/// Lets the user choose light, dark, or whatever the device uses.
class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton(
      {super.key,
      required this.mode,
      required this.onChanged,
      required this.tooltip,
      required this.labels});
  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;
  final String tooltip;
  final Map<ThemeMode, String> labels;

  static IconData icon(ThemeMode mode) => switch (mode) {
        ThemeMode.system => Icons.brightness_auto_outlined,
        ThemeMode.light => Icons.light_mode_outlined,
        ThemeMode.dark => Icons.dark_mode_outlined,
      };

  @override
  Widget build(BuildContext context) => PopupMenuButton<ThemeMode>(
        tooltip: tooltip,
        icon: Icon(icon(mode)),
        initialValue: mode,
        onSelected: onChanged,
        itemBuilder: (context) => [
          for (final option in ThemeMode.values)
            PopupMenuItem(
              value: option,
              child: Row(children: [
                Icon(icon(option)),
                const SizedBox(width: Space.s),
                Text(labels[option]!),
              ]),
            ),
        ],
      );
}
