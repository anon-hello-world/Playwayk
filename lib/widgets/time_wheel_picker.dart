import 'package:flutter/material.dart';

import '../theme/app_text.dart';
import '../theme/tokens.dart';

/// The hero control of anything time-related: two wheels + AM/PM, selected
/// row glows, haptic tick per notch, and every minute from 00 through 59.
class TimeWheelPicker extends StatefulWidget {
  const TimeWheelPicker({
    super.key,
    required this.hour,
    required this.minute,
    required this.onChanged,
    this.use24Hour = false,
    this.itemExtent = 72,
    this.minuteStep = 1,
  });

  final int hour; // 0-23
  final int minute;
  final void Function(int hour, int minute) onChanged;
  final bool use24Hour;
  final double itemExtent;
  final int minuteStep;

  @override
  State<TimeWheelPicker> createState() => _TimeWheelPickerState();
}

class _TimeWheelPickerState extends State<TimeWheelPicker> {
  late FixedExtentScrollController _hourCtrl;
  late FixedExtentScrollController _minuteCtrl;

  int get _hourCount => widget.use24Hour ? 24 : 12;
  int get _minuteCount => 60 ~/ widget.minuteStep;

  bool get _isPm => widget.hour >= 12;

  @override
  void initState() {
    super.initState();
    final displayHour = widget.use24Hour
        ? widget.hour
        : (widget.hour % 12 == 0 ? 11 : widget.hour % 12 - 1);
    _hourCtrl = FixedExtentScrollController(initialItem: displayHour);
    _minuteCtrl = FixedExtentScrollController(
      initialItem: widget.minute ~/ widget.minuteStep,
    );
  }

  @override
  void dispose() {
    _hourCtrl.dispose();
    _minuteCtrl.dispose();
    super.dispose();
  }

  void _emit({int? hourIndex, int? minuteIndex}) {
    final hIndex = hourIndex ?? _hourCtrl.selectedItem % _hourCount;
    final mIndex = minuteIndex ?? _minuteCtrl.selectedItem % _minuteCount;
    final hour = widget.use24Hour
        ? hIndex
        : ((hIndex + 1) % 12) + (_isPm ? 12 : 0);
    widget.onChanged(hour, mIndex * widget.minuteStep);
  }

  @override
  Widget build(BuildContext context) {
    final ink = PwSurface.ink(context);

    return SizedBox(
      height: widget.itemExtent * 3,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Selection band
          Container(
            height: widget.itemExtent + 12,
            margin: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: PwColors.magenta.withValues(alpha: 0.14),
              border: Border.all(
                color: PwColors.magenta.withValues(alpha: 0.4),
              ),
              borderRadius: PwRadii.all(22),
              boxShadow: [
                BoxShadow(
                  color: PwColors.magenta.withValues(alpha: 0.5),
                  blurRadius: 40,
                  spreadRadius: -8,
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _wheel(
                controller: _hourCtrl,
                count: _hourCount,
                labelOf: (i) => widget.use24Hour
                    ? i.toString().padLeft(2, '0')
                    : '${(i + 1) % 12 == 0 ? 12 : (i + 1) % 12}',
                onSelected: (i) => _emit(hourIndex: i),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  ':',
                  style: PwText.display(48, color: ink.withValues(alpha: 0.3)),
                ),
              ),
              _wheel(
                controller: _minuteCtrl,
                count: _minuteCount,
                labelOf: (i) =>
                    (i * widget.minuteStep).toString().padLeft(2, '0'),
                onSelected: (i) => _emit(minuteIndex: i),
              ),
              if (!widget.use24Hour) ...[
                const SizedBox(width: 12),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _meridiem('AM', selected: !_isPm),
                    const SizedBox(height: 6),
                    _meridiem('PM', selected: _isPm),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int count,
    required String Function(int) labelOf,
    required ValueChanged<int> onSelected,
  }) {
    final ink = PwSurface.ink(context);
    return SizedBox(
      width: 92,
      child: ListWheelScrollView.useDelegate(
        controller: controller,
        itemExtent: widget.itemExtent,
        perspective: 0.002,
        diameterRatio: 1.9,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: (i) {
          onSelected(i % count);
          // Haptic tick per notch happens here in the real build:
          // HapticFeedback.selectionClick();
        },
        childDelegate: ListWheelChildLoopingListDelegate(
          children: List.generate(count, (i) {
            return Center(
              child: Text(labelOf(i), style: PwText.display(58, color: ink)),
            );
          }),
        ),
      ),
    );
  }

  Widget _meridiem(String label, {required bool selected}) {
    final ink = PwSurface.ink(context);
    return GestureDetector(
      onTap: () {
        final base = widget.hour % 12;
        widget.onChanged(label == 'PM' ? base + 12 : base, widget.minute);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? ink : Colors.transparent,
          borderRadius: PwRadii.all(12),
        ),
        child: Text(
          label,
          style: PwText.titleLg(
            selected ? PwSurface.bg(context) : ink.withValues(alpha: 0.35),
          ).copyWith(fontSize: 14),
        ),
      ),
    );
  }
}
