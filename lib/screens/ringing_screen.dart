import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/alarm.dart';
import '../models/difficulty.dart';
import '../providers/alarm_provider.dart';
import '../routing/app_routes.dart';
import '../services/alarm_scheduler.dart';
import '../services/local_data_repository.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';
import '../widgets/pw_buttons.dart';
import '../widgets/playwayk_wordmark.dart';

/// Board 05 · the most important screen in the app.
/// Full bleed, no nav, no back affordance. Only cheap action is snooze;
/// the expensive one is a two-second hold.
class RingingScreen extends ConsumerStatefulWidget {
  const RingingScreen({super.key, required this.alarm});

  final Alarm alarm;

  @override
  ConsumerState<RingingScreen> createState() => _RingingScreenState();
}

class _RingingScreenState extends ConsumerState<RingingScreen> {
  late int _snoozesLeft;
  late final Timer _clock;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _snoozesLeft = ref
        .read(alarmSchedulerProvider)
        .remainingSnoozes(widget.alarm);
    unawaited(
      ref.read(alarmSchedulerProvider).startAudioPlayback(widget.alarm),
    );
    _clock = Timer.periodic(const Duration(seconds: 10), (_) {
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.alarm.difficultyLevel.spec;
    final game = ref
        .watch(localDataRepositoryProvider)
        .gameById(widget.alarm.gameId);
    final h12 = _now.hour % 12 == 0 ? 12 : _now.hour % 12;
    final time = '$h12:${_now.minute.toString().padLeft(2, '0')}';

    return PopScope(
      // No back affordance — the alarm owns the screen.
      canPop: false,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.75),
              radius: 1.2,
              colors: [
                PwColors.magenta,
                Color(0xFFA3128C),
                PwColors.plumDeep,
                PwColors.bgBase,
              ],
              stops: [0, 0.32, 0.62, 1],
            ),
          ),
          child: Stack(
            children: [
              // Two expanding rings echo the alarm sound.
              const _EchoRing(delay: Duration.zero),
              const _EchoRing(delay: Duration(milliseconds: 900)),
              const SafeArea(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: PlaywaykWordmark(),
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 60),
                    Text(
                      'ALARM',
                      style: PwText.overline(
                        Colors.white.withValues(alpha: 0.8),
                        size: 13,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(time, style: PwText.display(116)),
                    const SizedBox(height: 10),
                    Text(
                      _now.hour < 12 ? 'AM' : 'PM',
                      style: PwText.titleLg(
                        Colors.white.withValues(alpha: 0.72),
                      ).copyWith(fontSize: 26),
                    ),
                    const SizedBox(height: 26),
                    Text(
                      widget.alarm.label,
                      style: PwText.titleLg(
                        Colors.white,
                      ).copyWith(fontSize: 25),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: PwColors.bgBase.withValues(alpha: 0.42),
                        borderRadius: PwRadii.all(PwRadii.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: spec.color,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(color: spec.color, blurRadius: 14),
                              ],
                            ),
                          ),
                          const SizedBox(width: 9),
                          Flexible(
                            child: Text(
                              '${game.name} • ${spec.label} (Score ${widget.alarm.targetScore})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: PwText.label(Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(26, 0, 26, 34),
                      child: Column(
                        children: [
                          PwSlideToPlay(
                            subtitle:
                                '${game.name} · ${widget.alarm.targetScore} points',
                            onCompleted: () => context.push(
                              AppRoutes.gamePlay,
                              extra: widget.alarm,
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (widget.alarm.allowSnooze && _snoozesLeft > 0)
                            PwSecondaryButton(
                              label: 'Snooze',
                              trailing: '$_snoozesLeft left',
                              height: 68,
                              textColor: Colors.white,
                              borderColor: Colors.white.withValues(alpha: 0.4),
                              onPressed: _snooze,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _snooze() async {
    final scheduled = await ref
        .read(alarmSchedulerProvider)
        .snooze(widget.alarm);
    if (!mounted) return;
    if (scheduled) {
      ref.read(activeRingingAlarmProvider.notifier).state = null;
      context.go(AppRoutes.alarms);
    } else {
      setState(() => _snoozesLeft = 0);
    }
  }
}

class _EchoRing extends StatefulWidget {
  const _EchoRing({required this.delay});
  final Duration delay;

  @override
  State<_EchoRing> createState() => _EchoRingState();
}

class _EchoRingState extends State<_EchoRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _c.repeat();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 130,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Center(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) => Transform.scale(
              scale: 0.9 + _c.value * 0.6,
              child: Opacity(
                opacity: (1 - _c.value) * 0.7,
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
