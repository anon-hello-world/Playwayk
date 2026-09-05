import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playwayk/models/alarm_model.dart';
import 'package:playwayk/services/alarm_service.dart';

void main() {
  test('AlarmModel exposes the editor defaults and formatted time', () {
    final alarm = AlarmModel(hour: 7, minute: 0);

    expect(alarm.id, isNotEmpty);
    expect(alarm.formattedTime, '7:00 AM');
    expect(alarm.label, 'New alarm');
    expect(alarm.sound, 'Default');
    expect(alarm.volumeRamp, isTrue);
    expect(alarm.vibrate, isTrue);
    expect(alarm.gameType, 'Fruit Slash');
    expect(alarm.difficulty, 'Easy');
    expect(alarm.targetScore, 10);
    expect(alarm.allowSnooze, isTrue);
    expect(alarm.snoozeDurationMinutes, 10);
    expect(alarm.maxSnoozes, 3);
    expect(alarm.currentSnoozeCount, 0);
    expect(alarm.isEnabled, isTrue);
  });

  test('JSON round-trip retains every persisted alarm field', () {
    final alarm = AlarmModel(
      id: 'json-alarm',
      hour: 23,
      minute: 58,
      repeatDays: const <int>[7, 1, 1, 9],
      label: 'Early flight',
      sound: 'Radar',
      volumeRamp: false,
      vibrate: false,
      gameType: 'Fruit Slash',
      difficulty: 'Hard',
      targetScore: 42,
      allowSnooze: false,
      snoozeDurationMinutes: 15,
      maxSnoozes: 1,
      currentSnoozeCount: 1,
      isEnabled: false,
    );

    final restored = AlarmModel.fromJson(
      jsonDecode(jsonEncode(alarm.toJson())) as Map<String, dynamic>,
    );

    expect(restored.toJson(), alarm.toJson());
    expect(restored.repeatDays, <int>[1, 7]);
    expect(restored.formattedTime, '11:58 PM');
  });

  test('copyWith preserves identity and updates snooze lifecycle', () {
    final alarm = AlarmModel(id: 'copy-alarm');
    final snoozed = alarm.copyWith(currentSnoozeCount: 2);

    expect(snoozed.id, alarm.id);
    expect(snoozed.currentSnoozeCount, 2);
    expect(snoozed.remainingSnoozes, 1);
    expect(snoozed.canSnooze, isTrue);
    expect(snoozed.copyWith(currentSnoozeCount: 3).canSnooze, isFalse);
  });

  test('notification payload is JSON and accepts legacy raw IDs', () {
    final payload = alarmPayload('alarm-123');

    expect(jsonDecode(payload), <String, dynamic>{'alarmId': 'alarm-123'});
    expect(alarmIdFromPayload(payload), 'alarm-123');
    expect(alarmIdFromPayload('legacy-alarm'), 'legacy-alarm');
    expect(alarmIdFromPayload(null), isNull);
  });
}
