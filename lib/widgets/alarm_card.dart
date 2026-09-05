import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/alarm.dart';
import '../models/difficulty.dart';
import '../services/local_data_repository.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';
import 'art_placeholder.dart';
import 'difficulty_widgets.dart';
import 'pw_toggle.dart';

/// Board 08: alarm card, on / off. Disabled alarms dim to 44% but stay legible.
class AlarmCard extends ConsumerWidget {
  const AlarmCard({
    super.key,
    required this.alarm,
    required this.onToggle,
    this.onTap,
  });

  final Alarm alarm;
  final ValueChanged<bool> onToggle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(localDataRepositoryProvider).gameById(alarm.gameId);
    final ink = PwSurface.ink(context);

    return AnimatedOpacity(
      duration: PwDurations.base,
      opacity: alarm.enabled ? 1 : 0.44,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              alarm.timeLabel,
                              style: PwText.display(42, color: ink),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              alarm.meridiem,
                              style: PwText.titleLg(
                                ink.withValues(alpha: 0.55),
                              ).copyWith(fontSize: 15),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Text(
                          alarm.label,
                          style: PwText.label(
                            PwSurface.inkMuted(context, 0.6),
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PwToggle(value: alarm.enabled, onChanged: onToggle),
                ],
              ),
              const SizedBox(height: 14),
              DayChipStrip(selected: alarm.repeatDays),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: PwSurface.inkMuted(context, 0.05),
                      borderRadius: PwRadii.all(PwRadii.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GameArtChip(game: game, size: 14, radius: 4),
                        const SizedBox(width: 7),
                        Text(
                          game.name,
                          style: PwText.mono(
                            PwSurface.inkMuted(context, 0.62),
                            size: 11,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 9),
                  DifficultyBadge(
                    difficulty: alarm.difficultyLevel,
                    onDarkSurface: PwSurface.isDark(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hero block at the top of Home: next alarm, countdown, game + difficulty.
class NextAlarmHero extends ConsumerWidget {
  const NextAlarmHero({super.key, required this.alarm, this.onTap});

  final Alarm alarm;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dark = PwSurface.isDark(context);
    final game = ref.watch(localDataRepositoryProvider).gameById(alarm.gameId);
    final spec = alarm.difficultyLevel.spec;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          // Dark: translucent accent wash over the plum background.
          // Light: solid accent so it still outranks the white cards.
          gradient: dark
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    PwColors.magenta.withValues(alpha: 0.22),
                    PwColors.violet.withValues(alpha: 0.12),
                    PwColors.surface1.withValues(alpha: 0.9),
                  ],
                )
              : PwColors.primaryGradient,
          border: Border.all(
            color: dark
                ? PwColors.magenta.withValues(alpha: 0.32)
                : Colors.transparent,
          ),
          borderRadius: PwRadii.all(30),
          boxShadow: PwShadows.glow(
            PwColors.magenta,
            opacity: dark ? 0.5 : 0.45,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'NEXT ALARM',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PwText.overline(
                      Colors.white.withValues(alpha: 0.65),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: PwRadii.all(PwRadii.pill),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        alarm.ringsInLabel(),
                        maxLines: 1,
                        style: PwText.small(
                          Colors.white,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(alarm.timeLabel, style: PwText.display(76)),
                  const SizedBox(width: 8),
                  Text(
                    alarm.meridiem,
                    style: PwText.titleLg(
                      Colors.white.withValues(alpha: 0.7),
                    ).copyWith(fontSize: 24),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${alarm.label} · Tomorrow',
              style: PwText.label(
                Colors.white.withValues(alpha: 0.75),
                weight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: dark ? 0.32 : 0.18),
                    borderRadius: PwRadii.all(PwRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GameArtChip(game: game, size: 16, radius: 5),
                      const SizedBox(width: 8),
                      Text(
                        game.name,
                        style: PwText.small(
                          Colors.white,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: dark
                        ? spec.color.withValues(alpha: 0.2)
                        : Colors.white,
                    borderRadius: PwRadii.all(PwRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: spec.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '${spec.label} · ${alarm.targetScore} pts',
                        style: PwText.small(
                          dark ? spec.color : spec.lightInkColor,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
