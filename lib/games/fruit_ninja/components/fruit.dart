import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

/// Canonical asset names used for random fruit selection and preloading.
const List<String> fruitNames = <String>[
  'apple',
  'banana',
  'dragon_fruit',
  'kiwi',
  'orange',
  'pineapple',
  'strawberry',
  'watermelon',
];

/// Pre-colored splat art for each fruit.
const Map<String, String> fruitSplatAssets = <String, String>{
  'apple': 'effects/juice_splat_red.png',
  'strawberry': 'effects/juice_splat_red.png',
  'watermelon': 'effects/juice_splat_red.png',
  'dragon_fruit': 'effects/juice_splat_red.png',
  'orange': 'effects/juice_splat_orange.png',
  'banana': 'effects/juice_splat_yellow.png',
  'pineapple': 'effects/juice_splat_yellow.png',
  'kiwi': 'effects/juice_splat_green.png',
};

const List<String> juiceSplatAssets = <String>[
  'effects/juice_splat_red.png',
  'effects/juice_splat_orange.png',
  'effects/juice_splat_yellow.png',
  'effects/juice_splat_green.png',
];

/// A sprite-backed fruit launched from the bottom of the screen.
///
/// The physics are unchanged from the original circle component. When an
/// individual image is unavailable, [render] draws the previous circle visual
/// so the fruit remains playable.
class Fruit extends SpriteComponent {
  Fruit({
    required this.fruitName,
    required Sprite? wholeSprite,
    required this.leftHalfSprite,
    required this.rightHalfSprite,
    required this.splatSprite,
    required super.position,
    required this.velocity,
    required this.gravity,
    required this.screenSize,
    required this.onMissed,
    required this.radius,
    required double spin,
    required Color fallbackColor,
  }) : _spin = spin,
       _fallbackPaint = Paint()..color = fallbackColor,
       super(
         sprite: wholeSprite,
         size: _displaySize(wholeSprite, radius),
         anchor: Anchor.center,
       );

  final String fruitName;
  final Sprite? leftHalfSprite;
  final Sprite? rightHalfSprite;
  final Sprite? splatSprite;
  final Vector2 velocity;
  final double gravity;
  final Vector2 Function() screenSize;
  final void Function(Fruit fruit) onMissed;
  final double radius;
  final double _spin;
  final Paint _fallbackPaint;

  bool _hasBeenSliced = false;

  bool get hasBeenSliced => _hasBeenSliced;

  /// SpriteComponent asserts on null sprites by default. A null sprite is
  /// intentional here because it activates the resilient circle fallback.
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

  /// Removes the whole fruit and emits its two halves and colored juice art.
  ///
  /// The boolean keeps the game's existing double-score protection intact.
  bool slice() {
    if (_hasBeenSliced || isRemoving || isRemoved) return false;
    _hasBeenSliced = true;

    final effectParent = parent;
    if (effectParent != null) {
      if (splatSprite != null) {
        effectParent.add(
          JuiceSplat(
            sprite: splatSprite!,
            position: position.clone(),
            diameter: radius * 3.8,
          ),
        );
      }
      if (leftHalfSprite != null) {
        effectParent.add(
          FruitHalf(
            sprite: leftHalfSprite!,
            position: position.clone(),
            velocity: Vector2(velocity.x - 155, velocity.y - 45),
            gravity: gravity,
            screenSize: screenSize,
            radius: radius,
            spin: -3.2,
          ),
        );
      }
      if (rightHalfSprite != null) {
        effectParent.add(
          FruitHalf(
            sprite: rightHalfSprite!,
            position: position.clone(),
            velocity: Vector2(velocity.x + 155, velocity.y - 45),
            gravity: gravity,
            screenSize: screenSize,
            radius: radius,
            spin: 3.2,
          ),
        );
      }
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
    canvas.drawCircle(Offset(size.x / 2, size.y / 2), radius, _fallbackPaint);
  }
}

/// One sliced fruit half that inherits the fruit's motion and gravity.
class FruitHalf extends SpriteComponent {
  FruitHalf({
    required super.sprite,
    required super.position,
    required this.velocity,
    required this.gravity,
    required this.screenSize,
    required double radius,
    required this.spin,
  }) : super(
         size: _displaySize(sprite, radius),
         anchor: Anchor.center,
         priority: 2,
       );

  final Vector2 velocity;
  final double gravity;
  final Vector2 Function() screenSize;
  final double spin;

  @override
  void update(double dt) {
    super.update(dt);
    position.addScaled(velocity, dt);
    velocity.y += gravity * dt;
    angle += spin * dt;

    final bounds = screenSize();
    final halfWidth = size.x / 2;
    final halfHeight = size.y / 2;
    final outsideBottom = position.y - halfHeight > bounds.y + halfHeight;
    final outsideLeft = position.x + halfWidth < -halfWidth;
    final outsideRight = position.x - halfWidth > bounds.x + halfWidth;
    if (outsideBottom || outsideLeft || outsideRight) {
      removeFromParent();
    }
  }
}

/// A pre-colored splat that fades without applying a code tint.
class JuiceSplat extends SpriteComponent {
  JuiceSplat({
    required super.sprite,
    required super.position,
    required double diameter,
  }) : super(size: Vector2.all(diameter), anchor: Anchor.center, priority: 1);

  static const double _lifetime = 0.4;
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

  // The source PNGs include vertical transparent padding. A taller component
  // preserves their aspect ratio while keeping the visible fruit near the old
  // circle's diameter.
  final displayHeight = radius * 3.2;
  final aspectRatio = sprite.srcSize.x / sprite.srcSize.y;
  return Vector2(displayHeight * aspectRatio, displayHeight);
}
