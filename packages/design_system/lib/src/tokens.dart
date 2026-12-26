import 'package:flutter/material.dart';

/// The raw palette of docs/BRAND_IDENTITY.md. Screens read [KColors] instead,
/// which knows about light and dark.
abstract final class Palette {
  /// Ledger ink: the brand's own colour. Navigation, the mark, headline panels.
  static const ink = Color(0xFF0A2E38);

  /// Egyptian faience: what can be pressed.
  static const faience = Color(0xFF0B6271);

  /// Mango: the one warm colour. It marks what waits for somebody, never text on white.
  static const mango = Color(0xFFFFB224);

  static const paper = Color(0xFFFFFFFF);

  static const fontFamily = 'packages/khazanti_design_system/IBMPlexSansArabic';
}

/// What a colour means. Every tone has a text colour and a quiet ground, and
/// the pair reaches 4.5:1.
typedef Tint = ({Color ink, Color ground});

@immutable
class KColors extends ThemeExtension<KColors> {
  const KColors._({
    required this.page,
    required this.surface,
    required this.sunken,
    required this.rule,
    required this.ruleStrong,
    required this.text,
    required this.muted,
    required this.action,
    required this.onAction,
    required this.actionGround,
    required this.panel,
    required this.onPanel,
    required this.onPanelMuted,
    required this.panelRule,
    required this.good,
    required this.warn,
    required this.bad,
    required this.info,
    required this.quiet,
  });

  static const light = KColors._(
    page: Color(0xFFEEF2F2),
    surface: Color(0xFFFFFFFF),
    sunken: Color(0xFFF5F8F8),
    rule: Color(0xFFD9E1E2),
    ruleStrong: Color(0xFF8FA3A7),
    text: Color(0xFF0E2A32),
    muted: Color(0xFF4C6269),
    action: Palette.faience,
    onAction: Color(0xFFFFFFFF),
    actionGround: Color(0xFFDCEDEF),
    panel: Palette.ink,
    onPanel: Color(0xFFFFFFFF),
    onPanelMuted: Color(0xFFA9C1C7),
    panelRule: Color(0xFF244650),
    good: (ink: Color(0xFF14673E), ground: Color(0xFFDFF1E7)),
    warn: (ink: Color(0xFF7A4B00), ground: Color(0xFFFFEDCB)),
    bad: (ink: Color(0xFFA32A22), ground: Color(0xFFFBE4E1)),
    info: (ink: Color(0xFF27528F), ground: Color(0xFFE2EBF8)),
    quiet: (ink: Color(0xFF4C6269), ground: Color(0xFFE6ECED)),
  );

  static const dark = KColors._(
    page: Color(0xFF07191F),
    surface: Color(0xFF0E252D),
    sunken: Color(0xFF12303A),
    rule: Color(0xFF21424C),
    ruleStrong: Color(0xFF5D7A82),
    text: Color(0xFFE3EDEE),
    muted: Color(0xFF9CB4B9),
    action: Color(0xFF73D0D6),
    onAction: Color(0xFF042A31),
    actionGround: Color(0xFF153F49),
    panel: Color(0xFF041116),
    onPanel: Color(0xFFFFFFFF),
    onPanelMuted: Color(0xFFA9C1C7),
    panelRule: Color(0xFF1A3841),
    good: (ink: Color(0xFF7DD6A5), ground: Color(0xFF11372A)),
    warn: (ink: Color(0xFFFFC65C), ground: Color(0xFF3D2F0F)),
    bad: (ink: Color(0xFFFFA59B), ground: Color(0xFF45211F)),
    info: (ink: Color(0xFFA3C5FF), ground: Color(0xFF1B3356)),
    quiet: (ink: Color(0xFF9CB4B9), ground: Color(0xFF1B3740)),
  );

  /// Receipts and vouchers: a thermal printer has no greys.
  static const print = KColors._(
    page: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    sunken: Color(0xFFFFFFFF),
    rule: Color(0xFF000000),
    ruleStrong: Color(0xFF000000),
    text: Color(0xFF000000),
    muted: Color(0xFF000000),
    action: Color(0xFF000000),
    onAction: Color(0xFFFFFFFF),
    actionGround: Color(0xFFFFFFFF),
    panel: Color(0xFFFFFFFF),
    onPanel: Color(0xFF000000),
    onPanelMuted: Color(0xFF000000),
    panelRule: Color(0xFF000000),
    good: (ink: Color(0xFF000000), ground: Color(0xFFFFFFFF)),
    warn: (ink: Color(0xFF000000), ground: Color(0xFFFFFFFF)),
    bad: (ink: Color(0xFF000000), ground: Color(0xFFFFFFFF)),
    info: (ink: Color(0xFF000000), ground: Color(0xFFFFFFFF)),
    quiet: (ink: Color(0xFF000000), ground: Color(0xFFFFFFFF)),
  );

  final Color page, surface, sunken, rule, ruleStrong, text, muted;
  final Color action, onAction, actionGround;

  /// The ink panel: side navigation and the one headline figure of a screen.
  final Color panel, onPanel, onPanelMuted, panelRule;
  final Tint good, warn, bad, info, quiet;

  static KColors of(BuildContext context) =>
      Theme.of(context).extension<KColors>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);

  @override
  KColors copyWith() => this;

  // Light and dark are switched, not blended: half-mixed pairs are unreadable.
  @override
  KColors lerp(KColors? other, double t) => t < .5 || other == null ? this : other;
}

extension KContext on BuildContext {
  KColors get k => KColors.of(this);
  TextTheme get type => Theme.of(this).textTheme;

  /// Whether the window is as narrow as a phone held upright.
  bool get narrow => MediaQuery.sizeOf(this).width < Breakpoints.phone;
}

/// Multiples of 4.
abstract final class Space {
  static const xs = 4.0;
  static const s = 8.0;
  static const sm = 12.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 32.0;
  static const xxl = 48.0;
}

abstract final class Radii {
  static const small = 4.0;
  static const input = 6.0;
  static const card = 8.0;
  static const sheet = 16.0;

  /// The bowl of the خ. Only on ink panels and the empty-state tile.
  static const bowl = 32.0;
}

/// Square corners and one deep curve, as in the mark. The curve sits where a
/// line of text ends.
BorderRadiusDirectional bowlRadius([double bowl = Radii.bowl]) => BorderRadiusDirectional.only(
    topStart: const Radius.circular(Radii.card),
    topEnd: const Radius.circular(Radii.card),
    bottomStart: const Radius.circular(Radii.card),
    bottomEnd: Radius.circular(bowl));

abstract final class IconSize {
  static const small = 16.0;
  static const normal = 20.0;
  static const large = 24.0;
  static const hero = 28.0;
}

abstract final class Sizes {
  /// Smallest target for a finger.
  static const touch = 48.0;

  /// Buttons and fields under a mouse.
  static const pointer = 40.0;
  static const tableRow = 44.0;
  static const sideNav = 232.0;
  static const sideNavNarrow = 72.0;
  static const topBar = 64.0;

  /// Reading and form columns stop growing here.
  static const form = 420.0;
  static const reading = 760.0;
  static const page = 1280.0;
}

/// Window widths at which the layout changes.
abstract final class Breakpoints {
  static const phone = 600.0;

  /// Below this the side navigation shows icons only.
  static const wide = 1120.0;
}

abstract final class Motion {
  /// Colour changes under the pointer.
  static const quick = Duration(milliseconds: 120);

  /// Things that appear, move or resize.
  static const normal = Duration(milliseconds: 220);
  static const curve = Curves.easeOutCubic;

  /// Zero when the person asked their device for less movement.
  static Duration of(BuildContext context, [Duration duration = normal]) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
