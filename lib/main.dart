import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import 'app_router.dart';
import 'app_state.dart';
import 'firebase_options.dart';
import 'providers/alarm_provider.dart';
import 'routing/app_routes.dart';
import 'services/alarm_repository.dart';
import 'services/alarm_scheduler.dart';
import 'services/local_data_repository.dart';
import 'theme/app_text.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await initializeAlarmStorage();
  await initializeLocalDataStorage();

  final container = ProviderContainer();
  final scheduler = container.read(alarmSchedulerProvider);
  await scheduler.init();
  await scheduler.rescheduleAll();

  runApp(
    UncontrolledProviderScope(container: container, child: const PlaywaykApp()),
  );
}

class PlaywaykApp extends ConsumerStatefulWidget {
  const PlaywaykApp({super.key});

  @override
  ConsumerState<PlaywaykApp> createState() => _PlaywaykAppState();
}

class _PlaywaykAppState extends ConsumerState<PlaywaykApp> {
  StreamSubscription<String>? _alarmTapSubscription;
  StreamSubscription<String>? _alarmStopSubscription;

  @override
  void initState() {
    super.initState();
    // Widget tests can render onboarding without opening native storage.
    if (!Hive.isBoxOpen(alarmBoxName)) return;

    final scheduler = ref.read(alarmSchedulerProvider);
    _alarmTapSubscription = scheduler.alarmTaps.listen(_openAlarm);
    _alarmStopSubscription = scheduler.alarmStops.listen(_closeStoppedAlarm);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final alarmId = scheduler.takePendingLaunchAlarmId();
      if (alarmId != null) _openAlarm(alarmId);
    });
  }

  void _openAlarm(String alarmId) {
    final alarm = ref.read(alarmRepositoryProvider).getById(alarmId);
    if (alarm == null || !alarm.enabled) return;
    ref.read(activeRingingAlarmProvider.notifier).state = alarm;
    ref.read(appRouterProvider).go(AppRoutes.ringing, extra: alarm);
  }

  void _closeStoppedAlarm(String alarmId) {
    final activeAlarm = ref.read(activeRingingAlarmProvider);
    if (activeAlarm?.id != alarmId) return;
    ref.read(activeRingingAlarmProvider.notifier).state = null;
    ref.read(appRouterProvider).go(AppRoutes.alarms);
  }

  @override
  void dispose() {
    _alarmTapSubscription?.cancel();
    _alarmStopSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(
      appStateProvider.select((state) => state.themeMode),
    );
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'playwayk',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: PwTheme.light(),
      darkTheme: PwTheme.dark(),
      routerConfig: router,
    );
  }
}
