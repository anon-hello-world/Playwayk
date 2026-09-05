import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app_state.dart';
import '../models/alarm.dart';
import '../models/auth_user.dart';
import '../routing/app_routes.dart';
import '../providers/alarm_provider.dart';
import '../services/alarm_repository.dart';
import '../services/auth_service.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';
import '../widgets/alarm_card.dart';
import '../widgets/art_placeholder.dart';
import '../widgets/common.dart';
import '../widgets/pw_buttons.dart';

String homeGreetingForHour(int hour) {
  assert(hour >= 0 && hour <= 23);
  if (hour >= 18 || hour < 6) return 'GOOD NIGHT';
  if (hour < 12) return 'GOOD MORNING';
  return 'GOOD AFTERNOON';
}

/// Board 03 · Home. Hero + list + floating "New alarm" over a full scrim so
/// no card is ever bisected by the button.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alarms = ref.watch(alarmListProvider);
    final user =
        ref.watch(authStateProvider).whenOrNull(data: (user) => user) ??
        ref.read(authServiceProvider).currentUser;
    final next = _nextAlarm(alarms);
    final backgroundAsset = PwSurface.isDark(context)
        ? 'assets/background_ref/home_background.png'
        : 'assets/background_ref/home_lite_background.png';

    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            backgroundAsset,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
          ),
        ),
        SafeArea(
          bottom: false,
          child: alarms.isNotEmpty
              ? _list(context, ref, alarms, next, user)
              : Column(
                  children: [
                    _header(context, user),
                    Expanded(
                      child: EmptyState(
                        title: 'No alarms yet',
                        body:
                            "Set one and pick the game you'll have to beat to turn it off.",
                        art: SizedBox(
                          width: 180,
                          height: 180,
                          child: ArtPlaceholder(
                            radius: 50,
                            tint: PwColors.violet,
                            label: 'sleeping clock',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 190),
                  ],
                ),
        ),
        Positioned(left: 0, right: 0, bottom: 0, child: const BottomScrim()),
        Positioned(
          left: 24,
          right: 24,
          bottom: 112,
          child: PwPrimaryButton(
            label: alarms.isNotEmpty ? 'New alarm' : 'Set your first alarm',
            icon: Icons.add_rounded,
            onPressed: () => _openEditor(context, ref, null),
          ),
        ),
      ],
    );
  }

  Widget _list(
    BuildContext context,
    WidgetRef ref,
    List<Alarm> alarms,
    Alarm? next,
    AuthUser? user,
  ) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 200),
      children: [
        _header(context, user),
        if (next != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
            child: NextAlarmHero(
              alarm: next,
              onTap: () => _openEditor(context, ref, next),
            ),
          ),
        const SizedBox(height: 22),
        for (final alarm in alarms)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
            child: AlarmCard(
              alarm: alarm,
              onToggle: (value) async {
                await ref
                    .read(alarmListProvider.notifier)
                    .toggleEnabled(alarm.id, value);
              },
              onTap: () => _openEditor(context, ref, alarm),
            ),
          ),
      ],
    );
  }

  Widget _header(BuildContext context, AuthUser? user) {
    final dark = PwSurface.isDark(context);
    final hour = DateTime.now().hour;
    final greeting = homeGreetingForHour(hour);
    final displayName = user?.displayName?.trim();
    final email = user?.email?.trim();
    final firstName = displayName?.isNotEmpty == true
        ? displayName!.split(RegExp(r'\s+')).first
        : email?.isNotEmpty == true
        ? email!.split('@').first
        : 'THERE';
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$greeting, ${firstName.toUpperCase()}',
                style: PwText.overline(
                  dark ? PwColors.accentTint : PwColors.lightAccentInk,
                ),
              ),
              const SizedBox(height: 8),
              Text('Alarms', style: PwText.titleXl(PwSurface.ink(context))),
            ],
          ),
          const Spacer(),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: PwSurface.inkMuted(context, 0.07),
              border: Border.all(color: PwSurface.border(context)),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.bedtime_rounded,
              size: 20,
              color: PwSurface.inkMuted(context, 0.55),
            ),
          ),
        ],
      ),
    );
  }

  void _openEditor(BuildContext context, WidgetRef ref, Alarm? alarm) {
    final state = ref.read(appStateProvider);
    final isNew = alarm == null;
    final draft = (alarm ?? state.draftAlarm()).copy();
    context.push(
      isNew ? AppRoutes.newAlarm : AppRoutes.editAlarm(draft.id),
      extra: AlarmEditorRouteData(alarm: draft, isNew: isNew),
    );
  }

  Alarm? _nextAlarm(List<Alarm> alarms) {
    final enabled = alarms
        .where((alarm) => alarm.enabled)
        .toList(growable: false);
    if (enabled.isEmpty) return null;
    enabled.sort(
      (first, second) =>
          first.nextOccurrence().compareTo(second.nextOccurrence()),
    );
    return enabled.first;
  }
}
