import 'dart:ui';

import 'package:flame/components.dart';

/// A short-lived point in the player's current swipe.
class _TrailPoint {
  _TrailPoint(this.position);

  final Vector2 position;
  double life = SliceTrail.pointLifetime;
}

/// Renders a fading streak through the most recent touch points.
class SliceTrail extends Component {
  SliceTrail({this.maxPoints = 14}) : super(priority: 1000);

  static const double pointLifetime = 0.22;

  final int maxPoints;
  final List<_TrailPoint> _points = <_TrailPoint>[];

  void addPoint(Vector2 point) {
    _points.add(_TrailPoint(point.clone()));
    if (_points.length > maxPoints) {
      _points.removeAt(0);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    for (final point in _points) {
      point.life -= dt;
    }
    _points.removeWhere((point) => point.life <= 0);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (_points.length < 2) return;

    for (var index = 1; index < _points.length; index++) {
      final from = _points[index - 1];
      final to = _points[index];
      final opacity = ((from.life + to.life) / (pointLifetime * 2)).clamp(
        0.0,
        1.0,
      );
      final paint = Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: opacity)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3 + (opacity * 5);
      canvas.drawLine(
        Offset(from.position.x, from.position.y),
        Offset(to.position.x, to.position.y),
        paint,
      );
    }
  }
}
