import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/alarm_model.dart';
import 'alarm_service.dart';

export '../providers/alarm_provider.dart'
    show alarmBoxProvider, alarmListProvider;
export 'alarm_service.dart' show alarmBoxName;

const String alarmSnoozeBoxName = 'alarm_snooze_counts';

/// Opens the local boxes used by alarms. Call once before creating providers.
Future<void> initializeAlarmStorage() async {
  await Hive.initFlutter();
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(AlarmModelAdapter());
  }
  final alarmBox = await Hive.openBox<AlarmModel>(alarmBoxName);
  // Kept open for seamless upgrades from builds that stored snooze counters
  // separately. New code persists the count on AlarmModel itself.
  final legacySnoozes = await Hive.openBox<int>(alarmSnoozeBoxName);
  for (final alarm in alarmBox.values.toList(growable: false)) {
    final legacyCount = legacySnoozes.get(alarm.id, defaultValue: 0) ?? 0;
    if (alarm.currentSnoozeCount == 0 && legacyCount > 0) {
      await alarmBox.put(
        alarm.id,
        alarm.copyWith(currentSnoozeCount: legacyCount),
      );
    }
  }
}

/// Minimal Hive-backed alarm CRUD.
class AlarmRepository {
  AlarmRepository(this._box);

  final Box<AlarmModel> _box;

  List<AlarmModel> getAll() =>
      _box.values.map((alarm) => alarm.copyWith()).toList(growable: false);

  AlarmModel? getById(String id) => _box.get(id)?.copyWith();

  Future<void> save(AlarmModel alarm) => _box.put(alarm.id, alarm.copyWith());

  Future<void> delete(String id) => _box.delete(id);

  Future<void> toggleEnabled(String id, bool enabled) async {
    final alarm = getById(id);
    if (alarm == null) return;
    await save(alarm.copyWith(enabled: enabled));
  }

  Stream<BoxEvent> watch() => _box.watch();
}

final alarmRepositoryProvider = Provider<AlarmRepository>((ref) {
  return AlarmRepository(Hive.box<AlarmModel>(alarmBoxName));
});
