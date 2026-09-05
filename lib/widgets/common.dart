import 'package:flutter/material.dart';

import '../theme/app_text.dart';
import '../theme/tokens.dart';

/// Mono overline used above every group of cards.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.label, {super.key, this.top = 24, this.bottom = 12});

  final String label;
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: top, bottom: bottom),
      child: Text(
        label.toUpperCase(),
        style: PwText.overline(PwSurface.inkMuted(context, 0.4)),
      ),
    );
  }
}

/// Grouped card that hosts [SettingsRow]s with hairline dividers.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: PwSurface.card(context),
        border: Border.all(color: PwSurface.border(context)),
        borderRadius: PwRadii.all(24),
        boxShadow: PwSurface.cardShadow(context),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i != children.length - 1)
              Divider(
                height: 1,
                thickness: 1,
                color: PwSurface.border(context),
              ),
          ],
        ],
      ),
    );
  }
}

enum SettingsRowKind { chevron, value, toggle, plain }

class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.kind = SettingsRowKind.chevron,
    this.onTap,
    this.destructive = false,
  });

  final String title;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final SettingsRowKind kind;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final dark = PwSurface.isDark(context);
    final ink = destructive
        ? (dark ? PwColors.hard : PwColors.lightHardInk)
        : PwSurface.ink(context);

    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: PwSizes.minTouch),
        padding: EdgeInsets.symmetric(
          horizontal: 18,
          vertical: kind == SettingsRowKind.toggle ? 8 : 16,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title, style: PwText.label(ink)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      style: PwText.small(PwSurface.inkMuted(context, 0.42)),
                    ),
                  ],
                ],
              ),
            ),
            if (value != null)
              Text(
                value!,
                style: PwText.label(
                  PwSurface.inkMuted(context, 0.5),
                  weight: FontWeight.w600,
                ),
              ),
            ?trailing,
            if (kind == SettingsRowKind.chevron ||
                kind == SettingsRowKind.value) ...[
              const SizedBox(width: 10),
              Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: PwSurface.inkMuted(context, 0.3),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.valueColor,
  });

  final String label;
  final String value;
  final String? caption;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: PwSurface.card(context),
        border: Border.all(color: PwSurface.border(context)),
        borderRadius: PwRadii.all(24),
        boxShadow: PwSurface.cardShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: PwText.overline(PwSurface.inkMuted(context, 0.4), size: 9.5),
          ),
          const SizedBox(height: 7),
          Text(
            value,
            style: PwText.titleLg(
              valueColor ?? PwSurface.ink(context),
            ).copyWith(fontSize: 26),
          ),
          if (caption != null) ...[
            const SizedBox(height: 5),
            Text(
              caption!,
              style: PwText.small(PwSurface.inkMuted(context, 0.45)),
            ),
          ],
        ],
      ),
    );
  }
}

/// Bottom scrim that content fades under, so a floating button never
/// bisects a card (fix from the design review).
class BottomScrim extends StatelessWidget {
  const BottomScrim({super.key, this.height = 236});

  final double height;

  @override
  Widget build(BuildContext context) {
    final bg = PwSurface.bg(context);
    return IgnorePointer(
      child: Container(
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [bg.withValues(alpha: 0), bg.withValues(alpha: 0.97), bg],
            stops: const [0, 0.2, 0.4],
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.body,
    required this.art,
  });

  final String title;
  final String body;
  final Widget art;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 44),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          art,
          const SizedBox(height: 22),
          Text(
            title,
            textAlign: TextAlign.center,
            style: PwText.titleXl(PwSurface.ink(context)),
          ),
          const SizedBox(height: 12),
          Text(
            body,
            textAlign: TextAlign.center,
            style: PwText.body(PwSurface.inkMuted(context, 0.5)),
          ),
        ],
      ),
    );
  }
}

/// Toast: mint dot, copy, optional Undo. Rises 20px, holds 3s.
void showPwToast(BuildContext context, String message, {VoidCallback? onUndo}) {
  final dark = PwSurface.isDark(context);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 3),
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark
          ? PwColors.surface2.withValues(alpha: 0.96)
          : PwColors.lightSurface,
      elevation: 12,
      shape: RoundedRectangleBorder(
        borderRadius: PwRadii.all(22),
        side: BorderSide(color: PwSurface.border(context)),
      ),
      content: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
              color: PwColors.easy,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: PwText.label(
                PwSurface.ink(context),
                weight: FontWeight.w600,
              ),
            ),
          ),
          if (onUndo != null)
            GestureDetector(
              onTap: onUndo,
              child: Text(
                'Undo',
                style: PwText.small(
                  dark ? PwColors.accentTint : PwColors.lightAccentInk,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    ),
  );
}
