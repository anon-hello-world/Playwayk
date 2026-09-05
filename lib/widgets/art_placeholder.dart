import 'package:flutter/material.dart';

import '../models/alarm.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';

/// Striped placeholder standing in for illustration / game art until real
/// assets land. Never ship this — it's a deliberate "art goes here" marker.
class ArtPlaceholder extends StatelessWidget {
  const ArtPlaceholder({
    super.key,
    this.label,
    this.tint = PwColors.magenta,
    this.radius = PwRadii.inner,
    this.height,
    this.width,
    this.opacity = 1,
  });

  final String? label;
  final Color tint;
  final double radius;
  final double? height;
  final double? width;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final dark = PwSurface.isDark(context);
    return Opacity(
      opacity: opacity,
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(borderRadius: PwRadii.all(radius)),
        clipBehavior: Clip.antiAlias,
        child: CustomPaint(
          painter: _StripePainter(
            stripe: tint.withValues(alpha: 0.28),
            gap: dark
                ? Colors.white.withValues(alpha: 0.03)
                : PwColors.lightInk.withValues(alpha: 0.04),
          ),
          child: label == null
              ? const SizedBox.expand()
              : Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        borderRadius: PwRadii.all(7),
                      ),
                      child: Text(
                        label!,
                        style: PwText.mono(
                          Colors.white.withValues(alpha: 0.7),
                          size: 9,
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _StripePainter extends CustomPainter {
  _StripePainter({required this.stripe, required this.gap});

  final Color stripe;
  final Color gap;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = gap);
    final paint = Paint()
      ..color = stripe
      ..strokeWidth = 9;
    const step = 18.0;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StripePainter old) =>
      old.stripe != stripe || old.gap != gap;
}

/// Small square art chip used inside rows and pills.
class GameArtChip extends StatelessWidget {
  const GameArtChip({
    super.key,
    required this.game,
    this.size = 56,
    this.radius = 18,
  });

  final MiniGame game;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return GameArtwork(game: game, width: size, height: size, radius: radius);
  }
}

/// Responsive game artwork used by both full cards and compact chips.
class GameArtwork extends StatelessWidget {
  const GameArtwork({
    super.key,
    required this.game,
    this.width,
    this.height,
    this.radius = PwRadii.inner,
    this.opacity = 1,
  });

  final MiniGame game;
  final double? width;
  final double? height;
  final double radius;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final asset = game.artAsset;
    if (asset == null) {
      return ArtPlaceholder(
        width: width,
        height: height,
        radius: radius,
        opacity: opacity,
        tint: PwColors.magenta,
      );
    }

    return Opacity(
      opacity: opacity,
      child: ClipRRect(
        borderRadius: PwRadii.all(radius),
        child: Image.asset(
          asset,
          width: width,
          height: height,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
