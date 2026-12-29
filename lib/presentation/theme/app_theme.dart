import 'package:material_ui/material_ui.dart';

import 'palette.dart';

/// Font family bundled in `assets/fonts` and declared in `pubspec.yaml`.
///
/// Noto Sans Telugu, SIL Open Font License 1.1 — see `assets/fonts/OFL.txt`.
const String kFontFamily = 'NotoSansTelugu';

/// Builds the single [ThemeData] used by the whole app.
///
/// The app is deliberately light-only: the design specifies an ivory ground
/// with maroon and gold accents, and there is no settings page in which a user
/// could pick a theme (requirements R2.2, R3).
abstract final class AppTheme {
  AppTheme._();

  static ThemeData build() {
    const ColorScheme scheme = ColorScheme.light(
      primary: Palette.maroon,
      onPrimary: Palette.onMaroon,
      secondary: Palette.gold,
      onSecondary: Palette.ink,
      tertiary: Palette.leaf,
      onTertiary: Palette.ivory,
      error: Palette.vermilion,
      onError: Palette.ivory,
      surface: Palette.ivory,
      onSurface: Palette.ink,
      outline: Palette.gold,
    );

    const TextTheme textTheme = _textTheme;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: kFontFamily,
      scaffoldBackgroundColor: Palette.ivory,
      canvasColor: Palette.ivory,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Palette.ivory,
        foregroundColor: Palette.maroon,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: Palette.maroon,
          fontWeight: FontWeight.w700,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Palette.hairline,
        thickness: Palette.hairlineWidth,
        space: Palette.hairlineWidth,
      ),
      // design.md section 4: "No card chrome".
      cardTheme: const CardThemeData(
        color: Palette.ivory,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
      ),
      iconTheme: const IconThemeData(color: Palette.maroon),
      splashFactory: InkRipple.splashFactory,
      visualDensity: VisualDensity.standard,
    );
  }

  /// Type scale from design.md section 4.
  ///
  /// Date numerals are ExtraBold (w800) 20–24 sp, headings Bold (w700) and
  /// compact tithi labels Medium (w500) 10–11 sp. Every size here resolves to
  /// one of the five bundled weights.
  static const TextTheme _textTheme = TextTheme(
    // Date numeral in a grid cell, upper bound of the 20–24 sp range.
    displayLarge: TextStyle(
      fontFamily: kFontFamily,
      fontSize: 24,
      fontWeight: FontWeight.w800,
      height: 1.1,
      color: Palette.ink,
    ),
    // Date numeral, lower bound for narrow cells.
    displayMedium: TextStyle(
      fontFamily: kFontFamily,
      fontSize: 20,
      fontWeight: FontWeight.w800,
      height: 1.1,
      color: Palette.ink,
    ),
    headlineLarge: TextStyle(
      fontFamily: kFontFamily,
      fontSize: 28,
      fontWeight: FontWeight.w700,
      color: Palette.maroon,
    ),
    headlineMedium: TextStyle(
      fontFamily: kFontFamily,
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: Palette.maroon,
    ),
    titleLarge: TextStyle(
      fontFamily: kFontFamily,
      fontSize: 20,
      fontWeight: FontWeight.w700,
      color: Palette.ink,
    ),
    titleMedium: TextStyle(
      fontFamily: kFontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: Palette.ink,
    ),
    titleSmall: TextStyle(
      fontFamily: kFontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: Palette.ink,
    ),
    bodyLarge: TextStyle(
      fontFamily: kFontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: Palette.ink,
    ),
    bodyMedium: TextStyle(
      fontFamily: kFontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: Palette.ink,
    ),
    bodySmall: TextStyle(
      fontFamily: kFontFamily,
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 1.35,
      color: Palette.inkMuted,
    ),
    // Compact tithi label under a date numeral, 10–11 sp Medium.
    labelMedium: TextStyle(
      fontFamily: kFontFamily,
      fontSize: 11,
      fontWeight: FontWeight.w500,
      height: 1.2,
      color: Palette.inkMuted,
    ),
    labelSmall: TextStyle(
      fontFamily: kFontFamily,
      fontSize: 10,
      fontWeight: FontWeight.w500,
      height: 1.2,
      color: Palette.inkMuted,
    ),
  );
}
