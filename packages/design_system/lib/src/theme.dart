import 'package:flutter/foundation.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'tokens.dart';

bool get _pointer => switch (defaultTargetPlatform) {
      TargetPlatform.macOS || TargetPlatform.windows || TargetPlatform.linux => true,
      _ => false,
    };

TextTheme _type(KColors k) {
  TextStyle style(double size, FontWeight weight, double height, [Color? color]) => TextStyle(
      fontFamily: Palette.fontFamily, fontSize: size, fontWeight: weight, height: height, color: color ?? k.text);
  const regular = FontWeight.w400, medium = FontWeight.w500, semi = FontWeight.w600, bold = FontWeight.w700;
  return TextTheme(
    // Figures a whole screen is about.
    displayLarge: style(44, bold, 1.2),
    displayMedium: style(36, bold, 1.2),
    displaySmall: style(30, bold, 1.25),
    headlineLarge: style(28, bold, 1.3),
    headlineMedium: style(24, bold, 1.35),
    headlineSmall: style(21, semi, 1.35),
    titleLarge: style(18, semi, 1.4),
    titleMedium: style(16, semi, 1.45),
    titleSmall: style(14, semi, 1.45),
    bodyLarge: style(16, regular, 1.55),
    bodyMedium: style(14, regular, 1.55),
    bodySmall: style(13, regular, 1.5, k.muted),
    labelLarge: style(14, medium, 1.4),
    labelMedium: style(13, medium, 1.4, k.muted),
    labelSmall: style(12, medium, 1.35, k.muted),
  );
}

ThemeData khazantiTheme(Brightness brightness, {KColors? colors}) {
  final k = colors ?? (brightness == Brightness.dark ? KColors.dark : KColors.light);
  final type = _type(k);
  final control = Size(64, _pointer ? Sizes.pointer : Sizes.touch);
  final controlPadding = EdgeInsets.symmetric(horizontal: _pointer ? Space.m : 20);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.input));

  final scheme = ColorScheme(
    brightness: brightness,
    primary: k.action,
    onPrimary: k.onAction,
    primaryContainer: k.actionGround,
    onPrimaryContainer: k.text,
    secondary: k.action,
    onSecondary: k.onAction,
    secondaryContainer: k.actionGround,
    onSecondaryContainer: k.text,
    tertiary: Palette.mango,
    onTertiary: Palette.ink,
    error: k.bad.ink,
    onError: k.surface,
    errorContainer: k.bad.ground,
    onErrorContainer: k.bad.ink,
    surface: k.surface,
    onSurface: k.text,
    onSurfaceVariant: k.muted,
    surfaceContainerLowest: k.surface,
    surfaceContainerLow: k.surface,
    surfaceContainer: k.surface,
    surfaceContainerHigh: k.surface,
    surfaceContainerHighest: k.sunken,
    outline: k.ruleStrong,
    outlineVariant: k.rule,
    inverseSurface: Palette.ink,
    onInverseSurface: Colors.white,
    inversePrimary: Palette.mango,
    surfaceTint: Colors.transparent,
    shadow: Palette.ink,
    scrim: const Color(0xFF041116),
  );

  Color? hover(Set<WidgetState> states) => states.contains(WidgetState.pressed)
      ? k.action.withValues(alpha: .14)
      : states.contains(WidgetState.hovered) || states.contains(WidgetState.focused)
          ? k.action.withValues(alpha: .08)
          : null;
  // A ring that is there for the keyboard and not only a tint.
  BorderSide? ring(Set<WidgetState> states, BorderSide? otherwise) =>
      states.contains(WidgetState.focused) ? BorderSide(color: Palette.mango, width: 2) : otherwise;

  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.input), borderSide: BorderSide(color: color, width: width));

  return ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    extensions: [k],
    fontFamily: Palette.fontFamily,
    textTheme: type,
    scaffoldBackgroundColor: k.page,
    canvasColor: k.surface,
    dividerColor: k.rule,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: _pointer ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
    splashFactory: _pointer ? NoSplash.splashFactory : InkSparkle.splashFactory,
    iconTheme: IconThemeData(color: k.muted, size: IconSize.normal),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
    }),
    appBarTheme: AppBarThemeData(
      backgroundColor: k.surface,
      foregroundColor: k.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: type.titleLarge,
      iconTheme: IconThemeData(color: k.text, size: IconSize.large),
      shape: Border(bottom: BorderSide(color: k.rule)),
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
            minimumSize: WidgetStatePropertyAll(control),
            padding: WidgetStatePropertyAll(controlPadding),
            shape: WidgetStatePropertyAll(shape),
            textStyle: WidgetStatePropertyAll(type.labelLarge!.copyWith(fontWeight: FontWeight.w600)),
            iconSize: const WidgetStatePropertyAll(IconSize.normal),
            side: WidgetStateProperty.resolveWith((s) => ring(s, null)))),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
            minimumSize: WidgetStatePropertyAll(control),
            padding: WidgetStatePropertyAll(controlPadding),
            shape: WidgetStatePropertyAll(shape),
            backgroundColor: WidgetStatePropertyAll(k.surface),
            foregroundColor: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.disabled) ? k.muted.withValues(alpha: .55) : k.text),
            overlayColor: WidgetStateProperty.resolveWith(hover),
            textStyle: WidgetStatePropertyAll(type.labelLarge),
            iconSize: const WidgetStatePropertyAll(IconSize.normal),
            side: WidgetStateProperty.resolveWith((s) => ring(
                s,
                BorderSide(
                    color: s.contains(WidgetState.disabled) ? k.rule : k.ruleStrong.withValues(alpha: .7)))))),
    textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
            minimumSize: WidgetStatePropertyAll(Size(48, control.height)),
            padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: Space.sm)),
            shape: WidgetStatePropertyAll(shape),
            overlayColor: WidgetStateProperty.resolveWith(hover),
            textStyle: WidgetStatePropertyAll(type.labelLarge),
            iconSize: const WidgetStatePropertyAll(IconSize.normal),
            side: WidgetStateProperty.resolveWith((s) => ring(s, null)))),
    iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
            minimumSize: WidgetStatePropertyAll(Size.square(control.height)),
            iconSize: WidgetStatePropertyAll(_pointer ? IconSize.normal : IconSize.large),
            shape: WidgetStatePropertyAll(shape),
            side: WidgetStateProperty.resolveWith((s) => ring(s, null)))),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: k.action,
        foregroundColor: k.onAction,
        elevation: 2,
        highlightElevation: 2,
        extendedTextStyle: type.labelLarge!.copyWith(fontWeight: FontWeight.w600),
        shape: shape),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: k.surface,
      isDense: _pointer,
      contentPadding: EdgeInsets.symmetric(horizontal: Space.sm, vertical: _pointer ? 13 : 16),
      labelStyle: type.bodyMedium!.copyWith(color: k.muted),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith((s) => type.bodyMedium!.copyWith(
          color: s.contains(WidgetState.error)
              ? k.bad.ink
              : s.contains(WidgetState.focused)
                  ? k.action
                  : k.muted)),
      hintStyle: type.bodyMedium!.copyWith(color: k.muted),
      helperStyle: type.bodySmall,
      helperMaxLines: 3,
      errorMaxLines: 3,
      prefixIconColor: k.muted,
      suffixIconColor: k.muted,
      border: border(k.ruleStrong),
      enabledBorder: border(k.ruleStrong.withValues(alpha: .7)),
      disabledBorder: border(k.rule),
      focusedBorder: border(k.action, 2),
      errorBorder: border(k.bad.ink),
      focusedErrorBorder: border(k.bad.ink, 2),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: k.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card), side: BorderSide(color: k.rule)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: k.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shadowColor: Palette.ink.withValues(alpha: .35),
      barrierColor: const Color(0xFF041116).withValues(alpha: .5),
      titleTextStyle: type.titleLarge,
      contentTextStyle: type.bodyMedium,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.sheet), side: BorderSide(color: k.rule)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: k.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: k.ruleStrong,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.sheet))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: k.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 6,
      shadowColor: Palette.ink.withValues(alpha: .3),
      textStyle: type.bodyMedium,
      labelTextStyle: WidgetStatePropertyAll(type.bodyMedium),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card), side: BorderSide(color: k.rule)),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: k.muted,
      titleTextStyle: type.bodyLarge!.copyWith(fontSize: _pointer ? 14 : 16, fontWeight: FontWeight.w500),
      subtitleTextStyle: type.bodySmall,
      leadingAndTrailingTextStyle: type.bodyMedium,
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.m),
      horizontalTitleGap: Space.sm,
    ),
    dividerTheme: DividerThemeData(color: k.rule, thickness: 1, space: 1),
    tabBarTheme: TabBarThemeData(
      labelColor: k.text,
      unselectedLabelColor: k.muted,
      labelStyle: type.labelLarge!.copyWith(fontWeight: FontWeight.w600),
      unselectedLabelStyle: type.labelLarge,
      indicatorColor: k.action,
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: k.rule,
      overlayColor: WidgetStateProperty.resolveWith(hover),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: k.surface,
      selectedColor: k.actionGround,
      side: BorderSide(color: k.rule),
      labelStyle: type.labelLarge,
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.input)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: k.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      indicatorColor: k.actionGround,
      indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card)),
      iconTheme: WidgetStateProperty.resolveWith((s) =>
          IconThemeData(size: IconSize.large, color: s.contains(WidgetState.selected) ? k.action : k.muted)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => type.labelSmall!.copyWith(
          color: s.contains(WidgetState.selected) ? k.text : k.muted,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.ink,
      contentTextStyle: type.bodyMedium!.copyWith(color: Colors.white),
      actionTextColor: Palette.mango,
      width: _pointer ? 480 : null,
      shape: shape,
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 400),
      textStyle: type.labelSmall!.copyWith(color: Colors.white),
      padding: const EdgeInsets.symmetric(horizontal: Space.s, vertical: 6),
      decoration: BoxDecoration(color: Palette.ink, borderRadius: BorderRadius.circular(Radii.small)),
    ),
    badgeTheme: const BadgeThemeData(backgroundColor: Palette.mango, textColor: Palette.ink),
    progressIndicatorTheme: ProgressIndicatorThemeData(
        color: k.action, linearTrackColor: k.quiet.ground, linearMinHeight: 6, strokeCap: StrokeCap.round),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? k.onAction : k.ruleStrong),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? k.action : k.sunken),
      trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? k.action : k.ruleStrong),
    ),
    checkboxTheme: CheckboxThemeData(
        side: BorderSide(color: k.ruleStrong, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3))),
    scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(k.ruleStrong.withValues(alpha: .6)),
        radius: const Radius.circular(Radii.small)),
    expansionTileTheme: ExpansionTileThemeData(
        shape: const Border(), collapsedShape: const Border(), iconColor: k.muted, textColor: k.text),
  );
}
