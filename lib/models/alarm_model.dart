import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

import 'difficulty.dart';

part 'alarm_model.g.dart';

/// Persisted alarm configuration collected by the alarm editor.
///
/// String values are used for [gameType] and [difficulty] so the stored model
/// remains independent from UI enums and can be decoded from notification
/// payloads or JSON without Flutter-specific types.
@HiveType(typeId: 0)
class AlarmModel {
  AlarmModel({
    String? id,
    this.hour = 7,
    this.minute = 0,
    List<int> repeatDays = const <int>[],
    this.label = 'New alarm',
    String sound = 'Default',
    String? soundId,
    this.volumeRamp = true,
    this.vibrate = true,
    String gameType = 'Fruit Slash',
    String? gameId,
    Object difficulty = 'Easy',
    this.targetScore = 10,
    this.allowSnooze = true,
    int snoozeDurationMinutes = 10,
    int? snoozeMinutes,
    this.maxSnoozes = 3,
    this.currentSnoozeCount = 0,
    bool isEnabled = true,
    bool? enabled,
  }) : assert(hour >= 0 && hour <= 23),
       assert(minute >= 0 && minute <= 59),
       assert(targetScore > 0),
       assert((snoozeMinutes ?? snoozeDurationMinutes) > 0),
       assert(maxSnoozes >= 0),
       assert(currentSnoozeCount >= 0),
       id = id ?? const Uuid().v4(),
       repeatDays = _normaliseRepeatDays(repeatDays),
       sound = soundId ?? sound,
       gameType = _normaliseGameType(gameId ?? gameType),
       difficulty = _normaliseDifficulty(difficulty),
       snoozeDurationMinutes = snoozeMinutes ?? snoozeDurationMinutes,
       isEnabled = enabled ?? isEnabled;

  @HiveField(0)
  final String id;

  @HiveField(1)
  int hour;

  @HiveField(2)
  int minute;

  /// ISO weekdays: 1 = Monday through 7 = Sunday. Empty means one-time.
  @HiveField(3)
  List<int> repeatDays;

  @HiveField(4)
  String label;

  @HiveField(5)
  String sound;

  @HiveField(6)
  bool volumeRamp;

  @HiveField(7)
  bool vibrate;

  @HiveField(8)
  String gameType;

  @HiveField(9)
  String difficulty;

  @HiveField(14)
  int targetScore;

  @HiveField(10)
  bool allowSnooze;

  @HiveField(11)
  int snoozeDurationMinutes;

  @HiveField(12)
  int maxSnoozes;

  @HiveField(15)
  int currentSnoozeCount;

  @HiveField(13)
  bool isEnabled;

  bool get repeats => repeatDays.isNotEmpty;

  bool get canSnooze => allowSnooze && currentSnoozeCount < maxSnoozes;

  int get remainingSnoozes =>
      (maxSnoozes - currentSnoozeCount).clamp(0, maxSnoozes);

  Difficulty get difficultyLevel => switch (difficulty.toLowerCase()) {
    'hard' => Difficulty.hard,
    'medium' => Difficulty.medium,
    _ => Difficulty.easy,
  };

  /// Compatibility bridge for the existing game catalogue, which uses IDs.
  String get gameId => switch (gameType.toLowerCase()) {
    'fruit slash' => 'fruit_slash',
    'memory match' => 'memory_match',
    'math sprint' => 'math_sprint',
    'shake it off' => 'shake_it_off',
    'type sprint' => 'type_sprint',
    'puzzle slide' => 'puzzle_slide',
    _ => gameType,
  };

  set gameId(String value) {
    gameType = switch (value) {
      'fruit_slash' => 'Fruit Slash',
      'memory_match' => 'Memory Match',
      'math_sprint' => 'Math Sprint',
      'shake_it_off' => 'Shake It Off',
      'type_sprint' => 'Type Sprint',
      'puzzle_slide' => 'Puzzle Slide',
      _ => value,
    };
  }

  /// Compatibility names retained while the existing widgets migrate.
  String get soundId => sound.toLowerCase() == 'default' ? 'default' : sound;
  set soundId(String value) => sound = value == 'default' ? 'Default' : value;
  int get snoozeMinutes => snoozeDurationMinutes;
  set snoozeMinutes(int value) => snoozeDurationMinutes = value;
  bool get enabled => isEnabled;
  set enabled(bool value) => isEnabled = value;

  String get formattedTime => '$timeLabel $meridiem';

  String get timeLabel {
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    return '$hour12:${minute.toString().padLeft(2, '0')}';
  }

  String get meridiem => hour < 12 ? 'AM' : 'PM';

  String get time24Label =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  DateTime nextOccurrence([DateTime? from]) {
    final now = from ?? DateTime.now();
    for (var offset = 0; offset <= 7; offset++) {
      final day = now.add(Duration(days: offset));
      final candidate = DateTime(day.year, day.month, day.day, hour, minute);
      if (!candidate.isAfter(now)) continue;
      if (repeatDays.isEmpty || repeatDays.contains(candidate.weekday)) {
        return candidate;
      }
    }
    return DateTime(now.year, now.month, now.day + 1, hour, minute);
  }

  String ringsInLabel([DateTime? from]) {
    final now = from ?? DateTime.now();
    final difference = nextOccurrence(now).difference(now);
    final hours = difference.inHours;
    final minutes = difference.inMinutes % 60;
    return hours == 0
        ? 'Rings in ${minutes}m'
        : 'Rings in ${hours}h ${minutes}m';
  }

  String repeatLabel() {
    if (repeatDays.isEmpty) return 'Once';
    if (repeatDays.length == 7) return 'Every day';
    const weekend = <int>{6, 7};
    const weekdays = <int>{1, 2, 3, 4, 5};
    final selected = repeatDays.toSet();
    if (_setEquals(selected, weekdays)) return 'Every weekday';
    if (_setEquals(selected, weekend)) return 'Weekends';
    const names = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return repeatDays.map((day) => names[day - 1]).join(', ');
  }

  AlarmModel copyWith({
    String? id,
    int? hour,
    int? minute,
    List<int>? repeatDays,
    String? label,
    String? sound,
    String? soundId,
    bool? volumeRamp,
    bool? vibrate,
    String? gameType,
    String? gameId,
    Object? difficulty,
    int? targetScore,
    bool? allowSnooze,
    int? snoozeDurationMinutes,
    int? snoozeMinutes,
    int? maxSnoozes,
    int? currentSnoozeCount,
    bool? isEnabled,
    bool? enabled,
  }) {
    final copied = AlarmModel(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      repeatDays: repeatDays ?? this.repeatDays,
      label: label ?? this.label,
      sound: sound ?? soundId ?? this.sound,
      volumeRamp: volumeRamp ?? this.volumeRamp,
      vibrate: vibrate ?? this.vibrate,
      gameType: gameType ?? this.gameType,
      difficulty: difficulty ?? this.difficulty,
      targetScore: targetScore ?? this.targetScore,
      allowSnooze: allowSnooze ?? this.allowSnooze,
      snoozeDurationMinutes:
          snoozeDurationMinutes ?? snoozeMinutes ?? this.snoozeDurationMinutes,
      maxSnoozes: maxSnoozes ?? this.maxSnoozes,
      currentSnoozeCount: currentSnoozeCount ?? this.currentSnoozeCount,
      isEnabled: isEnabled ?? enabled ?? this.isEnabled,
    );
    if (gameId != null) copied.gameId = gameId;
    return copied;
  }

  AlarmModel copy() => copyWith();

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'hour': hour,
    'minute': minute,
    'repeatDays': List<int>.of(repeatDays),
    'label': label,
    'sound': sound,
    'volumeRamp': volumeRamp,
    'vibrate': vibrate,
    'gameType': gameType,
    'difficulty': difficulty,
    'targetScore': targetScore,
    'allowSnooze': allowSnooze,
    'snoozeDurationMinutes': snoozeDurationMinutes,
    'maxSnoozes': maxSnoozes,
    'currentSnoozeCount': currentSnoozeCount,
    'isEnabled': isEnabled,
  };

  factory AlarmModel.fromJson(Map<String, dynamic> json) => AlarmModel(
    id: json['id'] as String?,
    hour: _asInt(json['hour'], 7).clamp(0, 23),
    minute: _asInt(json['minute'], 0).clamp(0, 59),
    repeatDays: (json['repeatDays'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<num>()
        .map((value) => value.toInt())
        .toList(),
    label: json['label'] as String? ?? 'New alarm',
    sound: json['sound'] as String? ?? 'Default',
    volumeRamp: json['volumeRamp'] as bool? ?? true,
    vibrate: json['vibrate'] as bool? ?? true,
    gameType: json['gameType'] as String? ?? 'Fruit Slash',
    difficulty: json['difficulty'] ?? 'Easy',
    targetScore: _asInt(json['targetScore'], 10).clamp(1, 1000000),
    allowSnooze: json['allowSnooze'] as bool? ?? true,
    snoozeDurationMinutes: _asInt(
      json['snoozeDurationMinutes'],
      10,
    ).clamp(1, 1440),
    maxSnoozes: _asInt(json['maxSnoozes'], 3).clamp(0, 100),
    currentSnoozeCount: _asInt(json['currentSnoozeCount'], 0).clamp(0, 100),
    isEnabled: json['isEnabled'] as bool? ?? true,
  );

  static int _asInt(Object? value, int fallback) => switch (value) {
    int number => number,
    num number => number.toInt(),
    String text => int.tryParse(text) ?? fallback,
    _ => fallback,
  };

  static List<int> _normaliseRepeatDays(Iterable<int> days) =>
      (days.where((day) => day >= 1 && day <= 7).toSet().toList()..sort());

  static String _normaliseDifficulty(Object value) {
    final label = value is Difficulty ? value.label : value.toString();
    return switch (label.toLowerCase()) {
      'difficulty.hard' || 'hard' => 'Hard',
      'difficulty.medium' || 'medium' => 'Medium',
      _ => 'Easy',
    };
  }

  static String _normaliseGameType(String value) => switch (value) {
    'fruit_slash' => 'Fruit Slash',
    'memory_match' => 'Memory Match',
    'math_sprint' => 'Math Sprint',
    'shake_it_off' => 'Shake It Off',
    'type_sprint' => 'Type Sprint',
    'puzzle_slide' => 'Puzzle Slide',
    _ => value,
  };

  static bool _setEquals(Set<int> first, Set<int> second) =>
      first.length == second.length && first.containsAll(second);
}
