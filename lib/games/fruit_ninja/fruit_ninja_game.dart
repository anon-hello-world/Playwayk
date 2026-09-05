import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../../models/difficulty.dart';
import 'components/bomb.dart';
import 'components/fruit.dart';
import 'components/slice_trail.dart';

/// All tuning values that change with the selected alarm difficulty.
class FruitNinjaDifficultyConfig {
  const FruitNinjaDifficultyConfig({
    required this.targetScore,
    required this.spawnInterval,
    required this.minimumLaunchSpeed,
    required this.maximumLaunchSpeed,
    required this.maximumHorizontalSpeed,
    required this.bombsEnabled,
    required this.bombChance,
    required this.minimumFruitSpawnsBetweenBombs,
    required this.maximumFruitSpawnsBetweenBombs,
  });

  final int targetScore;
  final double spawnInterval;
  final double minimumLaunchSpeed;
  final double maximumLaunchSpeed;
  final double maximumHorizontalSpeed;
  final bool bombsEnabled;
  final double bombChance;
  final int minimumFruitSpawnsBetweenBombs;
  final int maximumFruitSpawnsBetweenBombs;
}

/// The app and game share one [Difficulty] enum, while the game owns its
/// physics-specific configuration.
const Map<Difficulty, FruitNinjaDifficultyConfig> fruitNinjaDifficultyConfigs =
    <Difficulty, FruitNinjaDifficultyConfig>{
      Difficulty.easy: FruitNinjaDifficultyConfig(
        targetScore: 10,
        spawnInterval: 1.4,
        minimumLaunchSpeed: 900,
        maximumLaunchSpeed: 1030,
        maximumHorizontalSpeed: 120,
        bombsEnabled: false,
        bombChance: 0,
        minimumFruitSpawnsBetweenBombs: 0,
        maximumFruitSpawnsBetweenBombs: 0,
      ),
      Difficulty.medium: FruitNinjaDifficultyConfig(
        targetScore: 25,
        spawnInterval: 1,
        minimumLaunchSpeed: 1030,
        maximumLaunchSpeed: 1180,
        maximumHorizontalSpeed: 175,
        bombsEnabled: true,
        bombChance: 0.12,
        minimumFruitSpawnsBetweenBombs: 3,
        maximumFruitSpawnsBetweenBombs: 7,
      ),
      Difficulty.hard: FruitNinjaDifficultyConfig(
        targetScore: 50,
        spawnInterval: 0.6,
        minimumLaunchSpeed: 1160,
        maximumLaunchSpeed: 1340,
        maximumHorizontalSpeed: 235,
        bombsEnabled: true,
        bombChance: 0.25,
        minimumFruitSpawnsBetweenBombs: 1,
        maximumFruitSpawnsBetweenBombs: 4,
      ),
    };

/// Fruit Ninja's spawn loop, scoring, swipe slicing, and completion rules.
class FruitNinjaGame extends FlameGame with PanDetector {
  FruitNinjaGame({
    required this.difficulty,
    required this.onAlarmDismissed,
    int? targetScore,
    Random? random,
  }) : _random = random ?? Random(),
       config = fruitNinjaDifficultyConfigs[difficulty]!,
       _targetScore =
           targetScore ?? fruitNinjaDifficultyConfigs[difficulty]!.targetScore;

  static const double _gravity = 1050;
  static const double _shakeDuration = 0.28;
  static const double _shakeMagnitude = 11;
  static const String _backgroundAsset = 'background.png';
  static const String _bombAsset = 'bomb.png';
  static const String _bombExplosionAsset = 'bomb_explode.png';
  static const List<Color> _fruitColors = <Color>[
    Color(0xFFFF4D6D),
    Color(0xFFFFA62B),
    Color(0xFF65D46E),
    Color(0xFF8A7DFF),
    Color(0xFFFFE05D),
    Color(0xFF42C6FF),
  ];
  static final List<String> _spriteAssetPaths = <String>[
    for (final fruitName in fruitNames) ...<String>[
      'fruits/$fruitName.png',
      'fruits/${fruitName}_half_left.png',
      'fruits/${fruitName}_half_right.png',
    ],
    ...juiceSplatAssets,
    _bombAsset,
    _bombExplosionAsset,
    _backgroundAsset,
  ];

  final Difficulty difficulty;
  final FruitNinjaDifficultyConfig config;
  final int _targetScore;
  final VoidCallback onAlarmDismissed;
  final Random _random;
  final Map<String, Sprite> _sprites = <String, Sprite>{};

  /// Flutter HUD widgets can listen to this without becoming Flame components.
  final ValueNotifier<int> score = ValueNotifier<int>(0);

  final Set<Fruit> _activeFruits = <Fruit>{};
  final Set<Bomb> _activeBombs = <Bomb>{};
  final SliceTrail _sliceTrail = SliceTrail();

  Vector2? _lastTouchPoint;
  double _spawnElapsed = 0;
  double _shakeRemaining = 0;
  int _fruitSpawnsSinceBomb = 0;
  SpriteComponent? _background;

  /// Once true, spawns and every subsequent slice are ignored.
  bool finished = false;

  int get targetScore => _targetScore;

  @override
  Color backgroundColor() => const Color(0xFF10051D);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    await _preloadSprites();

    // Viewport children use the same top-left coordinate system as PanDetector.
    final backgroundSprite = _spriteFor(_backgroundAsset);
    if (backgroundSprite != null) {
      _background = SpriteComponent(
        sprite: backgroundSprite,
        position: Vector2.zero(),
        size: size.clone(),
        priority: -1000,
      );
      // Add the background before every interactive/effect component.
      await camera.viewport.add(_background!);
    }
    await camera.viewport.add(_sliceTrail);
    _spawnElapsed = config.spawnInterval;
  }

  Future<void> _preloadSprites() async {
    await Future.wait(
      _spriteAssetPaths.map((path) async {
        try {
          final image = await images.load(path);
          _sprites[path] = Sprite(image);
        } on Object catch (error) {
          // A missing visual must never prevent the alarm game from starting.
          debugPrint('Fruit Ninja could not load "$path": $error');
        }
      }),
    );
  }

  Sprite? _spriteFor(String path) => _sprites[path];

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _background?.size.setFrom(this.size);
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (_shakeRemaining > 0) {
      _shakeRemaining = max(0, _shakeRemaining - dt);
    }
    if (finished || size.x <= 0 || size.y <= 0) return;

    _spawnElapsed += dt;
    while (_spawnElapsed >= config.spawnInterval) {
      _spawnElapsed -= config.spawnInterval;
      _spawnObject();
    }
  }

  @override
  void render(Canvas canvas) {
    canvas.save();
    if (_shakeRemaining > 0) {
      final strength = _shakeRemaining / _shakeDuration;
      canvas.translate(
        (_random.nextDouble() * 2 - 1) * _shakeMagnitude * strength,
        (_random.nextDouble() * 2 - 1) * _shakeMagnitude * strength,
      );
    }
    super.render(canvas);
    canvas.restore();
  }

  void _spawnObject() {
    if (shouldSpawnBomb()) {
      _spawnBomb();
    } else {
      _spawnFruit();
    }
  }

  /// Chooses hazards using the selected difficulty's cadence.
  ///
  /// The random chance keeps the sequence from feeling mechanical, while the
  /// maximum gap guarantees that enabled difficulties always show bombs. The
  /// minimum gap prevents back-to-back bombs from blocking score progress.
  @visibleForTesting
  bool shouldSpawnBomb() {
    if (!config.bombsEnabled) return false;

    final canSpawnRandomly =
        _fruitSpawnsSinceBomb >= config.minimumFruitSpawnsBetweenBombs;
    final mustSpawn =
        _fruitSpawnsSinceBomb >= config.maximumFruitSpawnsBetweenBombs;
    final selected =
        mustSpawn ||
        (canSpawnRandomly && _random.nextDouble() < config.bombChance);

    if (selected) {
      _fruitSpawnsSinceBomb = 0;
      return true;
    }

    _fruitSpawnsSinceBomb += 1;
    return false;
  }

  void _spawnFruit() {
    final radius = 27 + (_random.nextDouble() * 10);
    final fruitName = fruitNames[_random.nextInt(fruitNames.length)];
    final fruit = Fruit(
      fruitName: fruitName,
      wholeSprite: _spriteFor('fruits/$fruitName.png'),
      leftHalfSprite: _spriteFor('fruits/${fruitName}_half_left.png'),
      rightHalfSprite: _spriteFor('fruits/${fruitName}_half_right.png'),
      splatSprite: _spriteFor(fruitSplatAssets[fruitName]!),
      position: _spawnPosition(radius),
      velocity: _launchVelocity(),
      gravity: _gravity,
      screenSize: () => size,
      onMissed: _forgetFruit,
      fallbackColor: _fruitColors[_random.nextInt(_fruitColors.length)],
      radius: radius,
      spin: _randomSpin(),
    );
    _activeFruits.add(fruit);
    camera.viewport.add(fruit);
  }

  void _spawnBomb() {
    const radius = 30.0;
    final bomb = Bomb(
      bombSprite: _spriteFor(_bombAsset),
      explosionSprite: _spriteFor(_bombExplosionAsset),
      position: _spawnPosition(radius),
      velocity: _launchVelocity(),
      gravity: _gravity,
      screenSize: () => size,
      onMissed: _forgetBomb,
      radius: radius,
      spin: _randomSpin(),
    );
    _activeBombs.add(bomb);
    camera.viewport.add(bomb);
  }

  Vector2 _spawnPosition(double radius) {
    final usableWidth = max(0.0, size.x - (radius * 2));
    return Vector2(
      radius + (_random.nextDouble() * usableWidth),
      size.y + radius,
    );
  }

  Vector2 _launchVelocity() {
    final launchSpeed =
        config.minimumLaunchSpeed +
        (_random.nextDouble() *
            (config.maximumLaunchSpeed - config.minimumLaunchSpeed));
    final horizontalSpeed =
        (_random.nextDouble() * 2 - 1) * config.maximumHorizontalSpeed;
    return Vector2(horizontalSpeed, -launchSpeed);
  }

  double _randomSpin() => (_random.nextDouble() * 4) - 2;

  void _forgetFruit(Fruit fruit) {
    // A miss only removes the object; it never changes score or game state.
    _activeFruits.remove(fruit);
  }

  void _forgetBomb(Bomb bomb) {
    _activeBombs.remove(bomb);
  }

  @override
  void onPanStart(DragStartInfo info) {
    if (finished) return;
    final point = info.eventPosition.widget;
    _lastTouchPoint = point.clone();
    _sliceTrail.addPoint(point);
    _sliceAlong(point, point);
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (finished) return;
    final point = info.eventPosition.widget;
    final previousPoint = _lastTouchPoint ?? point;
    _sliceTrail.addPoint(point);
    _sliceAlong(previousPoint, point);
    _lastTouchPoint = point.clone();
  }

  @override
  void onPanEnd(DragEndInfo info) {
    _lastTouchPoint = null;
  }

  @override
  void onPanCancel() {
    _lastTouchPoint = null;
  }

  void _sliceAlong(Vector2 from, Vector2 to) {
    for (final fruit in _activeFruits.toList(growable: false)) {
      if (finished) return;
      if (segmentIntersectsCircle(from, to, fruit.position, fruit.radius) &&
          fruit.slice()) {
        _activeFruits.remove(fruit);
        registerFruitSlice();
      }
    }

    for (final bomb in _activeBombs.toList(growable: false)) {
      if (finished) return;
      if (segmentIntersectsCircle(from, to, bomb.position, bomb.radius) &&
          bomb.slice()) {
        _activeBombs.remove(bomb);
        registerBombSlice();
      }
    }
  }

  /// Applies a successful fruit slice and completes the alarm exactly once.
  @visibleForTesting
  void registerFruitSlice() {
    if (finished) return;

    score.value += 1;
    if (score.value >= targetScore) {
      finished = true;
      onAlarmDismissed();
    }
  }

  /// Applies the non-fatal bomb penalty and starts a brief screen shake.
  @visibleForTesting
  void registerBombSlice() {
    if (finished) return;
    score.value = max(0, score.value - 3);
    _shakeRemaining = _shakeDuration;
  }

  @override
  void onDispose() {
    score.dispose();
    super.onDispose();
  }
}

/// Returns whether a swipe segment touches a circular game object.
@visibleForTesting
bool segmentIntersectsCircle(
  Vector2 from,
  Vector2 to,
  Vector2 center,
  double radius,
) {
  final segmentX = to.x - from.x;
  final segmentY = to.y - from.y;
  final lengthSquared = (segmentX * segmentX) + (segmentY * segmentY);

  if (lengthSquared == 0) {
    final dx = center.x - from.x;
    final dy = center.y - from.y;
    return (dx * dx) + (dy * dy) <= radius * radius;
  }

  final projection =
      (((center.x - from.x) * segmentX) + ((center.y - from.y) * segmentY)) /
      lengthSquared;
  final t = projection.clamp(0.0, 1.0);
  final closestX = from.x + (segmentX * t);
  final closestY = from.y + (segmentY * t);
  final dx = center.x - closestX;
  final dy = center.y - closestY;
  return (dx * dx) + (dy * dy) <= radius * radius;
}
