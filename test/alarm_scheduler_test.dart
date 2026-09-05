import 'package:flutter_test/flutter_test.dart';
import 'package:playwayk/models/alarm.dart';
import 'package:playwayk/models/difficulty.dart';
import 'package:playwayk/services/alarm_scheduler.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(() {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Etc/UTC'));
  });

  Alarm alarm({required int hour, required int minute, List<int>? days}) {
    return Alarm(
      id: 'alarm-id',
      hour: hour,
      minute: minute,
      repeatDays: days ?? const <int>[],
      label: 'Wake up',
      gameId: 'fruit_slash',
      difficulty: Difficulty.medium,
    );
  }

  test('one-time alarms choose today when future and tomorrow when past', () {
    final now = tz.TZDateTime(tz.local, 2026, 7, 31, 8);

    expect(
      nextAlarmOccurrence(alarm(hour: 9, minute: 30), from: now),
      tz.TZDateTime(tz.local, 2026, 7, 31, 9, 30),
    );
    expect(
      nextAlarmOccurrence(alarm(hour: 7, minute: 30), from: now),
      tz.TZDateTime(tz.local, 2026, 8, 1, 7, 30),
    );
  });

  test('repeating alarms choose the next selected weekday', () {
    // Friday July 31, 2026. The next selected Monday is August 3.
    final now = tz.TZDateTime(tz.local, 2026, 7, 31, 8);
    final next = nextAlarmOccurrence(
      alarm(hour: 6, minute: 45, days: const <int>[1, 3]),
      from: now,
    );

    expect(next, tz.TZDateTime(tz.local, 2026, 8, 3, 6, 45));
    expect(next.weekday, DateTime.monday);
  });

  test('notification IDs are stable, positive, and alarm-specific', () {
    final first = notificationIdForAlarm('first-alarm');

    expect(first, notificationIdForAlarm('first-alarm'));
    expect(first, isNonNegative);
    expect(first, isNot(notificationIdForAlarm('second-alarm')));
  });
}
