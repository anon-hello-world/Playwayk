import 'package:flutter/material.dart';

import '../models/alarm.dart';
import '../models/difficulty.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';

/// Optional score-only chrome for a Flutter overlay above the Flame game.
class GameHud extends StatelessWidget {
  const GameHud({
    super.key,
    required this.run,
    required this.difficulty,
    required this.gameName,
    required this.onExit,
  });

  final GameRun run;
  final Difficulty difficulty;
  final String gameName;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final spec = difficulty.spec;
    final ink = PwSurface.ink(context);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: PwSurface.card(context),
        border: Border.all(color: PwSurface.border(context)),
        borderRadius: PwRadii.all(26),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SCORE',
                    style: PwText.overline(
                      PwSurface.inkMuted(context, 0.4),
                      size: 10,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${run.score}',
                        style: PwText.display(34, color: ink),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '/ ${run.target}',
                        style: PwText.titleLg(
                          ink.withValues(alpha: 0.4),
                        ).copyWith(fontSize: 16),
                      ),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              // Findable, never accidental: 44dp, unlit.
              GestureDetector(
                onTap: onExit,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: PwSurface.inkMuted(context, 0.05),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'exit',
                    style: PwText.mono(ink.withValues(alpha: 0.35), size: 9),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: PwRadii.all(PwRadii.pill),
            child: Stack(
              children: [
                Container(height: 10, color: PwSurface.inkMuted(context, 0.08)),
                AnimatedFractionallySizedBox(
                  duration: PwDurations.base,
                  widthFactor: run.progress,
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [PwColors.magenta, spec.color],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: spec.color.withValues(alpha: 0.8),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${spec.label.toUpperCase()} · ${gameName.toUpperCase()}',
                style: PwText.mono(PwSurface.inkMuted(context, 0.4), size: 10),
              ),
              Text(
                '${run.remaining} TO GO',
                style: PwText.mono(PwSurface.inkMuted(context, 0.4), size: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Large dashed area the Flutter game widget will own.
class GameCanvasPlaceholder extends StatelessWidget {
  const GameCanvasPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: PwRadii.all(32),
        border: Border.all(
          color: PwSurface.inkMuted(context, 0.16),
          width: 1.5,
        ),
        gradient: RadialGradient(
          center: const Alignment(0, 1),
          radius: 1.1,
          colors: [
            PwColors.magenta.withValues(alpha: 0.12),
            Colors.transparent,
          ],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '[GAME CANVAS]',
              style: PwText.mono(
                PwSurface.inkMuted(context, 0.6),
                size: 16,
              ).copyWith(fontWeight: FontWeight.w700, letterSpacing: 1),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: 220,
              child: Text(
                'Flutter game widget owns this area.\nSafe insets: 20px sides, 26px bottom.',
                textAlign: TextAlign.center,
                style: PwText.small(PwSurface.inkMuted(context, 0.35)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
