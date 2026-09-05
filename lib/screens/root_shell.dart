import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_text.dart';
import '../theme/tokens.dart';

/// Alarms / Games / Stats / Settings. Bar is 98dp with a gradient scrim so
/// content fades under it.
class RootShell extends StatelessWidget {
  const RootShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _tabs = [
    PwNavItem('Alarms', Icons.alarm_rounded),
    PwNavItem('Games', Icons.sports_esports_rounded),
    PwNavItem('Stats', Icons.insights_rounded),
    PwNavItem('Settings', Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: PwSurface.bg(context),
      body: navigationShell,
      bottomNavigationBar: PwBottomNav(
        index: navigationShell.currentIndex,
        items: _tabs,
        onChanged: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}

class PwNavItem {
  const PwNavItem(this.label, this.icon);
  final String label;
  final IconData icon;
}

class PwBottomNav extends StatelessWidget {
  const PwBottomNav({
    super.key,
    required this.index,
    required this.items,
    required this.onChanged,
  });

  final int index;
  final List<PwNavItem> items;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final bg = PwSurface.bg(context);
    return Container(
      height: PwSizes.navBarHeight,
      padding: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bg.withValues(alpha: 0), bg.withValues(alpha: 0.97), bg],
          stops: const [0, 0.45, 1],
        ),
      ),
      child: Row(
        children: List.generate(items.length, (i) {
          final active = i == index;
          final item = items[i];
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(i),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: active ? PwColors.primaryGradient : null,
                      borderRadius: PwRadii.all(9),
                      boxShadow: active
                          ? [
                              BoxShadow(
                                color: PwColors.magenta.withValues(alpha: 0.9),
                                blurRadius: 16,
                                spreadRadius: -6,
                                offset: const Offset(0, 6),
                              ),
                            ]
                          : const [],
                    ),
                    child: Icon(
                      item.icon,
                      size: 18,
                      color: active
                          ? Colors.white
                          : PwSurface.inkMuted(context, 0.38),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.label,
                    style:
                        PwText.small(
                          active
                              ? PwSurface.ink(context)
                              : PwSurface.inkMuted(context, 0.38),
                        ).copyWith(
                          fontSize: 10,
                          fontWeight: active
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
