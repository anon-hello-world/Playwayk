import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';

import '../../app_state.dart';
import '../../models/difficulty.dart';
import '../../routing/app_routes.dart';
import '../../services/alarm_service.dart';
import '../../services/local_data_repository.dart';
import '../../theme/app_text.dart';
import '../../theme/tokens.dart';
import '../../widgets/game_card.dart';
import '../../widgets/pw_buttons.dart';
import '../../widgets/time_wheel_picker.dart';
import '../authentication_screen.dart';

/// Board 02 · Onboarding 1–7 with a segmented progress bar, then sign in (8).
class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key});

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow>
    with SingleTickerProviderStateMixin {
  final _controller = PageController();
  late final AnimationController _fireController;
  bool _fireAnimationLoaded = false;
  int _index = 0;
  int _wakeHour = 7;
  int _wakeMinute = 20;
  bool _requestingPermissions = false;

  static const _steps = 7;

  @override
  void initState() {
    super.initState();
    _fireController = AnimationController(vsync: this);
  }

  @override
  void dispose() {
    _fireController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_index < 7) {
      _controller.nextPage(duration: PwDurations.base, curve: Curves.easeOut);
    } else {
      context.go(AppRoutes.authentication);
    }
  }

  void _back() {
    if (_index == 0) return;
    _controller.previousPage(duration: PwDurations.base, curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -1),
            radius: 1.2,
            colors: _index == 0
                ? const [Color(0xFF5B0B54), Color(0xFF26082F), PwColors.bgBase]
                : [PwColors.bgBase, PwColors.bgBase, PwColors.bgBase],
            stops: const [0, 0.45, 1],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              if (_index < _steps) _progress(),
              Expanded(
                child: PageView(
                  controller: _controller,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (i) => setState(() => _index = i),
                  children: [
                    _welcome(),
                    _problem(),
                    _howItWorks(),
                    _pickGame(),
                    _pickDifficulty(),
                    _wakeGoal(),
                    _permissions(),
                    _signIn(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _progress() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 22, 26, 0),
      child: Row(
        children: List.generate(_steps, (i) {
          return Expanded(
            child: Container(
              height: 4,
              margin: EdgeInsets.only(right: i == _steps - 1 ? 0 : 6),
              decoration: BoxDecoration(
                color: i <= _index ? PwColors.magenta : Colors.white24,
                borderRadius: PwRadii.all(PwRadii.pill),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _footer({required String label, bool showBack = true}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 34),
      child: Row(
        children: [
          if (showBack && _index > 0) ...[
            GestureDetector(
              onTap: _back,
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white24),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.arrow_back_rounded,
                  size: 20,
                  color: Colors.white70,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: PwPrimaryButton(label: label, onPressed: _next),
          ),
        ],
      ),
    );
  }

  // 01 Welcome
  Widget _welcome() {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    gradient: PwColors.primaryGradient,
                    borderRadius: PwRadii.all(32),
                    boxShadow: PwShadows.glow(PwColors.magenta),
                  ),
                  alignment: Alignment.center,
                  child: ClipRRect(
                    borderRadius: PwRadii.all(32),
                    child: Image.asset(
                      'assets/logo/playwayk_logo.png',
                      width: 104,
                      height: 104,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Text('playwayk', style: PwText.display(44)),
                const SizedBox(height: 14),
                Text(
                  "The alarm you can't dismiss\nuntil you beat it.",
                  textAlign: TextAlign.center,
                  style: PwText.rowTitle(Colors.white.withValues(alpha: 0.6)),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 34),
          child: Column(
            children: [
              PwPrimaryButton(label: 'Get started', onPressed: _next),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () => context.push(AppRoutes.authentication),
                child: SizedBox(
                  height: PwSizes.minTouch,
                  child: Center(
                    child: Text(
                      'I already have an account',
                      style: PwText.label(
                        Colors.white.withValues(alpha: 0.55),
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 02 The problem
  Widget _problem() {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 30, 32, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 300,
                  child: ClipRRect(
                    borderRadius: PwRadii.all(28),
                    child: Lottie.asset(
                      'assets/lottie/Fire.json',
                      controller: _fireController,
                      width: double.infinity,
                      height: 300,
                      fit: BoxFit.contain,
                      repeat: false,
                      frameRate: FrameRate.max,
                      onLoaded: (composition) {
                        if (_fireAnimationLoaded) return;
                        _fireAnimationLoaded = true;

                        // Adjust these values if the source animation has blank frames.
                        const double loopStart = 0.02;
                        const double loopEnd = 0.62;

                        final double loopFraction = loopEnd - loopStart;

                        final Duration loopPeriod = Duration(
                          microseconds:
                              (composition.duration.inMicroseconds *
                                      loopFraction)
                                  .round(),
                        );

                        _fireController
                          ..duration = composition.duration
                          ..value = loopStart
                          ..repeat(
                            min: loopStart,
                            max: loopEnd,
                            period: loopPeriod,
                          );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 34),
                Text(
                  "You've hit snooze\n4,318 times.",
                  style: PwText.titleXl(Colors.white).copyWith(fontSize: 34),
                ),
                const SizedBox(height: 16),
                Text(
                  'Not your fault — a half-asleep brain will always beat a '
                  'single button. So we took the button away.',
                  style: PwText.body(Colors.white.withValues(alpha: 0.58)),
                ),
              ],
            ),
          ),
        ),
        _footer(label: 'Continue'),
      ],
    );
  }

  // 03 How it works
  Widget _howItWorks() {
    Widget step(int n, String title, String body, String asset) => Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PwColors.surface1,
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
        borderRadius: PwRadii.all(24),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: ClipRRect(
              borderRadius: PwRadii.all(20),
              child: Image.asset(asset, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: PwText.rowTitle(Colors.white).copyWith(fontSize: 18),
                ),
                const SizedBox(height: 5),
                Text(
                  body,
                  style: PwText.small(Colors.white.withValues(alpha: 0.52)),
                ),
              ],
            ),
          ),
          Text(
            '$n',
            style: PwText.titleLg(Colors.white.withValues(alpha: 0.16)),
          ),
        ],
      ),
    );

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 34, 32, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How it works',
                  style: PwText.titleXl(Colors.white).copyWith(fontSize: 34),
                ),
                const SizedBox(height: 30),
                step(
                  1,
                  'Alarm rings',
                  'Loud, and it will not stop.',
                  'assets/images/alarm_rings.png',
                ),
                step(
                  2,
                  'Play to dismiss',
                  'Hit the target score to silence it.',
                  'assets/images/play_to_dismiss.png',
                ),
                step(
                  3,
                  "You're actually awake",
                  'Reflexes beat willpower.',
                  'assets/images/awake.png',
                ),
              ],
            ),
          ),
        ),
        _footer(label: 'Continue'),
      ],
    );
  }

  // 04 Pick your game
  Widget _pickGame() {
    final state = ref.watch(appStateProvider);
    final games = ref.watch(gameCatalogProvider);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 34, 32, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pick your game',
                style: PwText.titleXl(Colors.white).copyWith(fontSize: 34),
              ),
              const SizedBox(height: 12),
              Text(
                'You can change it any time. Fruit Slash is live today.',
                style: PwText.body(Colors.white.withValues(alpha: 0.55)),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(32, 28, 32, 28),
            itemCount: games.length,
            separatorBuilder: (_, _) => const SizedBox(width: 16),
            itemBuilder: (context, i) {
              final game = games[i];
              return SizedBox(
                width: 212,
                child: GameCard(
                  game: game,
                  isSelected: game.id == state.defaultGameId,
                  onTap: game.isPlayable
                      ? () {
                          ref
                              .read(appStateProvider.notifier)
                              .setDefaultGame(game.id);
                        }
                      : null,
                ),
              );
            },
          ),
        ),
        _footer(
          label:
              'Use ${ref.watch(localDataRepositoryProvider).gameById(state.defaultGameId).name}',
        ),
      ],
    );
  }

  // 05 Pick your difficulty
  Widget _pickDifficulty() {
    final state = ref.watch(appStateProvider);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(32, 34, 32, 20),
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pick your difficulty',
                    style: PwText.titleXl(Colors.white).copyWith(fontSize: 34),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Harder means more score before the noise stops.',
                    style: PwText.body(Colors.white.withValues(alpha: 0.55)),
                  ),
                  const SizedBox(height: 26),
                ],
              ),
              for (final spec in DifficultySpec.all)
                _difficultyCard(spec, state),
            ],
          ),
        ),
        _footer(label: 'Continue'),
      ],
    );
  }

  Widget _difficultyCard(DifficultySpec spec, AppState state) {
    final bool selected = state.defaultDifficulty == spec.difficulty;
    final Color accent = spec.color;

    return Semantics(
      button: true,
      selected: selected,
      label: '${spec.label} difficulty',
      hint: 'Tap to select this difficulty.',
      child: AnimatedScale(
        scale: selected ? 1.015 : 1,
        duration: PwDurations.base,
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: PwDurations.base,
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            borderRadius: PwRadii.all(26),
            boxShadow: [
              if (selected) ...PwShadows.glow(accent, opacity: 0.35),
              BoxShadow(
                color: Colors.black.withValues(alpha: selected ? 0.22 : 0.12),
                blurRadius: selected ? 28 : 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: PwRadii.all(26),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: PwRadii.all(26),
              splashColor: accent.withValues(alpha: 0.12),
              highlightColor: accent.withValues(alpha: 0.06),
              onTap: () {
                ref
                    .read(appStateProvider.notifier)
                    .setDefaultDifficulty(spec.difficulty);
              },
              child: Ink(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: selected
                        ? [
                            accent.withValues(alpha: 0.22),
                            accent.withValues(alpha: 0.07),
                            PwColors.surface1,
                          ]
                        : [
                            PwColors.surface1,
                            Color.lerp(PwColors.surface1, accent, 0.045)!,
                            PwColors.surface1,
                          ],
                    stops: const [0, 0.48, 1],
                  ),
                  border: Border.all(
                    color: selected
                        ? accent.withValues(alpha: 0.8)
                        : Colors.white.withValues(alpha: 0.08),
                    width: selected ? 1.7 : 1,
                  ),
                  borderRadius: PwRadii.all(26),
                ),
                child: Stack(
                  children: [
                    // Decorative accent glow.
                    Positioned(
                      top: -55,
                      right: -35,
                      child: AnimatedContainer(
                        duration: PwDurations.base,
                        width: selected ? 150 : 125,
                        height: selected ? 150 : 125,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: accent.withValues(
                            alpha: selected ? 0.13 : 0.055,
                          ),
                        ),
                      ),
                    ),

                    // Small decorative line.
                    Positioned(
                      top: 0,
                      left: 36,
                      right: 36,
                      child: AnimatedContainer(
                        duration: PwDurations.base,
                        height: 1,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.transparent,
                              accent.withValues(alpha: selected ? 0.75 : 0.12),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AnimatedContainer(
                                duration: PwDurations.base,
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: accent.withValues(
                                    alpha: selected ? 0.18 : 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(
                                    color: accent.withValues(
                                      alpha: selected ? 0.5 : 0.2,
                                    ),
                                  ),
                                  boxShadow: selected
                                      ? [
                                          BoxShadow(
                                            color: accent.withValues(
                                              alpha: 0.25,
                                            ),
                                            blurRadius: 18,
                                          ),
                                        ]
                                      : null,
                                ),
                                alignment: Alignment.center,
                                child: AnimatedSwitcher(
                                  duration: PwDurations.base,
                                  transitionBuilder: (child, animation) {
                                    return ScaleTransition(
                                      scale: animation,
                                      child: FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: Icon(
                                    selected
                                        ? Icons.bolt_rounded
                                        : Icons.speed_rounded,
                                    key: ValueKey(selected),
                                    size: 22,
                                    color: accent,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      spec.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: PwText.titleLg(Colors.white),
                                    ),
                                    const SizedBox(height: 4),
                                    AnimatedDefaultTextStyle(
                                      duration: PwDurations.base,
                                      style: TextStyle(
                                        color: selected
                                            ? accent.withValues(alpha: 0.9)
                                            : Colors.white.withValues(
                                                alpha: 0.45,
                                              ),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 0.2,
                                      ),
                                      child: Text(
                                        selected
                                            ? 'Currently selected'
                                            : 'Tap to select',
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 10),

                              AnimatedContainer(
                                duration: PwDurations.base,
                                // Overshooting curves can interpolate an
                                // absent BoxShadow to a negative blur radius.
                                curve: Curves.easeOutCubic,
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? accent
                                      : Colors.white.withValues(alpha: 0.04),
                                  border: Border.all(
                                    color: selected
                                        ? accent
                                        : Colors.white.withValues(alpha: 0.16),
                                    width: 1.5,
                                  ),
                                  shape: BoxShape.circle,
                                  boxShadow: selected
                                      ? [
                                          BoxShadow(
                                            color: accent.withValues(
                                              alpha: 0.35,
                                            ),
                                            blurRadius: 14,
                                          ),
                                        ]
                                      : null,
                                ),
                                alignment: Alignment.center,
                                child: AnimatedSwitcher(
                                  duration: PwDurations.base,
                                  child: selected
                                      ? const Icon(
                                          Icons.check_rounded,
                                          key: ValueKey('selected'),
                                          size: 18,
                                          color: PwColors.bgBase,
                                        )
                                      : const SizedBox(
                                          key: ValueKey('unselected'),
                                        ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 18),

                          Row(
                            children: [
                              Expanded(
                                child: _difficultyMetric(
                                  icon: Icons.flag_rounded,
                                  label: 'TARGET',
                                  value: '${spec.targetScore} pts',
                                  accent: accent,
                                  active: selected,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _difficultyMetric(
                                  icon: Icons.schedule_rounded,
                                  label: 'EST. TIME',
                                  value: spec.estimate,
                                  accent: accent,
                                  active: selected,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _difficultyMetric({
    required IconData icon,
    required String label,
    required String value,
    required Color accent,
    required bool active,
  }) {
    return AnimatedContainer(
      duration: PwDurations.base,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: active
            ? accent.withValues(alpha: 0.09)
            : Colors.white.withValues(alpha: 0.035),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active
              ? accent.withValues(alpha: 0.22)
              : Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: active ? 0.16 : 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 16,
              color: active ? accent : Colors.white.withValues(alpha: 0.55),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.42),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 06 Wake-up goal
  Widget _wakeGoal() {
    final bedtime = _bedtimeLabel();
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 36, 24, 0),
            child: Column(
              children: [
                Text(
                  'What time do you\nwant to wake up?',
                  textAlign: TextAlign.center,
                  style: PwText.titleXl(Colors.white).copyWith(fontSize: 32),
                ),
                const SizedBox(height: 30),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    color: PwColors.bgBase.withValues(alpha: 0.55),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.1),
                    ),
                    borderRadius: PwRadii.all(32),
                  ),
                  child: TimeWheelPicker(
                    hour: _wakeHour,
                    minute: _wakeMinute,
                    onChanged: (h, m) => setState(() {
                      _wakeHour = h;
                      _wakeMinute = m;
                    }),
                  ),
                ),
                const SizedBox(height: 26),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: PwColors.surface1,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.07),
                    ),
                    borderRadius: PwRadii.all(22),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: PwColors.easy.withValues(alpha: 0.15),
                          borderRadius: PwRadii.all(13),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '8h',
                          style: PwText.mono(
                            PwColors.easy,
                            size: 14,
                          ).copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            style: PwText.small(
                              Colors.white.withValues(alpha: 0.62),
                            ),
                            children: [
                              const TextSpan(text: 'Sleeping by '),
                              TextSpan(
                                text: bedtime,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const TextSpan(text: ' gets you a full 8 hours.'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        _footer(label: 'Set ${_wakeLabel()}'),
      ],
    );
  }

  String _wakeLabel() {
    final h12 = _wakeHour % 12 == 0 ? 12 : _wakeHour % 12;
    return '$h12:${_wakeMinute.toString().padLeft(2, '0')} '
        '${_wakeHour < 12 ? 'AM' : 'PM'}';
  }

  String _bedtimeLabel() {
    final bed = DateTime(
      2026,
      1,
      1,
      _wakeHour,
      _wakeMinute,
    ).subtract(const Duration(hours: 8));
    final h12 = bed.hour % 12 == 0 ? 12 : bed.hour % 12;
    return '$h12:${bed.minute.toString().padLeft(2, '0')} '
        '${bed.hour < 12 ? 'AM' : 'PM'}';
  }

  // 07 Permissions priming
  Widget _permissions() {
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;
    Widget card(String title, String body, String tag, Color tint) => Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PwColors.surface1,
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
        borderRadius: PwRadii.all(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.14),
                  borderRadius: PwRadii.all(14),
                ),
                alignment: Alignment.center,
                child: Icon(Icons.shield_rounded, size: 20, color: tint),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(title, style: PwText.rowTitle(Colors.white)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tint == PwColors.medium
                      ? PwColors.medium.withValues(alpha: 0.14)
                      : Colors.white.withValues(alpha: 0.07),
                  borderRadius: PwRadii.all(PwRadii.pill),
                ),
                child: Text(
                  tag,
                  style: PwText.mono(
                    tint == PwColors.medium
                        ? PwColors.medium
                        : Colors.white.withValues(alpha: 0.5),
                    size: 11,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(body, style: PwText.small(Colors.white.withValues(alpha: 0.5))),
        ],
      ),
    );

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(32, 34, 32, 0),
            children: [
              Text(
                isIOS
                    ? "One permission,\nthen we're done"
                    : "Three permissions,\nthen we're done",
                style: PwText.titleXl(Colors.white).copyWith(fontSize: 34),
              ),
              const SizedBox(height: 12),
              Text(
                "An alarm that can't fire isn't an alarm. Here's exactly what "
                'each one does.',
                style: PwText.body(Colors.white.withValues(alpha: 0.55)),
              ),
              const SizedBox(height: 26),
              if (isIOS)
                card(
                  'Notifications & alarm sound',
                  'Allows Playwayk to alert you at the scheduled time.',
                  'REQUIRED',
                  PwColors.magenta,
                )
              else ...[
                card(
                  'Notifications',
                  'Shows the alarm alert with sound and vibration.',
                  'REQUIRED',
                  PwColors.magenta,
                ),
                card(
                  'Exact alarms',
                  '6:40 means 6:40 — not "somewhere around then".',
                  'REQUIRED',
                  PwColors.magenta,
                ),
                card(
                  'Full-screen alarms',
                  'Lets the ringing screen appear over the lock screen.',
                  'REQUIRED',
                  PwColors.magenta,
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 34),
          child: Column(
            children: [
              PwPrimaryButton(
                label: _requestingPermissions
                    ? 'Opening settings…'
                    : isIOS
                    ? 'Allow notifications'
                    : 'Allow all three',
                onPressed: _requestingPermissions
                    ? null
                    : _requestRequiredPermissions,
              ),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: _next,
                child: SizedBox(
                  height: 52,
                  child: Center(
                    child: Text(
                      'Decide one at a time',
                      style: PwText.label(
                        Colors.white.withValues(alpha: 0.42),
                        weight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _requestRequiredPermissions() async {
    setState(() => _requestingPermissions = true);
    await ref.read(alarmServiceProvider).requestRequiredPermissions();
    ref.invalidate(alarmPermissionStatusProvider);
    if (!mounted) return;
    setState(() => _requestingPermissions = false);
    _next();
  }

  // 08 Sign in
  Widget _signIn() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 0, 32, 34),
      child: Column(
        children: [
          const Expanded(child: AuthIntro()),
          AuthButtons(
            onAuthenticated: () async {
              if (mounted) context.go(AppRoutes.alarms);
            },
          ),
        ],
      ),
    );
  }
}
