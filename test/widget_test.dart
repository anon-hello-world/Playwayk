import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:lottie/lottie.dart';

import 'package:playwayk/app_router.dart';
import 'package:playwayk/app_state.dart';
import 'package:playwayk/main.dart';
import 'package:playwayk/models/alarm.dart';
import 'package:playwayk/models/alarm_permission_status.dart';
import 'package:playwayk/models/auth_user.dart';
import 'package:playwayk/models/difficulty.dart';
import 'package:playwayk/models/wake_session.dart';
import 'package:playwayk/providers/alarm_provider.dart';
import 'package:playwayk/routing/app_routes.dart';
import 'package:playwayk/screens/settings_screen.dart';
import 'package:playwayk/screens/authentication_screen.dart';
import 'package:playwayk/screens/home_screen.dart';
import 'package:playwayk/services/alarm_repository.dart';
import 'package:playwayk/services/alarm_service.dart';
import 'package:playwayk/services/auth_service.dart';
import 'package:playwayk/services/local_data_repository.dart';
import 'package:playwayk/theme/app_text.dart';
import 'package:playwayk/theme/tokens.dart';
import 'package:playwayk/widgets/art_placeholder.dart';
import 'package:playwayk/widgets/pw_buttons.dart';
import 'package:playwayk/widgets/pw_toggle.dart';
import 'package:playwayk/widgets/time_wheel_picker.dart';

Future<void> _finishSplash(WidgetTester tester) async {
  for (var i = 0; i < 22; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late Directory hiveDirectory;

  setUpAll(() async {
    hiveDirectory = await Directory.systemTemp.createTemp('playwayk_test_');
    Hive.init(hiveDirectory.path);
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(AlarmAdapter());
    await Hive.openBox<Alarm>(alarmBoxName);
    await Hive.openBox<int>(alarmSnoozeBoxName);
    await initializeLocalDataStorage();
  });

  tearDown(() async {
    await Hive.box<Alarm>(alarmBoxName).clear();
    await Hive.box<int>(alarmSnoozeBoxName).clear();
    await Hive.box<dynamic>(wakeHistoryBoxName).clear();
  });

  tearDownAll(() async {
    await Hive.close();
    await hiveDirectory.delete(recursive: true);
  });

  testWidgets('app shows branded splash before onboarding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: PlaywaykApp()));

    expect(
      find.image(const AssetImage('assets/logo/playwayk_logo.png')),
      findsOneWidget,
    );
    expect(find.text('Play To Wake'), findsNothing);

    await tester.pump(const Duration(milliseconds: 520));
    final partialTagline = tester.widget<Text>(
      find.byKey(const ValueKey('splash-tagline')),
    );
    expect(partialTagline.data, isNotEmpty);
    expect(partialTagline.data, isNot('Play To Wake'));

    await _finishSplash(tester);
    expect(find.text('playwayk'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('time picker offers every minute from 00 through 59', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TimeWheelPicker(hour: 7, minute: 58, onChanged: (_, _) {}),
        ),
      ),
    );

    final picker = tester.widget<TimeWheelPicker>(find.byType(TimeWheelPicker));
    expect(picker.minuteStep, 1);
    expect(find.text('58'), findsOneWidget);
    expect(find.text('59'), findsOneWidget);
  });

  testWidgets('returning users route directly to authentication', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: PlaywaykApp()));
    await _finishSplash(tester);

    await tester.tap(find.text('I already have an account'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue without an account'), findsNothing);
  });

  testWidgets('authentication methods follow the current mobile platform', (
    WidgetTester tester,
  ) async {
    final service = _FakeAuthService();
    var completions = 0;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    Future<void> pumpFor(TargetPlatform platform) async {
      debugDefaultTargetPlatformOverride = platform;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authServiceProvider.overrideWithValue(service)],
          child: MaterialApp(
            theme: ThemeData(platform: platform),
            home: Scaffold(
              body: AuthButtons(
                key: ValueKey(platform),
                onAuthenticated: () async => completions += 1,
              ),
            ),
          ),
        ),
      );
    }

    await pumpFor(TargetPlatform.android);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsNothing);

    await pumpFor(TargetPlatform.iOS);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue with Apple'), findsOneWidget);

    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(service.googleSignInCount, 1);
    expect(completions, 1);

    await tester.tap(find.text('Continue with Apple'));
    await tester.pumpAndSettle();
    expect(service.appleSignInCount, 1);
    expect(completions, 2);
    debugDefaultTargetPlatformOverride = null;
  });

  test('Riverpod settings controller publishes immutable state updates', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final initial = container.read(appStateProvider);
    container
        .read(appStateProvider.notifier)
        .setDefaultDifficulty(Difficulty.easy);
    container.read(appStateProvider.notifier).setTheme(ThemeMode.light);

    final updated = container.read(appStateProvider);
    expect(updated, isNot(same(initial)));
    expect(updated.defaultDifficulty, Difficulty.easy);
    expect(updated.themeMode, ThemeMode.light);
  });

  test(
    'Hive alarm repository saves, toggles, and deletes local alarms',
    () async {
      final repository = AlarmRepository(Hive.box<Alarm>(alarmBoxName));
      final alarm = Alarm(
        hour: 6,
        minute: 30,
        repeatDays: const <int>[1, 3, 5],
        label: 'Gym',
        gameId: 'fruit_slash',
        difficulty: Difficulty.hard,
      );

      await repository.save(alarm);
      expect(repository.getById(alarm.id)?.difficulty, 'Hard');
      expect(repository.getById(alarm.id)?.difficultyLevel, Difficulty.hard);
      expect(repository.getById(alarm.id)?.repeatDays, <int>[1, 3, 5]);

      await repository.toggleEnabled(alarm.id, false);
      expect(repository.getById(alarm.id)?.enabled, isFalse);

      await repository.delete(alarm.id);
      expect(repository.getById(alarm.id), isNull);
    },
  );

  test(
    'snooze schedules the selected delay and survives rescheduling',
    () async {
      const channel = MethodChannel('playwayk_test_snooze');
      final calls = <MethodCall>[];
      String? scheduledAlarmId;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            if (call.method == 'getScheduledAlarmIds') {
              return scheduledAlarmId == null
                  ? <String>[]
                  : <String>[scheduledAlarmId!];
            }
            if (call.method == 'scheduleAlarm') {
              scheduledAlarmId = (call.arguments as Map)['alarmId'] as String;
            }
            return null;
          });
      addTearDown(() async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final alarm = Alarm(
        hour: 6,
        minute: 45,
        snoozeDurationMinutes: 7,
        maxSnoozes: 3,
      );
      final box = Hive.box<Alarm>(alarmBoxName);
      await box.put(alarm.id, alarm);
      final service = AlarmService(
        alarmBox: box,
        platformChannel: channel,
        targetPlatform: TargetPlatform.android,
      );
      addTearDown(service.dispose);

      final before = DateTime.now().millisecondsSinceEpoch;
      expect(await service.snoozeAlarm(alarm), isTrue);
      final after = DateTime.now().millisecondsSinceEpoch;

      final scheduleCall = calls.lastWhere(
        (call) => call.method == 'scheduleAlarm',
      );
      final arguments = scheduleCall.arguments as Map;
      final triggerAt = arguments['triggerAtMillis'] as int;
      const snoozeDelay = Duration(minutes: 7);
      expect(
        triggerAt,
        inInclusiveRange(
          before + snoozeDelay.inMilliseconds,
          after + snoozeDelay.inMilliseconds,
        ),
      );
      expect(box.get(alarm.id)?.currentSnoozeCount, 1);

      final schedulesBeforeRestart = calls
          .where((call) => call.method == 'scheduleAlarm')
          .length;
      await service.rescheduleAll();
      expect(
        calls.where((call) => call.method == 'scheduleAlarm').length,
        schedulesBeforeRestart,
      );
    },
  );

  test('local Poppins is applied to custom and themed text', () {
    expect(PwText.body(PwColors.textPrimary).fontFamily, 'Poppins');
    expect(PwText.display(42).fontFamily, 'Poppins');
    expect(PwTheme.dark().textTheme.bodyMedium!.fontFamily, 'Poppins');
    expect(PwTheme.light().textTheme.titleLarge!.fontFamily, 'Poppins');
  });

  test('home greeting follows morning, afternoon, and night boundaries', () {
    expect(homeGreetingForHour(0), 'GOOD NIGHT');
    expect(homeGreetingForHour(5), 'GOOD NIGHT');
    expect(homeGreetingForHour(6), 'GOOD MORNING');
    expect(homeGreetingForHour(11), 'GOOD MORNING');
    expect(homeGreetingForHour(12), 'GOOD AFTERNOON');
    expect(homeGreetingForHour(17), 'GOOD AFTERNOON');
    expect(homeGreetingForHour(18), 'GOOD NIGHT');
    expect(homeGreetingForHour(23), 'GOOD NIGHT');
  });

  testWidgets('router exposes the tab and editor routes', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PlaywaykApp(),
      ),
    );

    final router = container.read(appRouterProvider);
    router.go(AppRoutes.alarms);
    await tester.pumpAndSettle();
    expect(find.text('Alarms'), findsWidgets);

    router.go(AppRoutes.settings);
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);

    router.push(AppRoutes.newAlarm);
    await tester.pumpAndSettle();
    expect(find.text('New alarm'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Games and Stats fit a 390x844 phone viewport', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PlaywaykApp(),
      ),
    );

    final router = container.read(appRouterProvider);
    router.go(AppRoutes.alarms);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    router.go(AppRoutes.games);
    await tester.pumpAndSettle();
    expect(find.byType(GameArtwork), findsNWidgets(6));
    expect(find.text('Coming soon'), findsNWidgets(5));
    expect(tester.takeException(), isNull);

    router.go(AppRoutes.stats);
    await tester.pumpAndSettle();
    expect(find.text('Wake times'), findsOneWidget);
    expect(find.textContaining('No wake times yet'), findsOneWidget);
    expect(tester.takeException(), isNull);

    router.go(AppRoutes.settings);
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    expect(tester.takeException(), isNull);

    router.push(AppRoutes.newAlarm);
    await tester.pumpAndSettle();
    expect(find.text('New alarm'), findsWidgets);
  });

  testWidgets('ringing screen exposes game-gated dismissal and snooze', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final alarm = Alarm(
      id: 'ringing-test',
      hour: 7,
      minute: 0,
      label: 'New alarm',
      gameType: 'Fruit Slash',
      difficulty: 'Easy',
      targetScore: 10,
      volumeRamp: false,
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PlaywaykApp(),
      ),
    );
    final router = container.read(appRouterProvider);
    container.read(activeRingingAlarmProvider.notifier).state = alarm;
    router.go(AppRoutes.ringing, extra: alarm);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('SLIDE TO PLAY TO STOP'), findsOneWidget);
    expect(find.byType(PwSlideToPlay), findsOneWidget);
    expect(find.text('Fruit Slash • Easy (Score 10)'), findsOneWidget);
    expect(find.bySemanticsLabel('Playwayk'), findsOneWidget);
    expect(find.text('Snooze'), findsOneWidget);
    expect(tester.takeException(), isNull);

    router.go(AppRoutes.alarms);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  });

  test('wake sessions are persisted and produce real statistics', () async {
    final repository = LocalDataRepository(
      Hive.box<dynamic>(gameCatalogBoxName),
      Hive.box<dynamic>(wakeHistoryBoxName),
    );
    final now = DateTime.now();
    final session = WakeSession(
      id: 'wake-session-test',
      alarmId: 'alarm-test',
      gameId: 'fruit_slash',
      difficulty: Difficulty.medium,
      score: 25,
      targetScore: 25,
      dismissedAt: now,
      durationSeconds: 42,
      snoozeCount: 1,
    );

    await repository.recordWakeSession(session);

    expect(repository.wakeHistory.single.id, session.id);
    final summary = WakeHistorySummary.fromSessions(repository.wakeHistory);
    expect(summary.currentStreak, 1);
    expect(summary.longestStreak, 1);
    expect(summary.averageDismissSeconds, 42);
    expect(summary.totalSnoozes, 1);
  });

  testWidgets('slide to play resets short drags and completes only once', (
    tester,
  ) async {
    var completions = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 338,
              child: PwSlideToPlay(
                subtitle: 'Fruit Slash · 10 points',
                onCompleted: () => completions += 1,
              ),
            ),
          ),
        ),
      ),
    );

    final sliderRect = tester.getRect(find.byType(PwSlideToPlay));
    var gesture = await tester.startGesture(
      Offset(sliderRect.left + 42, sliderRect.center.dy),
    );
    await gesture.moveBy(const Offset(90, 0));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 300));
    expect(completions, 0);

    gesture = await tester.startGesture(
      Offset(sliderRect.left + 42, sliderRect.center.dy),
    );
    await gesture.moveBy(const Offset(280, 0));
    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(completions, 1);

    gesture = await tester.startGesture(
      Offset(sliderRect.left + 42, sliderRect.center.dy),
    );
    await gesture.moveBy(const Offset(280, 0));
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 300));
    expect(completions, 1);
  });

  testWidgets('success screen uses flame art and redesigned day button', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final alarm = Alarm(
      id: 'success-test',
      hour: 7,
      minute: 0,
      gameType: 'Fruit Slash',
      difficulty: 'Easy',
      targetScore: 10,
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PlaywaykApp(),
      ),
    );
    container
        .read(appRouterProvider)
        .go(
          AppRoutes.success,
          extra: SuccessRouteData(alarm: alarm, finalScore: 14),
        );
    await tester.pumpAndSettle();

    expect(
      find.image(const AssetImage('assets/images/flame.png')),
      findsOneWidget,
    );
    expect(find.text('FINAL SCORE'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    expect(find.text('Start my day'), findsOneWidget);
    expect(find.byIcon(Icons.wb_sunny_rounded), findsOneWidget);

    await tester.tap(find.text('Start my day'));
    await tester.pumpAndSettle();
    expect(find.text('Alarms'), findsWidgets);
  });

  testWidgets('settings opens support links and separates account actions', (
    tester,
  ) async {
    final opened = <Uri>[];
    final container = ProviderContainer(
      overrides: [
        settingsUriLauncherProvider.overrideWithValue((uri) async {
          opened.add(uri);
          return true;
        }),
        alarmPermissionStatusProvider.overrideWith(
          (ref) async => const AlarmPermissionStatus(
            notificationsAllowed: true,
            exactAlarmsAllowed: true,
            fullScreenIntentAllowed: true,
            batteryOptimizationDisabled: true,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PlaywaykApp(),
      ),
    );
    container.read(appRouterProvider).go(AppRoutes.settings);
    await tester.pumpAndSettle();

    for (final label in <String>[
      'Contact us',
      'Help us improve',
      'Privacy Policy',
      'Terms & Conditions',
    ]) {
      await tester.scrollUntilVisible(
        find.text(label),
        260,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text(label));
      await tester.pump();
    }

    expect(opened, hasLength(4));
    expect(opened[0].scheme, 'mailto');
    expect(opened[0].path, 'contact@orbitlabbs.com');
    expect(opened[1].query, contains('Playwayk%20feedback'));
    expect(opened[2], Uri.parse('https://orbitlabbs.com/privacy/'));
    expect(opened[3], Uri.parse('https://orbitlabbs.com/terms/'));

    await tester.scrollUntilVisible(
      find.text('Sign out'),
      260,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('ACCOUNT'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
    expect(find.text('Delete account'), findsOneWidget);

    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    expect(find.text('Delete account?'), findsOneWidget);
    expect(find.textContaining('No alarms or local data'), findsOneWidget);
  });

  testWidgets(
    'settings shows live Android permissions without reliability row',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          alarmPermissionStatusProvider.overrideWith(
            (ref) async => const AlarmPermissionStatus(
              notificationsAllowed: false,
              exactAlarmsAllowed: true,
              fullScreenIntentAllowed: false,
              batteryOptimizationDisabled: false,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const PlaywaykApp(),
        ),
      );
      container.read(appRouterProvider).go(AppRoutes.settings);
      await tester.pumpAndSettle();

      expect(find.text('PERMISSIONS'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Exact alarms'), findsOneWidget);
      expect(find.text('Full-screen alarms'), findsOneWidget);
      expect(find.text('Battery optimization'), findsOneWidget);
      expect(find.text('Alarm reliability check'), findsNothing);
      expect(find.text('Open welcome page'), findsNothing);
      expect(find.text('Sound & vibration'), findsNothing);
      final permissionToggles = tester
          .widgetList<PwToggle>(find.byType(PwToggle))
          .take(4)
          .map((toggle) => toggle.value);
      expect(permissionToggles, <bool>[false, true, false, false]);
    },
  );

  testWidgets('settings shows Firebase identity and copies the UID', (
    tester,
  ) async {
    final service = _FakeAuthService(user: _FakeAuthService.signedInUser);
    final copiedValues = <String>[];
    final container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(service),
        settingsClipboardWriterProvider.overrideWithValue((value) async {
          copiedValues.add(value);
        }),
        alarmPermissionStatusProvider.overrideWith(
          (ref) async => const AlarmPermissionStatus(
            notificationsAllowed: true,
            exactAlarmsAllowed: true,
            fullScreenIntentAllowed: true,
            batteryOptimizationDisabled: true,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PlaywaykApp(),
      ),
    );
    container.read(appRouterProvider).go(AppRoutes.settings);
    await tester.pumpAndSettle();

    expect(find.text('Playwayk Tester'), findsOneWidget);
    expect(find.text('UID: firebase-user'), findsOneWidget);
    expect(find.byIcon(Icons.copy_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.copy_rounded));
    await tester.pump(const Duration(milliseconds: 100));
    expect(copiedValues, ['firebase-user']);
    expect(find.text('User ID copied'), findsOneWidget);
  });

  testWidgets('settings sign out calls Firebase auth and returns to sign in', (
    tester,
  ) async {
    final service = _FakeAuthService(user: _FakeAuthService.signedInUser);
    final container = ProviderContainer(
      overrides: [authServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PlaywaykApp(),
      ),
    );
    container.read(appRouterProvider).go(AppRoutes.settings);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Sign out'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -140));
    await tester.pump();

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(service.signOutCount, 1);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('settings confirms and deletes the Firebase account', (
    tester,
  ) async {
    final service = _FakeAuthService(user: _FakeAuthService.signedInUser);
    final container = ProviderContainer(
      overrides: [authServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PlaywaykApp(),
      ),
    );
    container.read(appRouterProvider).go(AppRoutes.settings);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Delete account'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -160));
    await tester.pump();

    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete account'));
    await tester.pumpAndSettle();

    expect(service.deleteAccountCount, 1);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('alarms greeting uses the Firebase profile name', (tester) async {
    final service = _FakeAuthService(user: _FakeAuthService.signedInUser);
    final container = ProviderContainer(
      overrides: [authServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PlaywaykApp(),
      ),
    );
    container.read(appRouterProvider).go(AppRoutes.alarms);
    await tester.pumpAndSettle();

    expect(find.textContaining('PLAYWAYK'), findsOneWidget);
  });

  testWidgets('settings reports a link launch failure', (tester) async {
    final container = ProviderContainer(
      overrides: [
        settingsUriLauncherProvider.overrideWithValue((_) async => false),
        alarmPermissionStatusProvider.overrideWith(
          (ref) async => const AlarmPermissionStatus(
            notificationsAllowed: true,
            exactAlarmsAllowed: true,
            fullScreenIntentAllowed: true,
            batteryOptimizationDisabled: true,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PlaywaykApp(),
      ),
    );
    container.read(appRouterProvider).go(AppRoutes.settings);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Contact us'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -80));
    await tester.pump();
    await tester.tap(find.text('Contact us'));
    await tester.pump();

    expect(
      find.text('Could not open this link. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('reliability renders live required and advisory statuses', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        alarmPermissionStatusProvider.overrideWith(
          (ref) async => const AlarmPermissionStatus(
            notificationsAllowed: false,
            exactAlarmsAllowed: true,
            fullScreenIntentAllowed: false,
            batteryOptimizationDisabled: false,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PlaywaykApp(),
      ),
    );
    container.read(appRouterProvider).go(AppRoutes.reliability);
    await tester.pumpAndSettle();

    expect(find.text('Notifications & sound'), findsOneWidget);
    expect(find.text('Exact alarms'), findsOneWidget);
    expect(find.text('Full-screen alarms'), findsOneWidget);
    expect(find.text('Battery optimization'), findsOneWidget);
    expect(find.textContaining('2 required permissions need'), findsOneWidget);
    expect(find.text('Fix'), findsNWidgets(3));
  });

  testWidgets('onboarding game picker renders all uploaded logos', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: PlaywaykApp()));
    await _finishSplash(tester);

    await tester.tap(find.text('Get started'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(Lottie), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(GameArtwork), findsAtLeastNWidgets(2));
    expect(find.byType(Image), findsAtLeastNWidgets(2));
    await tester.drag(find.byType(ListView), const Offset(-900, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Puzzle Slide'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('onboarding difficulty cards fit a short phone viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const PlaywaykApp(),
      ),
    );
    await _finishSplash(tester);

    await tester.tap(find.text('Get started'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Continue'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Use Fruit Slash'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // The redesigned difficulty step must remain usable on shorter phones.
    tester.view.physicalSize = const Size(390, 700);
    await tester.pump();

    expect(find.text('Pick your difficulty'), findsOneWidget);
    expect(find.text('Easy'), findsOneWidget);
    expect(find.text('Medium'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Easy'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(container.read(appStateProvider).defaultDifficulty, Difficulty.easy);

    await tester.drag(find.byType(ListView), const Offset(0, -320));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Hard'), findsOneWidget);
    expect(find.text('Unlock with Premium'), findsNothing);
    await tester.tap(find.text('Hard'));
    await tester.pump();
    expect(container.read(appStateProvider).defaultDifficulty, Difficulty.hard);
    expect(tester.takeException(), isNull);
  });
}

class _FakeAuthService implements AuthService {
  _FakeAuthService({AuthUser? user}) : _user = user;

  AuthUser? _user;
  int googleSignInCount = 0;
  int appleSignInCount = 0;
  int signOutCount = 0;
  int deleteAccountCount = 0;

  static const signedInUser = AuthUser(
    id: 'firebase-user',
    displayName: 'Playwayk Tester',
    email: 'tester@example.com',
    providerIds: {'google.com'},
  );

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> authStateChanges() => Stream.value(_user);

  @override
  Future<AuthUser> signInWithApple() async {
    appleSignInCount += 1;
    return _user = signedInUser;
  }

  @override
  Future<AuthUser> signInWithGoogle() async {
    googleSignInCount += 1;
    return _user = signedInUser;
  }

  @override
  Future<void> signOut() async {
    signOutCount += 1;
    _user = null;
  }

  @override
  Future<void> deleteAccount() async {
    deleteAccountCount += 1;
    _user = null;
  }
}
