import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'app_state.dart';
import 'models/alarm.dart';
import 'providers/alarm_provider.dart';
import 'routing/app_routes.dart';
import 'services/alarm_repository.dart';
import 'services/auth_service.dart';
import 'services/local_data_repository.dart';
import 'screens/alarm_editor_screen.dart';
import 'screens/authentication_screen.dart';
import 'screens/game_detail_screen.dart';
import 'screens/game_library_screen.dart';
import 'screens/game_play_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding/onboarding_flow.dart';
import 'screens/reliability_screen.dart';
import 'screens/ringing_screen.dart';
import 'screens/root_shell.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/success_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  final isSignedIn = ref.read(authServiceProvider).currentUser != null;
  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, _) => SplashScreen(
          destination: isSignedIn ? AppRoutes.alarms : AppRoutes.onboarding,
        ),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (_, _) => const OnboardingFlow(),
      ),
      GoRoute(
        path: AppRoutes.authentication,
        builder: (_, _) => const AuthenticationScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, navigationShell) =>
            RootShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.alarms,
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.games,
                builder: (_, _) => const GameLibraryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.stats,
                builder: (_, _) => const StatsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (_, _) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.newAlarm,
        builder: (_, routeState) {
          final data = routeState.extra as AlarmEditorRouteData?;
          return AlarmEditorScreen(
            alarm: data?.alarm ?? ref.read(appStateProvider).draftAlarm(),
            isNew: true,
          );
        },
      ),
      GoRoute(
        path: '/alarm/:id',
        builder: (_, routeState) {
          final data = routeState.extra as AlarmEditorRouteData?;
          final id = routeState.pathParameters['id']!;
          final alarm =
              data?.alarm ??
              ref.read(alarmRepositoryProvider).getById(id) ??
              ref.read(appStateProvider).draftAlarm();
          return AlarmEditorScreen(alarm: alarm, isNew: data?.isNew ?? false);
        },
      ),
      GoRoute(
        path: AppRoutes.gamePicker,
        builder: (_, _) => const GameLibraryScreen(pickMode: true),
      ),
      GoRoute(
        path: '/game/:id',
        builder: (_, routeState) {
          final game = ref
              .read(localDataRepositoryProvider)
              .gameById(routeState.pathParameters['id']!);
          final pickMode = routeState.uri.queryParameters['pick'] == 'true';
          return GameDetailScreen(
            game: game,
            onUse: () {
              if (!pickMode) {
                ref.read(appStateProvider.notifier).setDefaultGame(game.id);
              }
            },
          );
        },
      ),
      GoRoute(
        path: AppRoutes.reliability,
        builder: (_, _) => const ReliabilityScreen(),
      ),
      GoRoute(
        path: AppRoutes.ringing,
        pageBuilder: (_, routeState) {
          final alarm = _alarmForRoute(ref, routeState);
          return CustomTransitionPage<void>(
            key: routeState.pageKey,
            child: RingingScreen(alarm: alarm),
            transitionsBuilder: (_, animation, _, child) =>
                FadeTransition(opacity: animation, child: child),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.gamePlay,
        builder: (_, routeState) =>
            GamePlayScreen(alarm: _alarmForRoute(ref, routeState)),
      ),
      GoRoute(
        path: AppRoutes.success,
        builder: (_, routeState) {
          final data = routeState.extra! as SuccessRouteData;
          return SuccessScreen(alarm: data.alarm, finalScore: data.finalScore);
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

Alarm _alarmForRoute(Ref ref, GoRouterState routeState) {
  if (routeState.extra case final Alarm alarm) return alarm;
  final activeAlarm = ref.read(activeRingingAlarmProvider);
  if (activeAlarm != null) return activeAlarm;
  final alarms = ref.read(alarmRepositoryProvider).getAll();
  return alarms.isNotEmpty
      ? alarms.first
      : ref.read(appStateProvider).draftAlarm();
}
