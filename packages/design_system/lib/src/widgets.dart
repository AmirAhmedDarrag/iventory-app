import 'package:flutter/material.dart';

import 'theme.dart';

/// The carton mark, drawn so it stays sharp at any size.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 64});
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
      label: 'Khazanti', image: true, child: CustomPaint(size: Size.square(size), painter: _MarkPainter()));
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => paintBrandMark(canvas, size);

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}

/// The mark of brand/mark.svg. Also used to render the platform icons.
void paintBrandMark(Canvas canvas, Size size, {Color background = BrandColors.deepGreen}) {
    canvas.scale(size.width / 96);
    final ink = Paint()..color = background;
    canvas.drawRRect(RRect.fromLTRBR(0, 0, 96, 96, const Radius.circular(18)), ink);
    Path face(List<double> p) => Path()
      ..addPolygon([for (var i = 0; i < p.length; i += 2) Offset(p[i], p[i + 1])], true);
    canvas
      ..drawPath(face([48, 16, 76, 32, 48, 48, 20, 32]), Paint()..color = BrandColors.accent)
      ..drawPath(face([20, 32, 48, 48, 48, 80, 20, 64]), Paint()..color = const Color(0xFFFF8A1F))
      ..drawPath(face([76, 32, 76, 64, 48, 80, 48, 48]), Paint()..color = const Color(0xFFE8590C));
    final line = Paint()
      ..color = background
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;
    canvas
      ..drawPath(Path()..moveTo(20, 32)..lineTo(48, 48)..lineTo(76, 32)..moveTo(48, 48)..lineTo(48, 80), line)
      ..drawPath(Path()..moveTo(34, 24)..lineTo(62, 40)..lineTo(62, 52), line..strokeWidth = 5);
}

enum StatusTone { neutral, success, warning, danger, info }

/// Status is always an icon and a word, never colour alone.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.tone});
  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (base, icon) = switch (tone) {
      StatusTone.neutral => (Theme.of(context).colorScheme.onSurfaceVariant, Icons.circle_outlined),
      StatusTone.success => (BrandColors.success, Icons.check_circle_outline),
      StatusTone.warning => (BrandColors.warning, Icons.schedule),
      StatusTone.danger => (BrandColors.danger, Icons.block),
      StatusTone.info => (BrandColors.info, Icons.info_outline),
    };
    final color = dark && tone != StatusTone.neutral ? Color.lerp(base, Colors.white, .5)! : base;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 18, color: color),
      const SizedBox(width: Space.xs),
      Flexible(child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600))),
    ]);
  }
}

/// A centred, scrollable column for sign-in and setup screens.
class FormPage extends StatelessWidget {
  const FormPage({super.key, required this.title, required this.children, this.actions = const []});
  final String title;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Scaffold(
        // Plain bar: the green bar belongs to the signed-in application.
        appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Theme.of(context).colorScheme.primary,
            actions: actions),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Space.l),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Center(child: BrandMark(size: 72)),
                  const SizedBox(height: Space.m),
                  Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: Space.l),
                  for (final child in children) ...[child, const SizedBox(height: Space.m)],
                ]),
              ),
            ),
          ),
        ),
      );
}

class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});
  final String? message;

  @override
  Widget build(BuildContext context) => message == null
      ? const SizedBox.shrink()
      : Semantics(
          liveRegion: true,
          child: Text(message!, style: TextStyle(color: Theme.of(context).colorScheme.error)));
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.message});
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 48, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: Space.m),
            Text(message, textAlign: TextAlign.center),
          ]),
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

  static IconData _icon(ThemeMode mode) => switch (mode) {
        ThemeMode.system => Icons.brightness_auto_outlined,
        ThemeMode.light => Icons.light_mode_outlined,
        ThemeMode.dark => Icons.dark_mode_outlined,
      };

  @override
  Widget build(BuildContext context) => PopupMenuButton<ThemeMode>(
        tooltip: tooltip,
        icon: Icon(_icon(mode)),
        initialValue: mode,
        onSelected: onChanged,
        itemBuilder: (context) => [
          for (final option in ThemeMode.values)
            PopupMenuItem(
              value: option,
              child: Row(children: [
                Icon(_icon(option)),
                const SizedBox(width: Space.s),
                Text(labels[option]!),
              ]),
            ),
        ],
      );
}
