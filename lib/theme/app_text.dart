import 'package:flutter/material.dart';

import 'tokens.dart';

/// App-wide Poppins type scale. Numeric size, height, weight and tracking
/// values remain aligned with the original design system.
class PwText {
  PwText._();

  static TextStyle display(double size, {Color color = PwColors.textPrimary}) =>
      TextStyle(
        fontFamily: 'Poppins',
        fontSize: size,
        height: 0.9,
        fontWeight: FontWeight.w800,
        letterSpacing: -size * 0.04,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle titleXl(Color color) => TextStyle(
    fontFamily: 'Poppins',
    fontSize: 28,
    height: 1.12,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    color: color,
  );

  static TextStyle titleLg(Color color) => TextStyle(
    fontFamily: 'Poppins',
    fontSize: 22,
    height: 1.1,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
    color: color,
  );

  static TextStyle rowTitle(Color color) => TextStyle(
    fontFamily: 'Poppins',
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w700,
    color: color,
  );

  static TextStyle label(Color color, {FontWeight weight = FontWeight.w700}) =>
      TextStyle(
        fontFamily: 'Poppins',
        fontSize: 15,
        height: 1.35,
        fontWeight: weight,
        color: color,
      );

  static TextStyle body(Color color) => TextStyle(
    fontFamily: 'Poppins',
    fontSize: 15,
    height: 1.6,
    fontWeight: FontWeight.w400,
    color: color,
  );

  static TextStyle small(Color color) => TextStyle(
    fontFamily: 'Poppins',
    fontSize: 12.5,
    height: 1.45,
    fontWeight: FontWeight.w500,
    color: color,
  );

  static TextStyle overline(Color color, {double size = 11}) => TextStyle(
    fontFamily: 'Poppins',
    fontSize: size,
    fontWeight: FontWeight.w500,
    letterSpacing: size * 0.14,
    color: color,
  );

  static TextStyle mono(Color color, {double size = 12}) => TextStyle(
    fontFamily: 'Poppins',
    fontSize: size,
    fontWeight: FontWeight.w500,
    color: color,
  );
}

class PwTheme {
  PwTheme._();

  static ThemeData dark() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: PwColors.bgBase,
      colorScheme: base.colorScheme.copyWith(
        primary: PwColors.magenta,
        secondary: PwColors.violet,
        surface: PwColors.surface1,
        error: PwColors.hard,
        onSurface: PwColors.textPrimary,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: 'Poppins',
        bodyColor: PwColors.textPrimary,
        displayColor: PwColors.textPrimary,
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }

  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: PwColors.lightBg,
      colorScheme: base.colorScheme.copyWith(
        primary: PwColors.magenta,
        secondary: PwColors.violet,
        surface: PwColors.lightSurface,
        error: PwColors.lightHardInk,
        onSurface: PwColors.lightInk,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: 'Poppins',
        bodyColor: PwColors.lightInk,
        displayColor: PwColors.lightInk,
      ),
    );
  }
}

/// Theme-aware surface helpers so a widget can be written once and used in
/// both themes (board 09).
class PwSurface {
  PwSurface._();

  static bool isDark(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark;

  static Color bg(BuildContext c) =>
      isDark(c) ? PwColors.bgBase : PwColors.lightBg;

  static Color card(BuildContext c) =>
      isDark(c) ? PwColors.surface1 : PwColors.lightSurface;

  static Color ink(BuildContext c) =>
      isDark(c) ? PwColors.textPrimary : PwColors.lightInk;

  static Color inkMuted(BuildContext c, [double opacity = 0.5]) => isDark(c)
      ? Colors.white.withValues(alpha: opacity)
      : PwColors.lightInk.withValues(alpha: opacity);

  static Color border(BuildContext c) => isDark(c)
      ? Colors.white.withValues(alpha: 0.07)
      : PwColors.lightInk.withValues(alpha: 0.07);

  static List<BoxShadow> cardShadow(BuildContext c) =>
      isDark(c) ? const [] : PwShadows.lightCard;
}
