import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/difficulty.dart';
import '../models/wake_session.dart';
import '../services/local_data_repository.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

/// Board 06 · Stats. Weekend bars stay grey so weekday discipline reads at a
/// glance.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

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
    final highScores = [...history]..sort((a, b) => b.score.compareTo(a.score));
    final repository = ref.watch(localDataRepositoryProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          PwSpace.gutter,
          22,
          PwSpace.gutter,
          130,
        ),
        children: [
          Text('Stats', style: PwText.titleXl(PwSurface.ink(context))),
          const SizedBox(height: 20),
          _streakHero(context, summary),
          const SizedBox(height: 16),
          _wakeChart(context, history),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: 'avg dismiss',
                  value: _durationLabel(summary.averageDismissSeconds),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: 'snoozes',
                  value: '${summary.totalSnoozes}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: 'by play',
                  value: history.isEmpty ? '—' : '100%',
                  valueColor: PwColors.easy,
                ),
              ),
            ],
          ),
          const SectionHeader('High scores'),
          if (highScores.isEmpty)
            _emptyHistoryCard(context, 'Complete an alarm to set a score.')
          else
            SettingsGroup(
              children: [
                for (final score in highScores.take(5))
                  SettingsRow(
                    kind: SettingsRowKind.plain,
                    title:
                        '${repository.gameById(score.gameId).name} · ${score.difficulty.label}',
                    subtitle: _sessionLabel(score.dismissedAt),
                    trailing: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(
                            color: score.difficulty.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Text(
                          '${score.score}',
                          style: PwText.titleLg(
                            PwSurface.ink(context),
                          ).copyWith(fontSize: 22),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _streakHero(BuildContext context, WakeHistorySummary summary) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            PwColors.medium.withValues(alpha: 0.2),
            PwColors.magenta.withValues(alpha: 0.12),
            PwSurface.card(context),
          ],
        ),
        border: Border.all(color: PwColors.medium.withValues(alpha: 0.3)),
        borderRadius: PwRadii.all(30),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CURRENT STREAK',
                    style: PwText.overline(
                      PwSurface.inkMuted(context, 0.55),
                      size: 10,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${summary.currentStreak}',
                        style: PwText.display(62, color: PwColors.medium),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'days',
                        style: PwText.rowTitle(
                          PwSurface.inkMuted(context, 0.6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              SizedBox(
                width: 64,
                height: 64,
                child: ClipRRect(
                  borderRadius: PwRadii.all(22),
                  child: Image.asset(
                    'assets/images/flame.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Divider(height: 1, color: PwSurface.inkMuted(context, 0.1)),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Longest streak',
                style: PwText.small(PwSurface.inkMuted(context, 0.6)),
              ),
              Text(
                '${summary.longestStreak} days',
                style: PwText.label(
                  PwSurface.ink(context),
                  weight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _wakeChart(BuildContext context, List<WakeSession> history) {
    final week = _currentWeek(history);
    final recordedDays = week.where((day) => day.session != null).toList();
    if (recordedDays.isEmpty) {
      return _emptyHistoryCard(
        context,
        'No wake times yet. Complete an alarm to start this chart.',
        title: 'Wake times',
      );
    }

    final minuteValues = recordedDays
        .map((day) => _minutesFor(day.session!.dismissedAt))
        .toList(growable: false);
    final minimumMinutes =
        ((minuteValues.reduce((a, b) => a < b ? a : b) ~/ 60) * 60 - 60)
            .clamp(0, 23 * 60)
            .toDouble();
    final maximumMinutes =
        ((((minuteValues.reduce((a, b) => a > b ? a : b) + 59) ~/ 60) * 60) +
                60)
            .clamp(minimumMinutes.toInt() + 120, 24 * 60)
            .toDouble();
    final muted = PwSurface.inkMuted(context, 0.38);
    final gridColor = PwSurface.inkMuted(context, 0.08);

    Widget bottomTitle(double value, TitleMeta meta) {
      final index = value.toInt();
      if (value != index || index < 0 || index >= week.length) {
        return const SizedBox.shrink();
      }
      final day = week[index];
      return SideTitleWidget(
        meta: meta,
        space: 9,
        child: Text(
          day.weekdayLabel,
          style: PwText.small(
            day.isWeekend ? muted : PwSurface.inkMuted(context, 0.58),
          ).copyWith(fontWeight: FontWeight.w700),
        ),
      );
    }

    Widget leftTitle(double value, TitleMeta meta) {
      if (value % 60 != 0 || value < minimumMinutes) {
        return const SizedBox.shrink();
      }
      final hour = value ~/ 60;
      return SideTitleWidget(
        meta: meta,
        space: 8,
        child: Text(
          '${hour == 0
              ? 12
              : hour > 12
              ? hour - 12
              : hour}${hour >= 12 ? 'p' : 'a'}',
          style: PwText.mono(muted, size: 9),
        ),
      );
    }

    final groups = <BarChartGroupData>[
      for (final day in recordedDays)
        BarChartGroupData(
          x: day.index,
          barRods: [
            BarChartRodData(
              fromY: minimumMinutes,
              toY: _minutesFor(day.session!.dismissedAt),
              width: 20,
              gradient: day.isWeekend
                  ? LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        PwSurface.inkMuted(context, 0.13),
                        PwSurface.inkMuted(context, 0.32),
                      ],
                    )
                  : LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [PwColors.violet, PwColors.magenta],
                    ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(7),
              ),
              backDrawRodData: BackgroundBarChartRodData(
                show: true,
                fromY: minimumMinutes,
                toY: maximumMinutes,
                color: PwSurface.inkMuted(context, 0.035),
              ),
              label: BarChartRodLabel(
                show: true,
                text: _timeLabel(day.session!.dismissedAt),
                offset: const Offset(0, -9),
                style: PwText.mono(
                  muted,
                  size: 8.5,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
    ];

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: PwSurface.card(context),
        border: Border.all(color: PwSurface.border(context)),
        borderRadius: PwRadii.all(PwRadii.card),
        boxShadow: PwSurface.cardShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Wake times', style: PwText.label(PwSurface.ink(context))),
              Text(
                'THIS WEEK',
                style: PwText.mono(PwSurface.inkMuted(context, 0.4), size: 11),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Semantics(
            label:
                'Wake times this week. ${recordedDays.map((day) => '${day.weekdayLabel} ${_timeLabel(day.session!.dismissedAt)}').join(', ')}',
            child: SizedBox(
              height: 220,
              child: BarChart(
                BarChartData(
                  minY: minimumMinutes,
                  maxY: maximumMinutes,
                  alignment: BarChartAlignment.spaceAround,
                  groupsSpace: 10,
                  barGroups: groups,
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: 60,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: gridColor,
                      strokeWidth: 1,
                      dashArray: const [4, 5],
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 60,
                        reservedSize: 30,
                        getTitlesWidget: leftTitle,
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        reservedSize: 30,
                        getTitlesWidget: bottomTitle,
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      tooltipBorderRadius: BorderRadius.circular(12),
                      getTooltipColor: (_) => PwColors.surface2,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final day = week[group.x];
                        return BarTooltipItem(
                          '${day.weekdayLabel}  ${_timeLabel(day.session!.dismissedAt)}',
                          PwText.small(
                            Colors.white,
                          ).copyWith(fontWeight: FontWeight.w700),
                        );
                      },
                    ),
                  ),
                ),
                duration: PwDurations.slow,
                curve: Curves.easeOutCubic,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Taller = later. Every bar is a completed alarm on this device.',
            style: PwText.small(PwSurface.inkMuted(context, 0.4)),
          ),
        ],
      ),
    );
  }

  Widget _emptyHistoryCard(
    BuildContext context,
    String message, {
    String? title,
  }) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: PwSurface.card(context),
        border: Border.all(color: PwSurface.border(context)),
        borderRadius: PwRadii.all(PwRadii.card),
        boxShadow: PwSurface.cardShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title, style: PwText.label(PwSurface.ink(context))),
            const SizedBox(height: 12),
          ],
          Text(message, style: PwText.small(PwSurface.inkMuted(context, 0.5))),
        ],
      ),
    );
  }

  List<_WakeDay> _currentWeek(List<WakeSession> history) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final latestByDay = <int, WakeSession>{};
    for (final session in history) {
      final date = DateTime(
        session.dismissedAt.year,
        session.dismissedAt.month,
        session.dismissedAt.day,
      );
      final index = date.difference(monday).inDays;
      if (index < 0 || index > 6 || date.isAfter(today)) continue;
      latestByDay.putIfAbsent(index, () => session);
    }
    const labels = <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return List<_WakeDay>.generate(
      7,
      (index) => _WakeDay(
        index: index,
        weekdayLabel: labels[index],
        session: latestByDay[index],
      ),
      growable: false,
    );
  }

  double _minutesFor(DateTime value) =>
      (value.hour * 60 + value.minute).toDouble();

  String _timeLabel(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    return '$hour:${value.minute.toString().padLeft(2, '0')}';
  }

  String _durationLabel(int seconds) {
    final minutes = seconds ~/ 60;
    return '$minutes:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  String _sessionLabel(DateTime value) {
    const weekdays = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final suffix = value.hour < 12 ? 'AM' : 'PM';
    return '${weekdays[value.weekday - 1]} ${_timeLabel(value)} $suffix';
  }
}

class _WakeDay {
  const _WakeDay({
    required this.index,
    required this.weekdayLabel,
    required this.session,
  });

  final int index;
  final String weekdayLabel;
  final WakeSession? session;
  bool get isWeekend => index >= 5;
}
