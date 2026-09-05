import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:hive/hive.dart';

import '../models/alarm_model.dart';
import '../services/alarm_service.dart';

/// Storage is opened in main before the root ProviderContainer is created.
final alarmBoxProvider = Provider<Box<AlarmModel>>((ref) {
  return Hive.box<AlarmModel>(alarmBoxName);
});

final alarmListProvider = NotifierProvider<AlarmListNotifier, List<AlarmModel>>(
  AlarmListNotifier.new,
);

class AlarmListNotifier extends Notifier<List<AlarmModel>> {
  StreamSubscription<BoxEvent>? _subscription;

  Box<AlarmModel> get _box => ref.read(alarmBoxProvider);

  @override
  List<AlarmModel> build() {
    _subscription = _box.watch().listen((_) => _reload());
    ref.onDispose(() => _subscription?.cancel());
    return _snapshot();
  }

  List<AlarmModel> _snapshot() =>
      _box.values.map((alarm) => alarm.copy()).toList(growable: false);

  void _reload() => state = _snapshot();

  Future<void> addAlarm(AlarmModel alarm) => saveAlarm(alarm);

  Future<void> saveAlarm(AlarmModel alarm) async {
    final saved = alarm.copyWith(currentSnoozeCount: 0);
    await _box.put(saved.id, saved);
    if (saved.isEnabled) {
      await ref.read(alarmServiceProvider).scheduleAlarm(saved);
    } else {
      await ref.read(alarmServiceProvider).cancelAlarm(saved.id);
    }
  }

  Future<void> toggleEnabled(String alarmId, bool isEnabled) async {
    final alarm = _box.get(alarmId);
    if (alarm == null) return;
    final updated = alarm.copyWith(isEnabled: isEnabled, currentSnoozeCount: 0);
    await _box.put(updated.id, updated);
    if (isEnabled) {
      await ref.read(alarmServiceProvider).scheduleAlarm(updated);
    } else {
      await ref.read(alarmServiceProvider).cancelAlarm(updated.id);
    }
  }

  Future<void> deleteAlarm(String alarmId) async {
    await ref.read(alarmServiceProvider).cancelAlarm(alarmId);
    await _box.delete(alarmId);
  }
}

/// The notification entry point sets this before navigating to `/ringing`.
final activeRingingAlarmProvider = StateProvider<AlarmModel?>((ref) => null);
