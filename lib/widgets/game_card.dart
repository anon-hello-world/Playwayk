import 'package:flutter/material.dart';

import '../models/alarm.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';
import 'art_placeholder.dart';

/// Board 08: game card with four states — available, selected, coming-soon,
/// premium. Locked cards drop art opacity rather than greying the card.
class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.game,
    required this.isSelected,
    this.onTap,
    this.compact = false,
  });

  final MiniGame game;
  final bool isSelected;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final dark = PwSurface.isDark(context);
    final dimmed = !game.isPlayable;

    final pill = switch (game.availability) {
      GameAvailability.available => _Pill(
        label: isSelected ? 'Selected' : 'Available now',
        bg: isSelected
            ? PwColors.magenta
            : PwColors.easy.withValues(alpha: 0.16),
        fg: isSelected
            ? Colors.white
            : (dark ? PwColors.easy : const Color(0xFF0B7A57)),
      ),
      GameAvailability.comingSoon => _Pill(
        label: 'Coming soon',
        bg: PwSurface.inkMuted(context, 0.06),
        fg: PwSurface.inkMuted(context, 0.45),
      ),
      GameAvailability.premium => _Pill(
        label: 'Premium',
        bg: PwColors.medium.withValues(alpha: 0.16),
        fg: dark ? PwColors.medium : PwColors.lightMediumInk,
      ),
    };

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: PwDurations.base,

        // Fixed card size
        width: double.infinity,
        height: compact ? 210 : 350,

        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: isSelected && dark
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    PwColors.magenta.withValues(alpha: 0.18),
                    PwColors.surface1,
                  ],
                )
              : null,
          color: isSelected && dark
              ? null
              : (dark ? PwColors.surfaceMuted : PwColors.lightSurface),
          border: Border.all(
            color: isSelected ? PwColors.magenta : PwSurface.border(context),
            width: isSelected ? 1.5 : 1,
          ),
          borderRadius: PwRadii.all(26),
          boxShadow: isSelected
              ? PwShadows.glow(PwColors.magenta, opacity: 0.8)
              : PwSurface.cardShadow(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (compact)
              GameArtwork(
                game: game,
                width: double.infinity,
                height: 96,
                radius: 18,
                opacity: dimmed ? 0.72 : 1,
              )
            else
              AspectRatio(
                aspectRatio: 1,
                child: GameArtwork(
                  game: game,
                  width: double.infinity,
                  height: double.infinity,
                  radius: 18,
                  opacity: dimmed ? 0.72 : 1,
                ),
              ),
            const SizedBox(height: 16),
            Text(
              game.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PwText.label(
                dimmed
                    ? PwSurface.inkMuted(context, 0.62)
                    : PwSurface.ink(context),
              ),
            ),
            if (!compact) ...[
              const SizedBox(height: 5),
              SizedBox(
                height: 32,
                child: Text(
                  game.mechanic,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: PwText.small(PwSurface.inkMuted(context, 0.42)),
                ),
              ),
              Text(
                game.tiersLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PwText.mono(PwSurface.inkMuted(context, 0.32), size: 10),
              ),
            ],
            const Spacer(),
            pill,
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: PwRadii.all(PwRadii.pill),
      ),
      child: Text(
        label,
        style: PwText.small(fg).copyWith(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
