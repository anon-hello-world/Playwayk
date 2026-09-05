import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playwayk/games/fruit_ninja/fruit_ninja_game.dart';
import 'package:playwayk/games/fruit_ninja/fruit_ninja_screen.dart';
import 'package:playwayk/models/difficulty.dart';

void main() {
  test('difficulty config matches the alarm game rules', () {
    final easy = fruitNinjaDifficultyConfigs[Difficulty.easy]!;
    final medium = fruitNinjaDifficultyConfigs[Difficulty.medium]!;
    final hard = fruitNinjaDifficultyConfigs[Difficulty.hard]!;

    expect(
      <int>[easy.targetScore, medium.targetScore, hard.targetScore],
      <int>[10, 25, 50],
    );
    expect(
      <double>[easy.spawnInterval, medium.spawnInterval, hard.spawnInterval],
      <double>[1.4, 1.0, 0.6],
    );
    expect(easy.minimumLaunchSpeed, lessThan(medium.minimumLaunchSpeed));
    expect(medium.minimumLaunchSpeed, lessThan(hard.minimumLaunchSpeed));
    expect(easy.bombsEnabled, isFalse);
    expect(medium.bombsEnabled, isTrue);
    expect(hard.bombsEnabled, isTrue);
    expect(medium.bombChance, lessThan(hard.bombChance));
    expect(
      hard.maximumFruitSpawnsBetweenBombs,
      lessThan(medium.maximumFruitSpawnsBetweenBombs),
    );
  });

  test('bomb cadence is guaranteed and never back-to-back', () {
    for (final difficulty in <Difficulty>[Difficulty.medium, Difficulty.hard]) {
      final game = FruitNinjaGame(
        difficulty: difficulty,
        onAlarmDismissed: () {},
      );
      addTearDown(game.score.dispose);

      final maximumGap = game.config.maximumFruitSpawnsBetweenBombs;
      var consecutiveFruitSpawns = 0;
      var bombCount = 0;
      var previousWasBomb = false;

      for (var index = 0; index < 100; index++) {
        final isBomb = game.shouldSpawnBomb();
        if (isBomb) {
          expect(previousWasBomb, isFalse);
          consecutiveFruitSpawns = 0;
          bombCount += 1;
        } else {
          consecutiveFruitSpawns += 1;
          expect(consecutiveFruitSpawns, lessThanOrEqualTo(maximumGap));
        }
        previousWasBomb = isBomb;
      }

      expect(bombCount, greaterThan(0));
    }
  });

  test('easy mode never schedules a bomb', () {
    final game = FruitNinjaGame(
      difficulty: Difficulty.easy,
      onAlarmDismissed: () {},
    );
    addTearDown(game.score.dispose);

    expect(
      List<bool>.generate(30, (_) => game.shouldSpawnBomb()),
      everyElement(isFalse),
    );
  });

  test('target completion dismisses exactly once and ignores later slices', () {
    var dismissalCount = 0;
    final game = FruitNinjaGame(
      difficulty: Difficulty.easy,
      onAlarmDismissed: () => dismissalCount += 1,
    );
    addTearDown(game.score.dispose);

    for (var index = 0; index < game.targetScore + 4; index++) {
      game.registerFruitSlice();
    }

    expect(game.score.value, game.targetScore);
    expect(game.finished, isTrue);
    expect(dismissalCount, 1);
  });

  test('an alarm target overrides the difficulty default', () {
    var dismissalCount = 0;
    final game = FruitNinjaGame(
      difficulty: Difficulty.hard,
      targetScore: 3,
      onAlarmDismissed: () => dismissalCount += 1,
    );
    addTearDown(game.score.dispose);

    game.registerFruitSlice();
    game.registerFruitSlice();
    expect(dismissalCount, 0);
    game.registerFruitSlice();

    expect(game.targetScore, 3);
    expect(dismissalCount, 1);
  });

  test('bomb penalty floors score at zero without finishing the game', () {
    final game = FruitNinjaGame(
      difficulty: Difficulty.hard,
      onAlarmDismissed: () {},
    );
    addTearDown(game.score.dispose);

    game.registerFruitSlice();
    game.registerFruitSlice();
    game.registerBombSlice();

    expect(game.score.value, 0);
    expect(game.finished, isFalse);
  });

  test('swipe intersection catches crossings and rejects distant paths', () {
    final center = Vector2(50, 50);

    expect(
      segmentIntersectsCircle(Vector2(0, 50), Vector2(100, 50), center, 10),
      isTrue,
    );
    expect(
      segmentIntersectsCircle(Vector2(0, 10), Vector2(100, 10), center, 10),
      isFalse,
    );
  });

  testWidgets('FruitNinjaScreen mounts the Flame game without a HUD', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FruitNinjaScreen(
          difficulty: Difficulty.medium,
          onAlarmDismissed: () {},
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(GameWidget<FruitNinjaGame>), findsOneWidget);
    expect(find.bySemanticsLabel('Playwayk'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Dispose the GameWidget so Flame can release its score notifier.
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
