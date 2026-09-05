import 'package:flutter/material.dart';

/// Design tokens — mirror of board 01 in the Playwayk design system.
/// Every colour, radius, spacing step and duration used by the app lives here.
class PwColors {
  PwColors._();

  // Surfaces (dark theme is the default / "night" mode)
  static const bgBase = Color(0xFF0B0410);
  static const surface1 = Color(0xFF150A1D);
  static const surface2 = Color(0xFF21102C);
  static const surfaceMuted = Color(0xFF120A19);
  static const plumDeep = Color(0xFF3C0A45);

  // Accents
  static const magenta = Color(0xFFFF2BD1);
  static const violet = Color(0xFF8B2BFF);
  static const accentTint = Color(0xFFFF6BE0);

  // Difficulty identity — used on cards, editor, HUD, ringing screen
  static const easy = Color(0xFF35E0A1);
  static const medium = Color(0xFFFFC24B);
  static const hard = Color(0xFFFF4B7D);

  // Text
  static const textPrimary = Color(0xFFFFFFFF);
  static const textMuted = Color(0xFF8E8298);

  // Light theme
  static const lightBg = Color(0xFFF6F1F8);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightInk = Color(0xFF1B0A22);
  static const lightMediumInk = Color(
    0xFF8F5B02,
  ); // amber that passes AA on white
  static const lightHardInk = Color(0xFFC81E4E);
  static const lightAccentInk = Color(0xFFC2118F);

  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [magenta, violet],
  );

  static Color white(double opacity) => Colors.white.withValues(alpha: opacity);
  static Color ink(double opacity) => lightInk.withValues(alpha: opacity);
}

class PwRadii {
  PwRadii._();
  static const double phone = 42;
  static const double card = 28;
  static const double inner = 20;
  static const double chip = 14;
  static const double pill = 999;

  static BorderRadius all(double r) => BorderRadius.circular(r);
}

class PwSpace {
  PwSpace._();
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  /// Horizontal screen gutter used by every screen.
  static const double gutter = 22;
}

class PwSizes {
  PwSizes._();

  /// Nothing critical is smaller than this — half the interaction happens
  /// with one eye open.
  static const double minTouch = 56;
  static const double primaryButton = 60;
  static const double ringingButton = 86;
  static const double toggleWidth = 58;
  static const double toggleHeight = 34;
  static const double dayChipWidth = 42;
  static const double dayChipHeight = 56;
  static const double navBarHeight = 98;
}

class PwDurations {
  PwDurations._();
  static const fast = Duration(milliseconds: 180);
  static const base = Duration(milliseconds: 220);
  static const slow = Duration(milliseconds: 400);
  static const alarmPulse = Duration(milliseconds: 1500);
  static const holdToConfirm = Duration(milliseconds: 2000);
}

class PwShadows {
  PwShadows._();

  static List<BoxShadow> glow(Color color, {double opacity = 0.85}) => [
    BoxShadow(
      color: color.withValues(alpha: opacity),
      blurRadius: 44,
      spreadRadius: -14,
      offset: const Offset(0, 18),
    ),
  ];

  static List<BoxShadow> card = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.5),
      blurRadius: 34,
      spreadRadius: -18,
      offset: const Offset(0, 14),
    ),
  ];

  static List<BoxShadow> lightCard = [
    BoxShadow(
      color: PwColors.lightInk.withValues(alpha: 0.14),
      blurRadius: 24,
      spreadRadius: -16,
      offset: const Offset(0, 8),
    ),
  ];
}
