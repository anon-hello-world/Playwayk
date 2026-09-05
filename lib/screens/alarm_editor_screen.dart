import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app_state.dart';
import '../models/alarm.dart';
import '../models/difficulty.dart';
import '../routing/app_routes.dart';
import '../providers/alarm_provider.dart';
import '../services/alarm_repository.dart';
import '../services/local_data_repository.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';
import '../widgets/art_placeholder.dart';
import '../widgets/common.dart';
import '../widgets/difficulty_widgets.dart';
import '../widgets/pw_buttons.dart';
import '../widgets/pw_toggle.dart';
import '../widgets/time_wheel_picker.dart';

/// Board 03 · Alarm editor (screens 12a + 12b are one scroll view).
class AlarmEditorScreen extends ConsumerStatefulWidget {
  const AlarmEditorScreen({super.key, required this.alarm, this.isNew = false});

  final Alarm alarm;
  final bool isNew;

  @override
  ConsumerState<AlarmEditorScreen> createState() => _AlarmEditorScreenState();
}

class _AlarmEditorScreenState extends ConsumerState<AlarmEditorScreen> {
  late final Alarm _draft = widget.alarm;
  late final TextEditingController _label = TextEditingController(
    text: _draft.label,
  );

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final game = ref.watch(localDataRepositoryProvider).gameById(_draft.gameId);
    final ink = PwSurface.ink(context);

    return Scaffold(
      backgroundColor: PwSurface.bg(context),
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _appBar(context),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      PwSpace.gutter,
                      8,
                      PwSpace.gutter,
                      150,
                    ),
                    children: [
                      TimeWheelPicker(
                        hour: _draft.hour,
                        minute: _draft.minute,
                        use24Hour: state.use24HourTime,
                        onChanged: (h, m) => setState(() {
                          _draft.hour = h;
                          _draft.minute = m;
                        }),
                      ),
                      const SectionHeader('Repeat'),
                      DayChipRow(
                        selected: _draft.repeatDays,
                        onToggle: (day) => setState(() {
                          _draft.repeatDays.contains(day)
                              ? _draft.repeatDays.remove(day)
                              : _draft.repeatDays.add(day);
                          _draft.repeatDays.sort();
                        }),
                      ),
                      const SizedBox(height: 22),
                      SettingsGroup(
                        children: [
                          _labelRow(context),
                          SettingsRow(
                            title: 'Sound',
                            value: _draft.soundId == 'default'
                                ? 'Default'
                                : _draft.soundId,
                            trailing: Padding(
                              padding: const EdgeInsets.only(left: 10),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: PwColors.magenta.withValues(
                                    alpha: 0.16,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.play_arrow_rounded,
                                  size: 18,
                                  color: PwSurface.isDark(context)
                                      ? PwColors.accentTint
                                      : PwColors.lightAccentInk,
                                ),
                              ),
                            ),
                            kind: SettingsRowKind.value,
                            onTap: () {},
                          ),
                          SettingsRow(
                            title: 'Volume ramp',
                            subtitle: 'Fades in over 30s',
                            kind: SettingsRowKind.toggle,
                            trailing: PwToggle(
                              value: _draft.volumeRamp,
                              onChanged: (v) =>
                                  setState(() => _draft.volumeRamp = v),
                            ),
                          ),
                          SettingsRow(
                            title: 'Vibrate',
                            kind: SettingsRowKind.toggle,
                            trailing: PwToggle(
                              value: _draft.vibrate,
                              onChanged: (v) =>
                                  setState(() => _draft.vibrate = v),
                            ),
                          ),
                        ],
                      ),
                      const SectionHeader('Game & difficulty'),
                      _gameCard(context, game),
                      const SectionHeader('Snooze'),
                      _snoozeCard(context),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _footer(context, state, ink),
          ),
        ],
      ),
    );
  }

  Widget _appBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(PwSpace.gutter, 16, PwSpace.gutter, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: PwSurface.inkMuted(context, 0.08),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.arrow_back_rounded,
                size: 20,
                color: PwSurface.inkMuted(context, 0.7),
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Text(
                widget.isNew ? 'New alarm' : 'Edit alarm',
                style: PwText.rowTitle(PwSurface.ink(context)),
              ),
            ),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }

  Widget _labelRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          SizedBox(
            width: 88,
            child: Text(
              'Label',
              style: PwText.label(
                PwSurface.inkMuted(context, 0.5),
                weight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: TextField(
              controller: _label,
              onChanged: (v) => _draft.label = v,
              cursorColor: PwColors.magenta,
              style: PwText.label(PwSurface.ink(context)),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(vertical: 18),
                hintText: 'Standup',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _gameCard(BuildContext context, MiniGame game) {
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
          GestureDetector(
            onTap: () async {
              final picked = await context.push<MiniGame>(AppRoutes.gamePicker);
              if (picked != null) setState(() => _draft.gameId = picked.id);
            },
            child: Row(
              children: [
                GameArtChip(game: game),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        game.name,
                        style: PwText.label(PwSurface.ink(context)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        game.mechanic,
                        style: PwText.small(PwSurface.inkMuted(context, 0.45)),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: PwSurface.inkMuted(context, 0.35),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          DifficultySelector(
            selected: _draft.difficultyLevel,
            onChanged: (difficulty) => setState(() {
              _draft.difficulty = difficulty.label;
              _draft.targetScore = difficulty.targetScore;
            }),
          ),
          const SizedBox(height: 14),
          DifficultySummary(difficulty: _draft.difficultyLevel),
        ],
      ),
    );
  }

  Widget _snoozeCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
      decoration: BoxDecoration(
        color: PwSurface.card(context),
        border: Border.all(color: PwSurface.border(context)),
        borderRadius: PwRadii.all(24),
        boxShadow: PwSurface.cardShadow(context),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Allow snooze',
                  style: PwText.label(PwSurface.ink(context)),
                ),
              ),
              PwToggle(
                value: _draft.allowSnooze,
                onChanged: (v) => setState(() => _draft.allowSnooze = v),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Opacity(
            opacity: _draft.allowSnooze ? 1 : 0.4,
            child: Column(
              children: [
                PwSegmented<int>(
                  values: const [5, 10, 15],
                  selected: _draft.snoozeMinutes,
                  labelOf: (m) => '$m min',
                  onChanged: (m) => setState(() => _draft.snoozeMinutes = m),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Max snoozes',
                        style: PwText.label(
                          PwSurface.inkMuted(context, 0.6),
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    _stepper(context),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepper(BuildContext context) {
    Widget button(IconData icon, VoidCallback onTap) => GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: PwSurface.inkMuted(context, 0.06),
          borderRadius: PwRadii.all(13),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 18, color: PwSurface.inkMuted(context, 0.7)),
      ),
    );

    return Row(
      children: [
        button(
          Icons.remove_rounded,
          () => setState(
            () => _draft.maxSnoozes = (_draft.maxSnoozes - 1).clamp(0, 5),
          ),
        ),
        SizedBox(
          width: 42,
          child: Center(
            child: Text(
              '${_draft.maxSnoozes}',
              style: PwText.titleLg(
                PwSurface.ink(context),
              ).copyWith(fontSize: 19),
            ),
          ),
        ),
        button(
          Icons.add_rounded,
          () => setState(
            () => _draft.maxSnoozes = (_draft.maxSnoozes + 1).clamp(0, 5),
          ),
        ),
      ],
    );
  }

  Widget _footer(BuildContext context, AppState state, Color ink) {
    final bg = PwSurface.bg(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        PwSpace.gutter,
        44,
        PwSpace.gutter,
        30,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bg.withValues(alpha: 0), bg.withValues(alpha: 0.97), bg],
          stops: const [0, 0.22, 0.44],
        ),
      ),
      child: Row(
        children: [
          if (!widget.isNew) ...[
            SizedBox(
              width: 60,
              child: PwDestructiveButton(
                label: 'del',
                onPressed: () => _confirmDelete(context),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: PwPrimaryButton(
              label: 'Save alarm',
              onPressed: () async {
                await ref.read(alarmListProvider.notifier).saveAlarm(_draft);
                if (!context.mounted) return;
                showPwToast(
                  context,
                  'Alarm saved · ${_draft.timeLabel} ${_draft.meridiem}',
                );
                context.pop();
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Destructive actions are hold-to-confirm, never a single tap.
  void _confirmDelete(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.fromLTRB(26, 12, 26, 34),
        decoration: BoxDecoration(
          color: PwSurface.card(context),
          border: Border.all(color: PwColors.hard.withValues(alpha: 0.4)),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(38)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: PwSurface.inkMuted(context, 0.2),
                borderRadius: PwRadii.all(PwRadii.pill),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Delete this alarm?',
              style: PwText.titleXl(PwSurface.ink(context)),
            ),
            const SizedBox(height: 12),
            Text(
              'Hold the ring for two seconds to confirm.',
              style: PwText.body(PwSurface.inkMuted(context, 0.55)),
            ),
            const SizedBox(height: 24),
            PwHoldToConfirm(
              label: 'Hold to delete',
              confirmedLabel: 'Deleted',
              caption: 'This cannot be undone',
              innerLabel: 'del',
              onConfirmed: () async {
                await ref
                    .read(alarmListProvider.notifier)
                    .deleteAlarm(_draft.id);
                if (!sheetContext.mounted || !context.mounted) return;
                Navigator.of(sheetContext).pop();
                context.pop();
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
