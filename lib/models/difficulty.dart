import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Difficulty is a first-class visual: colour and target score travel
/// together everywhere the tier is shown.
enum Difficulty { easy, medium, hard }

class DifficultySpec {
  const DifficultySpec({
    required this.difficulty,
    required this.label,
    required this.color,
    required this.lightInkColor,
    required this.targetScore,
    required this.estimate,
    required this.hazards,
    required this.isPremium,
  });

  final Difficulty difficulty;
  final String label;
  final Color color;

  /// Darkened variant used for text on white surfaces (AA contrast).
  final Color lightInkColor;
  final int targetScore;
  final String estimate;
  final String hazards;
  final bool isPremium;

  static const easy = DifficultySpec(
    difficulty: Difficulty.easy,
    label: 'Easy',
    color: PwColors.easy,
    lightInkColor: Color(0xFF0B7A57),
    targetScore: 10,
    estimate: '~20s',
    hazards: 'none',
    isPremium: false,
  );

  static const medium = DifficultySpec(
    difficulty: Difficulty.medium,
    label: 'Medium',
    color: PwColors.medium,
    lightInkColor: PwColors.lightMediumInk,
    targetScore: 25,
    estimate: '~45s',
    hazards: 'slow',
    isPremium: false,
  );

  static const hard = DifficultySpec(
    difficulty: Difficulty.hard,
    label: 'Hard',
    color: PwColors.hard,
    lightInkColor: PwColors.lightHardInk,
    targetScore: 50,
    estimate: '~90s',
    hazards: 'fast',
    isPremium: false,
  );

  static const all = <DifficultySpec>[easy, medium, hard];

  static DifficultySpec of(Difficulty d) => switch (d) {
    Difficulty.easy => easy,
    Difficulty.medium => medium,
    Difficulty.hard => hard,
  };
}

extension DifficultyX on Difficulty {
  DifficultySpec get spec => DifficultySpec.of(this);
  String get label => spec.label;
  Color get color => spec.color;
  int get targetScore => spec.targetScore;
}
