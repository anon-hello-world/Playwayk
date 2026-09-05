import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

/// A sprite-backed hard-mode hazard with the original launch physics.
class Bomb extends SpriteComponent {
  Bomb({
    required Sprite? bombSprite,
    required this.explosionSprite,
    required super.position,
    required this.velocity,
    required this.gravity,
    required this.screenSize,
    required this.onMissed,
    required this.radius,
    required double spin,
  }) : _spin = spin,
       super(
         sprite: bombSprite,
         size: _displaySize(bombSprite, radius),
         anchor: Anchor.center,
       );

  final Sprite? explosionSprite;
  final Vector2 velocity;
  final double gravity;
  final Vector2 Function() screenSize;
  final void Function(Bomb bomb) onMissed;
  final double radius;
  final double _spin;

  bool _hasBeenSliced = false;

  bool get hasBeenSliced => _hasBeenSliced;

  /// Keep a missing bomb image playable through the previous circle fallback.
  @override
  // ignore: must_call_super
  void onMount() {
    if (sprite != null) super.onMount();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_hasBeenSliced) return;

    position.addScaled(velocity, dt);
    velocity.y += gravity * dt;
    angle += _spin * dt;

    final bounds = screenSize();
    final outsideBottom = position.y - radius > bounds.y + radius;
    final outsideLeft = position.x + radius < -radius * 2;
    final outsideRight = position.x - radius > bounds.x + radius * 2;
    if (outsideBottom || outsideLeft || outsideRight) {
      onMissed(this);
      removeFromParent();
    }
  }

  /// Replaces the whole bomb with a brief explosion visual.
  bool slice() {
    if (_hasBeenSliced || isRemoving || isRemoved) return false;
    _hasBeenSliced = true;

    final effectParent = parent;
    if (effectParent != null && explosionSprite != null) {
      effectParent.add(
        BombExplosion(
          sprite: explosionSprite!,
          position: position.clone(),
          diameter: radius * 4.2,
        ),
      );
    }

    removeFromParent();
    return true;
  }

  @override
  void render(Canvas canvas) {
    if (sprite != null) {
      super.render(canvas);
      return;
    }

    final center = Offset(size.x / 2, size.y / 2);
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF17131B));
    canvas.drawCircle(
      center,
      radius * 0.58,
      Paint()
        ..color = const Color(0xFFFF4D6D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }
}

/// A short-lived bomb explosion frame.
class BombExplosion extends SpriteComponent {
  BombExplosion({
    required super.sprite,
    required super.position,
    required double diameter,
  }) : super(size: Vector2.all(diameter), anchor: Anchor.center, priority: 20);

  static const double _lifetime = 0.24;
  double _age = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    opacity = max(0, 1 - (_age / _lifetime));
    if (_age >= _lifetime) {
      removeFromParent();
    }
  }
}

Vector2 _displaySize(Sprite? sprite, double radius) {
  if (sprite == null) return Vector2.all(radius * 2);
  final displayHeight = radius * 3.2;
  final aspectRatio = sprite.srcSize.x / sprite.srcSize.y;
  return Vector2(displayHeight * aspectRatio, displayHeight);
}
