import 'difficulty.dart';
import 'alarm_model.dart';

export 'alarm_model.dart';

/// Backwards-compatible names used by the existing UI while persisted alarm
/// data lives in the task-specified [AlarmModel].
typedef Alarm = AlarmModel;
typedef AlarmAdapter = AlarmModelAdapter;

enum GameAvailability { available, comingSoon, premium }

class MiniGame {
  const MiniGame({
    required this.id,
    required this.name,
    required this.mechanic,
    required this.availability,
    required this.tiers,
    this.artAsset,
    this.previewAsset,
    this.description = '',
    this.howToPlay = const <String>[],
    this.howToPlayAssets = const <String>[],
  });

  final String id;
  final String name;
  final String mechanic;
  final GameAvailability availability;
  final List<Difficulty> tiers;

  /// Null until real art lands — widgets fall back to the striped placeholder.
  final String? artAsset;
  final String? previewAsset;
  final String description;
  final List<String> howToPlay;
  final List<String> howToPlayAssets;

  bool get isPlayable => availability == GameAvailability.available;

  String get availabilityLabel => switch (availability) {
    GameAvailability.available => 'Available now',
    GameAvailability.comingSoon => 'Coming soon',
    GameAvailability.premium => 'Premium',
  };

  String get tiersLabel {
    if (tiers.length == Difficulty.values.length) return 'All tiers';
    return tiers.map((t) => t.label).join(' · ');
  }
}

class GameRun {
  const GameRun({
    required this.score,
    required this.target,
    required this.attempt,
  });

  final int score;
  final int target;
  final int attempt;

  double get progress => target == 0 ? 0 : (score / target).clamp(0, 1);
  int get remaining => (target - score).clamp(0, target);
  bool get succeeded => score >= target;
}

class ReliabilityCheck {
  const ReliabilityCheck({
    required this.title,
    required this.detail,
    required this.status,
  });
  final String title;
  final String detail;
  final ReliabilityStatus status;
}

enum ReliabilityStatus { pass, warn, fail }
