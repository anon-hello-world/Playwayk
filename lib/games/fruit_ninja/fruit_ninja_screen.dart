import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../../models/difficulty.dart';
import '../../widgets/playwayk_wordmark.dart';
import 'fruit_ninja_game.dart';

/// Flutter host for the Flame game.
///
/// Score UI intentionally remains outside this widget so a separate Flutter
/// HUD can listen to [FruitNinjaGame.score] without mixing UI into Flame.
class FruitNinjaScreen extends StatefulWidget {
  const FruitNinjaScreen({
    super.key,
    required this.difficulty,
    this.targetScore,
    required this.onAlarmDismissed,
  });

  final Difficulty difficulty;
  final int? targetScore;
  final VoidCallback onAlarmDismissed;

  @override
  State<FruitNinjaScreen> createState() => _FruitNinjaScreenState();
}

class _FruitNinjaScreenState extends State<FruitNinjaScreen> {
  late final FruitNinjaGame _game = FruitNinjaGame(
    difficulty: widget.difficulty,
    targetScore: widget.targetScore,
    onAlarmDismissed: widget.onAlarmDismissed,
  );

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _game.backgroundColor(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GameWidget<FruitNinjaGame>(game: _game),
          const SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.only(top: 14),
                child: IgnorePointer(child: PlaywaykWordmark()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
