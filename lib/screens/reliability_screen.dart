import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app_state.dart';
import '../models/alarm.dart';
import '../models/alarm_permission_status.dart';
import '../routing/app_routes.dart';
import '../services/alarm_repository.dart';
import '../services/alarm_service.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

/// Board 06 · Reliability sub-screen. Status hero mirrors the worst check;
/// the test button counts down in place, then fires the real ringing screen.
class ReliabilityScreen extends ConsumerStatefulWidget {
  const ReliabilityScreen({super.key});

  @override
  ConsumerState<ReliabilityScreen> createState() => _ReliabilityScreenState();
}

class _ReliabilityScreenState extends ConsumerState<ReliabilityScreen>
    with WidgetsBindingObserver {
  int? _countdown;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(alarmPermissionStatusProvider);
    }
  }

  void _startTest() {
    setState(() => _countdown = 10);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      final next = (_countdown ?? 1) - 1;
      if (next <= 0) {
        t.cancel();
        setState(() => _countdown = null);
        final alarms = ref.read(alarmRepositoryProvider).getAll();
        final alarm = alarms.isNotEmpty
            ? alarms.first
            : ref.read(appStateProvider).draftAlarm();
        context.push(AppRoutes.ringing, extra: alarm);
      } else {
        setState(() => _countdown = next);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final permissions = ref.watch(alarmPermissionStatusProvider);

    return Scaffold(
      backgroundColor: PwSurface.bg(context),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        title: Text(
          'Reliability',
          style: PwText.rowTitle(PwSurface.ink(context)),
        ),
      ),
      body: permissions.when(
        data: _permissionContent,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _permissionError(),
      ),
    );
  }

  Widget _permissionContent(AlarmPermissionStatus permissions) {
    final checks = _checksFor(permissions);
    final worst = checks.any((c) => c.status == ReliabilityStatus.fail)
        ? ReliabilityStatus.fail
        : checks.any((c) => c.status == ReliabilityStatus.warn)
        ? ReliabilityStatus.warn
        : ReliabilityStatus.pass;

    return ListView(
      padding: const EdgeInsets.fromLTRB(PwSpace.gutter, 8, PwSpace.gutter, 40),
      children: [
        _hero(context, worst, permissions),
        const SizedBox(height: 18),
        SettingsGroup(
          children: [
            for (final check in checks)
              SettingsRow(
                kind: SettingsRowKind.plain,
                title: check.title,
                subtitle: check.detail,
                trailing: _statusChip(context, check),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _testCard(context),
      ],
    );
  }

  Widget _permissionError() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(PwSpace.gutter, 8, PwSpace.gutter, 40),
      children: [
        SettingsGroup(
          children: [
            SettingsRow(
              title: 'Permission check unavailable',
              subtitle: 'Tap to try again.',
              onTap: () => ref.invalidate(alarmPermissionStatusProvider),
            ),
          ],
        ),
      ],
    );
  }

  List<_AlarmPermissionCheck> _checksFor(AlarmPermissionStatus permissions) {
    return [
      _AlarmPermissionCheck(
        title: 'Notifications & sound',
        detail: permissions.notificationsAllowed
            ? 'Allowed with alarm alerts and sound'
            : 'Required so scheduled alarms can alert you',
        status: permissions.notificationsAllowed
            ? ReliabilityStatus.pass
            : ReliabilityStatus.fail,
        permission: AlarmPermissionKind.notifications,
      ),
      if (permissions.exactAlarmsAllowed case final allowed?)
        _AlarmPermissionCheck(
          title: 'Exact alarms',
          detail: allowed
              ? 'Precise scheduling is available'
              : 'Required for alarms to ring at the selected minute',
          status: allowed ? ReliabilityStatus.pass : ReliabilityStatus.fail,
          permission: AlarmPermissionKind.exactAlarms,
        ),
      if (permissions.fullScreenIntentAllowed case final allowed?)
        _AlarmPermissionCheck(
          title: 'Full-screen alarms',
          detail: allowed
              ? 'Can appear over the Android lock screen'
              : 'Required for the ringing screen to take over',
          status: allowed ? ReliabilityStatus.pass : ReliabilityStatus.fail,
          permission: AlarmPermissionKind.fullScreenIntent,
        ),
      if (permissions.batteryOptimizationDisabled case final allowed?)
        _AlarmPermissionCheck(
          title: 'Battery optimization',
          detail: allowed
              ? 'Playwayk is not battery restricted'
              : 'Advised: battery restrictions may delay some devices',
          status: allowed ? ReliabilityStatus.pass : ReliabilityStatus.warn,
          permission: AlarmPermissionKind.batteryOptimization,
        ),
    ];
  }

  Color _colorFor(ReliabilityStatus s) => switch (s) {
    ReliabilityStatus.pass => PwColors.easy,
    ReliabilityStatus.warn => PwColors.medium,
    ReliabilityStatus.fail => PwColors.hard,
  };

  Widget _hero(
    BuildContext context,
    ReliabilityStatus worst,
    AlarmPermissionStatus permissions,
  ) {
    final accent = _colorFor(worst);
    final title = switch (worst) {
      ReliabilityStatus.pass => 'Bulletproof',
      ReliabilityStatus.warn => 'Almost bulletproof',
      ReliabilityStatus.fail => 'Your alarm may not fire',
    };

    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent.withValues(alpha: 0.16), PwSurface.card(context)],
        ),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
        borderRadius: PwRadii.all(30),
      ),
      child: Column(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.18),
              borderRadius: PwRadii.all(26),
            ),
            alignment: Alignment.center,
            child: Icon(
              worst == ReliabilityStatus.pass
                  ? Icons.check_rounded
                  : Icons.priority_high_rounded,
              size: 34,
              color: accent,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: PwText.titleXl(
              PwSurface.ink(context),
            ).copyWith(fontSize: 24),
          ),
          const SizedBox(height: 10),
          Text(
            permissions.requiredIssueCount > 0
                ? '${permissions.requiredIssueCount} required '
                      '${permissions.requiredIssueCount == 1 ? 'permission needs' : 'permissions need'} attention before alarms are reliable.'
                : permissions.batteryOptimizationDisabled == false
                ? 'All required permissions pass. Battery optimization is '
                      'still advisory for this device.'
                : 'All required alarm permissions are enabled on this device.',
            textAlign: TextAlign.center,
            style: PwText.body(PwSurface.inkMuted(context, 0.55)),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(BuildContext context, _AlarmPermissionCheck check) {
    final color = _colorFor(check.status);
    if (check.status == ReliabilityStatus.pass) {
      return Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.16),
          borderRadius: PwRadii.all(11),
        ),
        alignment: Alignment.center,
        child: Icon(Icons.check_rounded, size: 18, color: color),
      );
    }
    return GestureDetector(
      onTap: () => _fixPermission(check.permission),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.18),
          borderRadius: PwRadii.all(PwRadii.pill),
        ),
        child: Text(
          'Fix',
          style: PwText.small(color).copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Future<void> _fixPermission(AlarmPermissionKind permission) async {
    try {
      await ref.read(alarmServiceProvider).requestPermission(permission);
    } on PlatformException catch (error) {
      debugPrint('Could not open permission settings: $error');
      if (mounted) showPwToast(context, 'Could not open system settings.');
    } finally {
      ref.invalidate(alarmPermissionStatusProvider);
    }
  }

  Widget _testCard(BuildContext context) {
    final running = _countdown != null;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PwSurface.card(context),
        border: Border.all(color: PwSurface.border(context)),
        borderRadius: PwRadii.all(26),
        boxShadow: PwSurface.cardShadow(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Prove it works', style: PwText.label(PwSurface.ink(context))),
          const SizedBox(height: 7),
          Text(
            'Fires a real alarm in 10 seconds so you can watch it take over '
            'the screen. Lock your phone first.',
            style: PwText.small(PwSurface.inkMuted(context, 0.5)),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: running ? null : _startTest,
            child: Container(
              height: PwSizes.minTouch,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: PwColors.magenta.withValues(alpha: 0.1),
                border: Border.all(
                  color: PwColors.magenta.withValues(alpha: 0.5),
                  width: 1.5,
                ),
                borderRadius: PwRadii.all(PwRadii.pill),
              ),
              child: Text(
                running
                    ? 'Ringing in $_countdown…'
                    : 'Test alarm in 10 seconds',
                style: PwText.label(
                  PwSurface.isDark(context)
                      ? PwColors.accentTint
                      : PwColors.lightAccentInk,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlarmPermissionCheck {
  const _AlarmPermissionCheck({
    required this.title,
    required this.detail,
    required this.status,
    required this.permission,
  });

  final String title;
  final String detail;
  final ReliabilityStatus status;
  final AlarmPermissionKind permission;
}
