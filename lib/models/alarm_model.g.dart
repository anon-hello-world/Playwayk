// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'alarm_model.dart';

/// Hive adapter kept explicit so existing field IDs remain migration-safe.
class AlarmModelAdapter extends TypeAdapter<AlarmModel> {
  @override
  final int typeId = 0;

  @override
  AlarmModel read(BinaryReader reader) {
    final fieldCount = reader.readByte();
    final fields = <int, dynamic>{
      for (var index = 0; index < fieldCount; index++)
        reader.readByte(): reader.read(),
    };

    // Earlier builds stored a Difficulty index and a game ID at fields 9/8.
    final storedDifficulty = fields[9];
    final difficulty = storedDifficulty is int
        ? Difficulty
              .values[storedDifficulty.clamp(0, Difficulty.values.length - 1)]
              .label
        : storedDifficulty as String? ?? 'Easy';
    final legacyTarget = Difficulty.values
        .firstWhere(
          (value) => value.label == difficulty,
          orElse: () => Difficulty.easy,
        )
        .targetScore;

    final alarm = AlarmModel(
      id: fields[0] as String?,
      hour: fields[1] as int? ?? 7,
      minute: fields[2] as int? ?? 0,
      repeatDays: (fields[3] as List<dynamic>?)?.cast<int>() ?? const <int>[],
      label: fields[4] as String? ?? 'New alarm',
      sound: fields[5] as String? ?? 'Default',
      volumeRamp: fields[6] as bool? ?? true,
      vibrate: fields[7] as bool? ?? true,
      gameType: fields[8] as String? ?? 'Fruit Slash',
      difficulty: difficulty,
      allowSnooze: fields[10] as bool? ?? true,
      snoozeDurationMinutes: fields[11] as int? ?? 10,
      maxSnoozes: fields[12] as int? ?? 3,
      isEnabled: fields[13] as bool? ?? true,
      targetScore: fields[14] as int? ?? legacyTarget,
      currentSnoozeCount: fields[15] as int? ?? 0,
    );
    // Convert legacy catalogue IDs to the requested human-readable gameType.
    alarm.gameId = alarm.gameType;
    return alarm;
  }

  @override
  void write(BinaryWriter writer, AlarmModel alarm) {
    writer
      ..writeByte(16)
      ..writeByte(0)
      ..write(alarm.id)
      ..writeByte(1)
      ..write(alarm.hour)
      ..writeByte(2)
      ..write(alarm.minute)
      ..writeByte(3)
      ..write(alarm.repeatDays)
      ..writeByte(4)
      ..write(alarm.label)
      ..writeByte(5)
      ..write(alarm.sound)
      ..writeByte(6)
      ..write(alarm.volumeRamp)
      ..writeByte(7)
      ..write(alarm.vibrate)
      ..writeByte(8)
      ..write(alarm.gameType)
      ..writeByte(9)
      ..write(alarm.difficulty)
      ..writeByte(10)
      ..write(alarm.allowSnooze)
      ..writeByte(11)
      ..write(alarm.snoozeDurationMinutes)
      ..writeByte(12)
      ..write(alarm.maxSnoozes)
      ..writeByte(13)
      ..write(alarm.isEnabled)
      ..writeByte(14)
      ..write(alarm.targetScore)
      ..writeByte(15)
      ..write(alarm.currentSnoozeCount);
  }
}
