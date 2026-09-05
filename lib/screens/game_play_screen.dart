import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../games/fruit_ninja/fruit_ninja_screen.dart';
import '../models/alarm.dart';
import '../models/wake_session.dart';
import '../providers/alarm_provider.dart';
import '../routing/app_routes.dart';
import '../services/alarm_scheduler.dart';
import '../services/local_data_repository.dart';

/// Owns the alarm-session handoff between the ringing flow and Fruit Ninja.
class GamePlayScreen extends ConsumerStatefulWidget {
  const GamePlayScreen({super.key, required this.alarm});

  final Alarm alarm;

  @override
  ConsumerState<GamePlayScreen> createState() => _GamePlayScreenState();
}

class _GamePlayScreenState extends ConsumerState<GamePlayScreen> {
  bool _dismissalHandled = false;
  late final DateTime _startedAt = DateTime.now();

  Future<void> _onAlarmDismissed() async {
    if (_dismissalHandled) return;
    _dismissalHandled = true;

    final dismissedAt = DateTime.now();
    await ref.read(alarmSchedulerProvider).handleAlarmDismissed(widget.alarm);
    final session = WakeSession(
      id: '${dismissedAt.microsecondsSinceEpoch}_${widget.alarm.id}',
      alarmId: widget.alarm.id,
      gameId: widget.alarm.gameId,
      difficulty: widget.alarm.difficultyLevel,
      score: widget.alarm.targetScore,
      targetScore: widget.alarm.targetScore,
      dismissedAt: dismissedAt,
      durationSeconds: dismissedAt.difference(_startedAt).inSeconds,
      snoozeCount: widget.alarm.currentSnoozeCount,
    );
    await ref.read(localDataRepositoryProvider).recordWakeSession(session);
    ref.read(activeRingingAlarmProvider.notifier).state = null;
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.pushReplacement(
        AppRoutes.success,
        extra: SuccessRouteData(
          alarm: widget.alarm,
          finalScore: widget.alarm.targetScore,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: FruitNinjaScreen(
          difficulty: widget.alarm.difficultyLevel,
          targetScore: widget.alarm.targetScore,
          onAlarmDismissed: _onAlarmDismissed,
        ),
      ),
    );
  }
}
