import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_text.dart';
import '../theme/tokens.dart';

/// Primary: accent gradient pill with glow. 60dp tall.
class PwPrimaryButton extends StatelessWidget {
  const PwPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.height = PwSizes.primaryButton,
    this.subtitle,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: enabled ? PwColors.primaryGradient : null,
          color: enabled ? null : PwColors.white(0.05),
          borderRadius: PwRadii.all(PwRadii.pill),
          boxShadow: enabled ? PwShadows.glow(PwColors.magenta) : const [],
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20, color: Colors.white),
                    const SizedBox(width: 10),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: PwText.rowTitle(
                        enabled ? Colors.white : PwColors.white(0.28),
                      ),
                    ),
                  ),
                ],
              ),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    subtitle!,
                    style: PwText.small(Colors.white.withValues(alpha: 0.6)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Outlined pill — used for snooze and "decide one at a time".
class PwSecondaryButton extends StatelessWidget {
  const PwSecondaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.trailing,
    this.height = PwSizes.primaryButton,
    this.borderColor,
    this.textColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? trailing;
  final double height;
  final Color? borderColor;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final ink = textColor ?? PwSurface.ink(context);
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          border: Border.all(
            color: borderColor ?? PwSurface.inkMuted(context, 0.3),
            width: 1.5,
          ),
          borderRadius: PwRadii.all(PwRadii.pill),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: PwText.rowTitle(ink)),
            if (trailing != null) ...[
              const SizedBox(width: 10),
              Text(
                '· $trailing',
                style: PwText.small(ink.withValues(alpha: 0.75)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// White (or near-black in light theme) pill used on the ringing screen.
class PwOnAccentButton extends StatelessWidget {
  const PwOnAccentButton({
    super.key,
    required this.label,
    this.subtitle,
    this.onPressed,
    this.pulsing = false,
    this.height = PwSizes.ringingButton,
  });

  final String label;
  final String? subtitle;
  final VoidCallback? onPressed;
  final bool pulsing;
  final double height;

  @override
  Widget build(BuildContext context) {
    final dark = PwSurface.isDark(context);
    final fill = dark ? Colors.white : PwColors.lightInk;
    final ink = dark ? PwColors.bgBase : Colors.white;

    final button = GestureDetector(
      onTap: onPressed,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: PwRadii.all(PwRadii.pill),
          boxShadow: PwShadows.glow(PwColors.magenta, opacity: 0.6),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: PwText.titleLg(ink).copyWith(fontSize: 23)),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  subtitle!,
                  style: PwText.small(ink.withValues(alpha: 0.6)),
                ),
              ),
          ],
        ),
      ),
    );

    if (!pulsing) return button;
    return _Pulse(child: button);
  }
}

/// Alarm-safe slide control. A pointer drag must cross [completionThreshold]
/// before [onCompleted] runs; accessibility users get an equivalent semantic
/// activation action.
class PwSlideToPlay extends StatefulWidget {
  const PwSlideToPlay({
    super.key,
    required this.subtitle,
    required this.onCompleted,
    this.label = 'SLIDE TO PLAY TO STOP',
    this.height = PwSizes.ringingButton,
    this.completionThreshold = 0.85,
  });

  final String label;
  final String subtitle;
  final VoidCallback onCompleted;
  final double height;
  final double completionThreshold;

  @override
  State<PwSlideToPlay> createState() => _PwSlideToPlayState();
}

class _PwSlideToPlayState extends State<PwSlideToPlay>
    with SingleTickerProviderStateMixin {
  static const double _inset = 6;
  bool _completed = false;
  double _travel = 1;

  late final AnimationController _position = AnimationController(
    vsync: this,
    duration: PwDurations.base,
  );

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _updateDrag(DragUpdateDetails details) {
    if (_completed) return;
    _position.value = (_position.value + details.delta.dx / _travel).clamp(
      0.0,
      1.0,
    );
  }

  void _endDrag([DragEndDetails? _]) {
    if (_completed) return;
    if (_position.value >= widget.completionThreshold) {
      _finish();
    } else {
      _reset();
    }
  }

  void _reset() {
    if (_completed) return;
    _position.animateBack(0, curve: Curves.easeOutCubic);
  }

  Future<void> _finish() async {
    if (_completed) return;
    _completed = true;
    unawaited(HapticFeedback.mediumImpact());
    await _position.animateTo(1, curve: Curves.easeOutCubic);
    if (mounted) widget.onCompleted();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      hint: 'Swipe from left to right to start the alarm game',
      onTap: _finish,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final knobSize = widget.height - (_inset * 2);
            _travel = (constraints.maxWidth - knobSize - (_inset * 2)).clamp(
              1.0,
              double.infinity,
            );

            return AnimatedBuilder(
              animation: _position,
              builder: (context, _) {
                final progress = _position.value;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: _updateDrag,
                  onHorizontalDragEnd: _endDrag,
                  onHorizontalDragCancel: _reset,
                  child: Container(
                    height: widget.height,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.13),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.34),
                        width: 1.5,
                      ),
                      borderRadius: PwRadii.all(PwRadii.pill),
                      boxShadow: PwShadows.glow(
                        PwColors.magenta,
                        opacity: 0.35,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          left: _inset,
                          top: _inset,
                          bottom: _inset,
                          width: knobSize + (_travel * progress),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.2),
                                  PwColors.magenta.withValues(alpha: 0.16),
                                ],
                              ),
                              borderRadius: PwRadii.all(PwRadii.pill),
                            ),
                          ),
                        ),
                        Positioned(
                          left: knobSize + 20,
                          right: 18,
                          top: 0,
                          bottom: 0,
                          child: Opacity(
                            opacity: (1 - (progress * 1.35)).clamp(0.0, 1.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  widget.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: PwText.label(
                                    Colors.white,
                                  ).copyWith(fontSize: 13, letterSpacing: 0.4),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: PwText.small(
                                    Colors.white.withValues(alpha: 0.6),
                                  ).copyWith(fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: _inset + (_travel * progress),
                          top: _inset,
                          width: knobSize,
                          height: knobSize,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.24),
                                  blurRadius: 18,
                                  offset: const Offset(0, 7),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.keyboard_double_arrow_right_rounded,
                              color: PwColors.bgBase,
                              size: 32,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.child});
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: PwDurations.alarmPulse,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Pulses on the alarm's own audio cadence — 1.5s, 3.5% scale.
    return ScaleTransition(
      scale: Tween(
        begin: 1.0,
        end: 1.035,
      ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: widget.child,
    );
  }
}

class PwDestructiveButton extends StatelessWidget {
  const PwDestructiveButton({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final color = PwSurface.isDark(context)
        ? PwColors.hard
        : PwColors.lightHardInk;
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        height: PwSizes.primaryButton,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          border: Border.all(color: color.withValues(alpha: 0.4)),
          borderRadius: PwRadii.all(PwRadii.pill),
        ),
        child: Text(label, style: PwText.rowTitle(color)),
      ),
    );
  }
}

/// Emergency exit / delete confirm: 2s hold fills a progress ring.
/// Nothing destructive in this app is a single tap.
class PwHoldToConfirm extends StatefulWidget {
  const PwHoldToConfirm({
    super.key,
    required this.onConfirmed,
    this.label = 'Hold to exit',
    this.confirmedLabel = 'Alarm cancelled',
    this.caption = 'Emergency only · hold 2s',
    this.innerLabel = 'exit',
    this.diameter = 62,
  });

  final VoidCallback onConfirmed;
  final String label;
  final String confirmedLabel;
  final String caption;
  final String innerLabel;
  final double diameter;

  @override
  State<PwHoldToConfirm> createState() => _PwHoldToConfirmState();
}

class _PwHoldToConfirmState extends State<PwHoldToConfirm>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: PwDurations.holdToConfirm)
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) {
            setState(() => _done = true);
            widget.onConfirmed();
          }
        });

  bool _done = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = PwSurface.ink(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTapDown: (_) => _c.forward(),
          onTapUp: (_) => _release(),
          onTapCancel: _release,
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => SizedBox(
              width: PwSizes.minTouch,
              height: PwSizes.minTouch,
              child: Center(
                child: CustomPaint(
                  painter: _RingPainter(
                    progress: _c.value,
                    trackColor: ink.withValues(alpha: 0.14),
                    fillColor: _done
                        ? PwColors.easy
                        : ink.withValues(alpha: 0.85),
                  ),
                  child: SizedBox(
                    width: widget.diameter,
                    height: widget.diameter,
                    child: Center(
                      child: Container(
                        width: widget.diameter - 10,
                        height: widget.diameter - 10,
                        decoration: BoxDecoration(
                          color: PwSurface.isDark(context)
                              ? const Color(0xFF2C0730)
                              : const Color(0xFFFFD9F3),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          widget.innerLabel,
                          style: PwText.mono(
                            ink.withValues(alpha: 0.7),
                            size: 9,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _done ? widget.confirmedLabel : widget.label,
              style: PwText.label(ink.withValues(alpha: 0.75)),
            ),
            const SizedBox(height: 3),
            Text(
              widget.caption,
              style: PwText.small(ink.withValues(alpha: 0.5)),
            ),
          ],
        ),
      ],
    );
  }

  void _release() {
    if (_done) return;
    _c.reverse(from: _c.value);
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.fillColor,
  });

  final double progress;
  final Color trackColor;
  final Color fillColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 5.0;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = trackColor;
    final fill = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = fillColor;
    canvas.drawArc(rect, 0, 6.2831853, false, track);
    canvas.drawArc(rect, -1.5707963, 6.2831853 * progress, false, fill);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.fillColor != fillColor;
}
