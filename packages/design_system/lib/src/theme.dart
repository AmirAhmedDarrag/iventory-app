import 'package:flutter/foundation.dart';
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
    background: k.page,
    onBackground: k.text,
    surfaceVariant: k.sunken,
    outline: k.ruleStrong,
    outlineVariant: k.rule,
    inverseSurface: Palette.ink,
    onInverseSurface: Colors.white,
    inversePrimary: Palette.mango,
    surfaceTint: Colors.transparent,
    shadow: Palette.ink,
    scrim: const Color(0xFF041116),
  );

  Color? hover(Set<MaterialState> states) => states.contains(MaterialState.pressed)
      ? k.action.withOpacity(.14)
      : states.contains(MaterialState.hovered) || states.contains(MaterialState.focused)
          ? k.action.withOpacity(.08)
          : null;
  // A ring that is there for the keyboard and not only a tint.
  BorderSide? ring(Set<MaterialState> states, BorderSide? otherwise) =>
      states.contains(MaterialState.focused) ? BorderSide(color: Palette.mango, width: 2) : otherwise;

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
      TargetPlatform.android: ZoomPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
    }),
    appBarTheme: AppBarTheme(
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
            minimumSize: MaterialStatePropertyAll(control),
            padding: MaterialStatePropertyAll(controlPadding),
            shape: MaterialStatePropertyAll(shape),
            textStyle: MaterialStatePropertyAll(type.labelLarge!.copyWith(fontWeight: FontWeight.w600)),
            iconSize: const MaterialStatePropertyAll(IconSize.normal),
            side: MaterialStateProperty.resolveWith((s) => ring(s, null)))),
    outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
            minimumSize: MaterialStatePropertyAll(control),
            padding: MaterialStatePropertyAll(controlPadding),
            shape: MaterialStatePropertyAll(shape),
            backgroundColor: MaterialStatePropertyAll(k.surface),
            foregroundColor: MaterialStateProperty.resolveWith(
                (s) => s.contains(MaterialState.disabled) ? k.muted.withOpacity(.55) : k.text),
            overlayColor: MaterialStateProperty.resolveWith(hover),
            textStyle: MaterialStatePropertyAll(type.labelLarge),
            iconSize: const MaterialStatePropertyAll(IconSize.normal),
            side: MaterialStateProperty.resolveWith((s) => ring(
                s,
                BorderSide(
                    color: s.contains(MaterialState.disabled) ? k.rule : k.ruleStrong.withOpacity(.7)))))),
    textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
            minimumSize: MaterialStatePropertyAll(Size(48, control.height)),
            padding: const MaterialStatePropertyAll(EdgeInsets.symmetric(horizontal: Space.sm)),
            shape: MaterialStatePropertyAll(shape),
            overlayColor: MaterialStateProperty.resolveWith(hover),
            textStyle: MaterialStatePropertyAll(type.labelLarge),
            iconSize: const MaterialStatePropertyAll(IconSize.normal),
            side: MaterialStateProperty.resolveWith((s) => ring(s, null)))),
    iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
            minimumSize: MaterialStatePropertyAll(Size.square(control.height)),
            iconSize: MaterialStatePropertyAll(_pointer ? IconSize.normal : IconSize.large),
            shape: MaterialStatePropertyAll(shape),
            side: MaterialStateProperty.resolveWith((s) => ring(s, null)))),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: k.action,
        foregroundColor: k.onAction,
        elevation: 2,
        highlightElevation: 2,
        extendedTextStyle: type.labelLarge!.copyWith(fontWeight: FontWeight.w600),
        shape: shape),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: k.surface,
      isDense: _pointer,
      contentPadding: EdgeInsets.symmetric(horizontal: Space.sm, vertical: _pointer ? 13 : 16),
      labelStyle: type.bodyMedium!.copyWith(color: k.muted),
      floatingLabelStyle: MaterialStateTextStyle.resolveWith((s) => type.bodyMedium!.copyWith(
          color: s.contains(MaterialState.error)
              ? k.bad.ink
              : s.contains(MaterialState.focused)
                  ? k.action
                  : k.muted)),
      hintStyle: type.bodyMedium!.copyWith(color: k.muted),
      helperStyle: type.bodySmall,
      helperMaxLines: 3,
      errorMaxLines: 3,
      prefixIconColor: k.muted,
      suffixIconColor: k.muted,
      border: border(k.ruleStrong),
      enabledBorder: border(k.ruleStrong.withOpacity(.7)),
      disabledBorder: border(k.rule),
      focusedBorder: border(k.action, 2),
      errorBorder: border(k.bad.ink),
      focusedErrorBorder: border(k.bad.ink, 2),
    ),
    cardTheme: CardTheme(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: k.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card), side: BorderSide(color: k.rule)),
    ),
    dialogTheme: DialogTheme(
      backgroundColor: k.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shadowColor: Palette.ink.withOpacity(.35),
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
      shadowColor: Palette.ink.withOpacity(.3),
      textStyle: type.bodyMedium,
      labelTextStyle: MaterialStatePropertyAll(type.bodyMedium),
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
    tabBarTheme: TabBarTheme(
      labelColor: k.text,
      unselectedLabelColor: k.muted,
      labelStyle: type.labelLarge!.copyWith(fontWeight: FontWeight.w600),
      unselectedLabelStyle: type.labelLarge,
      indicatorColor: k.action,
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: k.rule,
      overlayColor: MaterialStateProperty.resolveWith(hover),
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
      iconTheme: MaterialStateProperty.resolveWith((s) =>
          IconThemeData(size: IconSize.large, color: s.contains(MaterialState.selected) ? k.action : k.muted)),
      labelTextStyle: MaterialStateProperty.resolveWith((s) => type.labelSmall!.copyWith(
          color: s.contains(MaterialState.selected) ? k.text : k.muted,
          fontWeight: s.contains(MaterialState.selected) ? FontWeight.w600 : FontWeight.w500)),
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
        color: k.action, linearTrackColor: k.quiet.ground, linearMinHeight: 6),
    switchTheme: SwitchThemeData(
      thumbColor: MaterialStateProperty.resolveWith(
          (s) => s.contains(MaterialState.selected) ? k.onAction : k.ruleStrong),
      trackColor: MaterialStateProperty.resolveWith(
          (s) => s.contains(MaterialState.selected) ? k.action : k.sunken),
      trackOutlineColor: MaterialStateProperty.resolveWith(
          (s) => s.contains(MaterialState.selected) ? k.action : k.ruleStrong),
    ),
    checkboxTheme: CheckboxThemeData(
        side: BorderSide(color: k.ruleStrong, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3))),
    scrollbarTheme: ScrollbarThemeData(
        thumbColor: MaterialStatePropertyAll(k.ruleStrong.withOpacity(.6)),
        radius: const Radius.circular(Radii.small)),
    expansionTileTheme: ExpansionTileThemeData(
        shape: const Border(), collapsedShape: const Border(), iconColor: k.muted, textColor: k.text),
  );
}
