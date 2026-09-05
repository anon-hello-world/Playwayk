import 'difficulty.dart';

/// A completed alarm dismissal stored on this device.
class WakeSession {
  const WakeSession({
    required this.id,
    required this.alarmId,
    required this.gameId,
    required this.difficulty,
    required this.score,
    required this.targetScore,
    required this.dismissedAt,
    required this.durationSeconds,
    required this.snoozeCount,
  });

  final String id;
  final String alarmId;
  final String gameId;
  final Difficulty difficulty;
  final int score;
  final int targetScore;
  final DateTime dismissedAt;
  final int durationSeconds;
  final int snoozeCount;

  Map<String, dynamic> toMap() => <String, dynamic>{
    'id': id,
    'alarmId': alarmId,
    'gameId': gameId,
    'difficulty': difficulty.name,
    'score': score,
    'targetScore': targetScore,
    'dismissedAt': dismissedAt.toIso8601String(),
    'durationSeconds': durationSeconds,
    'snoozeCount': snoozeCount,
  };

  factory WakeSession.fromMap(Map<dynamic, dynamic> map) {
    final difficultyName = map['difficulty'] as String?;
    return WakeSession(
      id: map['id'] as String,
      alarmId: map['alarmId'] as String,
      gameId: map['gameId'] as String,
      difficulty: Difficulty.values.firstWhere(
        (value) => value.name == difficultyName,
        orElse: () => Difficulty.easy,
      ),
      score: _asInt(map['score']),
      targetScore: _asInt(map['targetScore']),
      dismissedAt: DateTime.parse(map['dismissedAt'] as String),
      durationSeconds: _asInt(map['durationSeconds']),
      snoozeCount: _asInt(map['snoozeCount']),
    );
  }

  static int _asInt(Object? value) => switch (value) {
    int number => number,
    num number => number.toInt(),
    _ => 0,
  };
}

class WakeHistorySummary {
  const WakeHistorySummary({
    required this.currentStreak,
    required this.longestStreak,
    required this.averageDismissSeconds,
    required this.totalSnoozes,
  });

  factory WakeHistorySummary.fromSessions(
    List<WakeSession> sessions, {
    DateTime? now,
  }) {
    if (sessions.isEmpty) {
      return const WakeHistorySummary(
        currentStreak: 0,
        longestStreak: 0,
        averageDismissSeconds: 0,
        totalSnoozes: 0,
      );
    }

    DateTime day(DateTime value) =>
        DateTime(value.year, value.month, value.day);
    final uniqueDays = sessions
        .map((session) => day(session.dismissedAt))
        .toSet();
    final sortedDays = uniqueDays.toList()..sort();

    var longest = 1;
    var run = 1;
    for (var i = 1; i < sortedDays.length; i++) {
      if (sortedDays[i].difference(sortedDays[i - 1]).inDays == 1) {
        run += 1;
        if (run > longest) longest = run;
      } else {
        run = 1;
      }
    }

    final today = day(now ?? DateTime.now());
    final latest = sortedDays.last;
    var current = 0;
    if (today.difference(latest).inDays <= 1) {
      current = 1;
      for (var i = sortedDays.length - 1; i > 0; i--) {
        if (sortedDays[i].difference(sortedDays[i - 1]).inDays != 1) break;
        current += 1;
      }
    }

    final dismissSeconds = sessions.fold<int>(
      0,
      (total, session) => total + session.durationSeconds,
    );
    final snoozes = sessions.fold<int>(
      0,
      (total, session) => total + session.snoozeCount,
    );
    return WakeHistorySummary(
      currentStreak: current,
      longestStreak: longest,
      averageDismissSeconds: dismissSeconds ~/ sessions.length,
      totalSnoozes: snoozes,
    );
  }

  final int currentStreak;
  final int longestStreak;
  final int averageDismissSeconds;
  final int totalSnoozes;
}
