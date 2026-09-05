import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import '../models/alarm.dart';
import '../models/difficulty.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';
import '../widgets/art_placeholder.dart';
import '../widgets/common.dart';
import '../widgets/pw_buttons.dart';

/// Board 04 · Game detail. Hero art parallaxes at 0.4×; sticky bottom CTA.
class GameDetailScreen extends StatelessWidget {
  const GameDetailScreen({super.key, required this.game, required this.onUse});

  final MiniGame game;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PwSurface.bg(context),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 330,
                pinned: false,
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                leading: Padding(
                  padding: const EdgeInsets.all(8),
                  child: GestureDetector(
                    onTap: context.pop,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.42),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  collapseMode: CollapseMode.parallax,
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      _GamePreview(assetPath: game.previewAsset),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              PwSurface.bg(context).withValues(alpha: 0.35),
                              PwSurface.bg(context).withValues(alpha: 0.15),
                              PwSurface.bg(context),
                            ],
                            stops: const [0, 0.45, 1],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  PwSpace.gutter,
                  0,
                  PwSpace.gutter,
                  140,
                ),
                sliver: SliverList.list(
                  children: [
                    Text(
                      game.name,
                      style: PwText.titleXl(
                        PwSurface.ink(context),
                      ).copyWith(fontSize: 32),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      game.description,
                      style: PwText.body(PwSurface.inkMuted(context, 0.55)),
                    ),
                    const SectionHeader('How to play'),
                    Row(
                      children: [
                        for (var i = 0; i < game.howToPlay.length; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          Expanded(
                            child: _step(
                              context,
                              i,
                              game.howToPlay[i],
                              i < game.howToPlayAssets.length
                                  ? game.howToPlayAssets[i]
                                  : null,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SectionHeader('Difficulty breakdown'),
                    _breakdown(context),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                PwSpace.gutter,
                40,
                PwSpace.gutter,
                30,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    PwSurface.bg(context).withValues(alpha: 0),
                    PwSurface.bg(context),
                  ],
                  stops: const [0, 0.35],
                ),
              ),
              child: PwPrimaryButton(
                label: 'Use this game',
                height: 62,
                onPressed: () {
                  onUse();
                  context.pop(true);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _step(
    BuildContext context,
    int index,
    String label,
    String? imageAsset,
  ) {
    final isBomb = index == 2;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PwSurface.card(context),
        border: Border.all(color: PwSurface.border(context)),
        borderRadius: PwRadii.all(20),
        boxShadow: PwSurface.cardShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 64,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: PwRadii.all(14),
              child: imageAsset == null
                  ? ArtPlaceholder(
                      height: 64,
                      radius: 14,
                      tint: isBomb ? PwColors.hard : PwColors.magenta,
                    )
                  : Image.asset(
                      imageAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => ArtPlaceholder(
                        height: 64,
                        radius: 14,
                        tint: isBomb ? PwColors.hard : PwColors.magenta,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 11),
          Text(
            '0${index + 1}',
            style: PwText.mono(
              isBomb ? PwColors.hard : PwColors.accentTint,
              size: 11,
            ).copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: PwText.small(
              PwSurface.ink(context),
            ).copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _breakdown(BuildContext context) {
    Widget cell(
      String text, {
      int flex = 1,
      TextAlign align = TextAlign.center,
      Color? color,
    }) => Expanded(
      flex: flex,
      child: Text(
        text,
        textAlign: align,
        style: PwText.small(
          color ?? PwSurface.ink(context),
        ).copyWith(fontWeight: FontWeight.w700),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: PwSurface.card(context),
        border: Border.all(color: PwSurface.border(context)),
        borderRadius: PwRadii.all(22),
        boxShadow: PwSurface.cardShadow(context),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  flex: 13,
                  child: Text(
                    'TIER',
                    style: PwText.mono(
                      PwSurface.inkMuted(context, 0.35),
                      size: 10,
                    ),
                  ),
                ),
                cell('PTS', color: PwSurface.inkMuted(context, 0.35)),
                cell('BOMBS', color: PwSurface.inkMuted(context, 0.35)),
                cell(
                  'TIME',
                  align: TextAlign.right,
                  color: PwSurface.inkMuted(context, 0.35),
                ),
              ],
            ),
          ),
          for (final spec in DifficultySpec.all)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: PwSurface.border(context)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 13,
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: spec.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          spec.label,
                          style: PwText.small(
                            PwSurface.ink(context),
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                  cell('${spec.targetScore}'),
                  cell(spec.hazards, color: PwSurface.inkMuted(context, 0.5)),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        spec.estimate,
                        style: PwText.small(PwSurface.inkMuted(context, 0.5)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Loops the selected game's muted preview video behind the hero gradient.
///
/// Games without a preview, or platforms that cannot initialize the asset,
/// retain the original placeholder instead of leaving an empty hero.
class _GamePreview extends StatefulWidget {
  const _GamePreview({required this.assetPath});

  final String? assetPath;

  @override
  State<_GamePreview> createState() => _GamePreviewState();
}

class _GamePreviewState extends State<_GamePreview> {
  VideoPlayerController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final assetPath = widget.assetPath;
    if (assetPath == null) return;

    final controller = VideoPlayerController.asset(assetPath);
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.play();
      if (mounted) setState(() {});
    } on Object catch (error) {
      debugPrint('Could not initialize game preview "$assetPath": $error');
      _failed = true;
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_failed || controller == null || !controller.value.isInitialized) {
      return const ArtPlaceholder(
        radius: 0,
        label: 'animated preview · 3s loop',
      );
    }

    final videoSize = controller.value.size;
    return ClipRect(
      child: SizedBox.expand(
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: videoSize.width,
            height: videoSize.height,
            child: VideoPlayer(controller),
          ),
        ),
      ),
    );
  }
}
