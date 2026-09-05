import 'package:flutter/material.dart';

import '../theme/app_text.dart';
import '../theme/tokens.dart';

/// 58×34 track, 28px knob, accent gradient when on (board 08).
class PwToggle extends StatelessWidget {
  const PwToggle({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final dark = PwSurface.isDark(context);
    return Semantics(
      toggled: value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        // Keeps the 56dp minimum target without changing the visual size.
        child: SizedBox(
          width: PwSizes.minTouch,
          height: PwSizes.minTouch,
          child: Center(
            child: AnimatedContainer(
              duration: PwDurations.fast,
              curve: Curves.easeOut,
              width: PwSizes.toggleWidth,
              height: PwSizes.toggleHeight,
              padding: const EdgeInsets.all(3),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                borderRadius: PwRadii.all(PwRadii.pill),
                gradient: value ? PwColors.primaryGradient : null,
                color: value
                    ? null
                    : (dark ? PwColors.white(0.13) : PwColors.ink(0.14)),
                boxShadow: value
                    ? [
                        BoxShadow(
                          color: PwColors.magenta.withValues(alpha: 0.85),
                          blurRadius: 20,
                          spreadRadius: -8,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : const [],
              ),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Segmented control shell used by snooze duration and difficulty.
class PwSegmented<T> extends StatelessWidget {
  const PwSegmented({
    super.key,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onChanged,
    this.selectedColorOf,
    this.height = 48,
    this.radius = 18,
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final Color Function(T)? selectedColorOf;
  final ValueChanged<T> onChanged;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final dark = PwSurface.isDark(context);
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: dark ? Colors.black.withValues(alpha: 0.4) : PwColors.ink(0.05),
        borderRadius: PwRadii.all(radius + 4),
      ),
      child: Row(
        children: values.map((value) {
          final isSelected = value == selected;
          final fill =
              selectedColorOf?.call(value) ??
              (dark ? Colors.white : PwColors.lightInk);
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(value),
              child: AnimatedContainer(
                duration: PwDurations.base,
                curve: Curves.easeOutCubic,
                height: height,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? fill : Colors.transparent,
                  borderRadius: PwRadii.all(radius),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: fill.withValues(alpha: 0.55),
                            blurRadius: 28,
                            spreadRadius: -12,
                            offset: const Offset(0, 12),
                          ),
                        ]
                      : const [],
                ),
                child: Text(
                  labelOf(value),
                  style: PwText.label(
                    isSelected
                        ? (dark && fill == Colors.white
                              ? PwColors.bgBase
                              : PwColors.bgBase)
                        : PwSurface.inkMuted(context, 0.5),
                    weight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
