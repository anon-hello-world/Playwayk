import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/alarm.dart';
import '../models/auth_user.dart';
import '../models/wake_session.dart';
import '../routing/app_routes.dart';
import '../services/auth_service.dart';
import '../services/local_data_repository.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

/// Board 05 · Success. Sunrise amber replaces night plum — the only warm
/// gradient in the app.
class SuccessScreen extends ConsumerWidget {
  const SuccessScreen({
    super.key,
    required this.alarm,
    required this.finalScore,
  });

  final Alarm alarm;
  final int finalScore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref
        .watch(wakeHistoryProvider)
        .when(
          data: (sessions) => sessions,
          error: (_, _) => ref.read(localDataRepositoryProvider).wakeHistory,
          loading: () => ref.read(localDataRepositoryProvider).wakeHistory,
        );
    final summary = WakeHistorySummary.fromSessions(history);
    final authUser =
        ref.watch(authStateProvider).whenOrNull(data: (user) => user) ??
        ref.read(authServiceProvider).currentUser;
    final now = DateTime.now();
    final h12 = now.hour % 12 == 0 ? 12 : now.hour % 12;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -1),
            radius: 1.1,
            colors: [Color(0xFF5C2A0E), Color(0xFF2A1020), PwColors.bgBase],
            stops: [0, 0.45, 1],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 40, 28, 34),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_weekday(now.weekday)} · YOU MADE IT',
                  style: PwText.overline(PwColors.medium),
                ),
                const SizedBox(height: 14),
                Text(
                  'Good morning,\n${_firstName(authUser)}',
                  style: PwText.titleXl(Colors.white).copyWith(fontSize: 42),
                ),
                const SizedBox(height: 26),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$h12:${now.minute.toString().padLeft(2, '0')}',
                        style: PwText.display(92),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        now.hour < 12 ? 'AM' : 'PM',
                        style: PwText.titleLg(
                          Colors.white.withValues(alpha: 0.55),
                        ).copyWith(fontSize: 22),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 34),
                _streakCard(context, summary),
                const SizedBox(height: 14),
                StatCard(
                  label: 'final score',
                  value: '$finalScore',
                  caption: 'Target reached — alarm dismissed',
                ),
                const Spacer(),
                _startMyDayButton(
                  onPressed: () => context.go(AppRoutes.alarms),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _streakCard(BuildContext context, WakeHistorySummary summary) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            PwColors.medium.withValues(alpha: 0.2),
            PwColors.magenta.withValues(alpha: 0.1),
            PwColors.surface1,
          ],
        ),
        border: Border.all(color: PwColors.medium.withValues(alpha: 0.32)),
        borderRadius: PwRadii.all(30),
      ),
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: PwColors.medium.withValues(alpha: 0.13),
              border: Border.all(color: PwColors.medium.withValues(alpha: 0.3)),
              borderRadius: PwRadii.all(24),
            ),
            child: Image.asset('assets/images/flame.png', fit: BoxFit.contain),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${summary.currentStreak}',
                        style: PwText.display(46, color: PwColors.medium),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        'day streak',
                        style: PwText.rowTitle(
                          Colors.white.withValues(alpha: 0.62),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Longest ever: ${summary.longestStreak} days',
                  style: PwText.small(Colors.white.withValues(alpha: 0.5)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _startMyDayButton({required VoidCallback onPressed}) {
    return Semantics(
      button: true,
      label: 'Start my day',
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [PwColors.medium, Color(0xFFFF7A45), PwColors.magenta],
            ),
            borderRadius: PwRadii.all(PwRadii.pill),
            boxShadow: PwShadows.glow(PwColors.medium, opacity: 0.48),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.wb_sunny_rounded,
                color: PwColors.bgBase,
                size: 23,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Start my day',
                  textAlign: TextAlign.center,
                  style: PwText.rowTitle(PwColors.bgBase),
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                Icons.arrow_forward_rounded,
                color: PwColors.bgBase,
                size: 23,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _weekday(int weekday) => const [
    'MONDAY',
    'TUESDAY',
    'WEDNESDAY',
    'THURSDAY',
    'FRIDAY',
    'SATURDAY',
    'SUNDAY',
  ][weekday - 1];

  static String _firstName(AuthUser? user) {
    final displayName = user?.displayName?.trim();
    if (displayName == null || displayName.isEmpty) return 'there';
    return displayName.split(RegExp(r'\s+')).first;
  }
}
