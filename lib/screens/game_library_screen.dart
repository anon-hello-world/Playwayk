import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app_state.dart';
import '../models/alarm.dart';
import '../routing/app_routes.dart';
import '../services/local_data_repository.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/game_card.dart';

/// Board 04 · Game library. The "more games" note lives in the header so it
/// is always visible on a 390×844 frame.
class GameLibraryScreen extends ConsumerStatefulWidget {
  const GameLibraryScreen({super.key, this.pickMode = false});

  final bool pickMode;

  @override
  ConsumerState<GameLibraryScreen> createState() => _GameLibraryScreenState();
}

class _GameLibraryScreenState extends ConsumerState<GameLibraryScreen> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final games = ref.watch(gameCatalogProvider);

    final body = SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                PwSpace.gutter,
                22,
                PwSpace.gutter,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Game library',
                    style: PwText.titleXl(PwSurface.ink(context)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'One game per alarm · more land every month, vote in Settings.',
                    style: PwText.small(PwSurface.inkMuted(context, 0.5)),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              PwSpace.gutter,
              20,
              PwSpace.gutter,
              140,
            ),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                mainAxisExtent: 312,
              ),
              delegate: SliverChildBuilderDelegate(childCount: games.length, (
                context,
                i,
              ) {
                final game = games[i];
                return GameCard(
                  game: game,
                  isSelected: game.id == state.defaultGameId,
                  onTap: () => _onTapGame(context, game),
                );
              }),
            ),
          ),
        ],
      ),
    );

    if (!widget.pickMode) return body;

    return Scaffold(
      backgroundColor: PwSurface.bg(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Pick a game',
          style: PwText.rowTitle(PwSurface.ink(context)),
        ),
        centerTitle: true,
      ),
      body: body,
    );
  }

  Future<void> _onTapGame(BuildContext context, MiniGame game) async {
    if (game.availability == GameAvailability.comingSoon) {
      showPwToast(context, '${game.name} is coming soon');
      return;
    }
    final used = await context.push<bool>(
      AppRoutes.gameDetail(game.id, pickMode: widget.pickMode),
    );
    if (used == true && widget.pickMode && context.mounted) {
      context.pop(game);
    }
  }
}
