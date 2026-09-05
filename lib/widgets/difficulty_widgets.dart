import 'package:flutter/material.dart';

import '../models/difficulty.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';
import 'pw_toggle.dart';

/// Colour-coded pill. Appears on alarm cards, ringing screen, HUD, settings.
class DifficultyBadge extends StatelessWidget {
  const DifficultyBadge({
    super.key,
    required this.difficulty,
    this.showTarget = false,
    this.onDarkSurface = true,
  });

  final Difficulty difficulty;
  final bool showTarget;
  final bool onDarkSurface;

  @override
  Widget build(BuildContext context) {
    final spec = difficulty.spec;
    final ink = onDarkSurface ? spec.color : spec.lightInkColor;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: spec.color.withValues(alpha: onDarkSurface ? 0.14 : 0.16),
        borderRadius: PwRadii.all(PwRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: spec.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            showTarget ? '${spec.label} · ${spec.targetScore}' : spec.label,
            style: PwText.small(ink).copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

/// 3-segment selector; the live target line under it is [DifficultySummary].
class DifficultySelector extends StatelessWidget {
  const DifficultySelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.lockedTiers = const {},
    this.onLockedTap,
  });

  final Difficulty selected;
  final ValueChanged<Difficulty> onChanged;
  final Set<Difficulty> lockedTiers;
  final ValueChanged<Difficulty>? onLockedTap;

  @override
  Widget build(BuildContext context) {
    return PwSegmented<Difficulty>(
      values: Difficulty.values,
      selected: selected,
      height: PwSizes.minTouch,
      radius: 18,
      labelOf: (d) => d.label,
      selectedColorOf: (d) => d.color,
      onChanged: (d) {
        if (lockedTiers.contains(d)) {
          onLockedTap?.call(d);
          return;
        }
        onChanged(d);
      },
    );
  }
}

/// "Score 25 to dismiss · ~45s" — updates live with the selector.
class DifficultySummary extends StatelessWidget {
  const DifficultySummary({super.key, required this.difficulty});

  final Difficulty difficulty;

  @override
  Widget build(BuildContext context) {
    final spec = difficulty.spec;
    final dark = PwSurface.isDark(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Score ', style: PwText.small(PwSurface.inkMuted(context, 0.55))),
        AnimatedSwitcher(
          duration: PwDurations.base,
          child: Text(
            '${spec.targetScore}',
            key: ValueKey(spec.targetScore),
            style: PwText.titleLg(
              dark ? spec.color : spec.lightInkColor,
            ).copyWith(fontSize: 17),
          ),
        ),
        Text(
          ' to dismiss · ${spec.estimate}',
          style: PwText.small(PwSurface.inkMuted(context, 0.55)),
        ),
      ],
    );
  }
}

/// Mon–Sun toggles. 42×56 each, accent gradient when active.
class DayChipRow extends StatelessWidget {
  const DayChipRow({super.key, required this.selected, required this.onToggle});

  /// 1 = Monday … 7 = Sunday
  final Iterable<int> selected;
  final ValueChanged<int> onToggle;

  static const _labels = ['M', 'T', 'W', 'Th', 'F', 'Sa', 'Su'];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (i) {
        final day = i + 1;
        final on = selected.contains(day);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onToggle(day),
          child: AnimatedContainer(
            duration: PwDurations.fast,
            width: PwSizes.dayChipWidth,
            height: PwSizes.dayChipHeight,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: on ? PwColors.primaryGradient : null,
              color: on ? null : PwSurface.card(context),
              border: Border.all(
                color: on ? Colors.transparent : PwSurface.border(context),
              ),
              borderRadius: PwRadii.all(16),
              boxShadow: on
                  ? [
                      BoxShadow(
                        color: PwColors.magenta.withValues(alpha: 0.85),
                        blurRadius: 24,
                        spreadRadius: -10,
                        offset: const Offset(0, 10),
                      ),
                    ]
                  : const [],
            ),
            child: Text(
              _labels[i],
              style: PwText.label(
                on ? Colors.white : PwSurface.inkMuted(context, 0.45),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Compact read-only version shown on alarm cards.
class DayChipStrip extends StatelessWidget {
  const DayChipStrip({super.key, required this.selected});

  final Iterable<int> selected;

  static const _labels = ['M', 'T', 'W', 'Th', 'F', 'Sa', 'Su'];

  @override
  Widget build(BuildContext context) {
    final dark = PwSurface.isDark(context);
    return Row(
      children: List.generate(7, (i) {
        final on = selected.contains(i + 1);
        return Padding(
          padding: const EdgeInsets.only(right: 5),
          child: Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on
                  ? PwColors.magenta.withValues(alpha: dark ? 0.2 : 0.12)
                  : PwSurface.inkMuted(context, 0.04),
              borderRadius: PwRadii.all(10),
            ),
            child: Text(
              _labels[i],
              style: PwText.mono(
                on
                    ? (dark ? PwColors.accentTint : PwColors.lightAccentInk)
                    : PwSurface.inkMuted(context, 0.3),
                size: 11,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        );
      }),
    );
  }
}
