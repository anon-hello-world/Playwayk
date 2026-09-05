import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../models/alarm_permission_status.dart';
import '../models/auth_user.dart';
import '../models/difficulty.dart';
import '../routing/app_routes.dart';
import '../services/alarm_service.dart';
import '../services/auth_service.dart';
import '../services/local_data_repository.dart';
import '../theme/app_text.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/pw_toggle.dart';

typedef SettingsUriLauncher = Future<bool> Function(Uri uri);
typedef SettingsClipboardWriter = Future<void> Function(String text);

final settingsUriLauncherProvider = Provider<SettingsUriLauncher>((ref) {
  return (uri) => launchUrl(
    uri,
    mode: uri.scheme == 'https'
        ? LaunchMode.externalApplication
        : LaunchMode.platformDefault,
  );
});

final settingsClipboardWriterProvider = Provider<SettingsClipboardWriter>((
  ref,
) {
  return (text) => Clipboard.setData(ClipboardData(text: text));
});

/// Board 06 · Settings.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(alarmPermissionStatusProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appStateProvider);
    final controller = ref.read(appStateProvider.notifier);
    final permissions = ref.watch(alarmPermissionStatusProvider);
    final authUser =
        ref.watch(authStateProvider).whenOrNull(data: (user) => user) ??
        ref.read(authServiceProvider).currentUser;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          PwSpace.gutter,
          22,
          PwSpace.gutter,
          130,
        ),
        children: [
          Text('Settings', style: PwText.titleXl(PwSurface.ink(context))),
          const SizedBox(height: 20),
          _profileRow(context, ref, authUser),
          const SectionHeader('Permissions'),
          _permissionsGroup(context, permissions),
          const SectionHeader('Defaults'),
          SettingsGroup(
            children: [
              SettingsRow(
                title: 'Default game',
                value: ref
                    .watch(localDataRepositoryProvider)
                    .gameById(state.defaultGameId)
                    .name,
                kind: SettingsRowKind.value,
                onTap: () {},
              ),
              SettingsRow(
                title: 'Default difficulty',
                kind: SettingsRowKind.value,
                trailing: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      margin: const EdgeInsets.only(right: 7),
                      decoration: BoxDecoration(
                        color: state.defaultDifficulty.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Text(
                      state.defaultDifficulty.label,
                      style: PwText.small(
                        PwSurface.isDark(context)
                            ? state.defaultDifficulty.color
                            : state.defaultDifficulty.spec.lightInkColor,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                onTap: () => _pickDifficulty(context, ref),
              ),
              SettingsRow(
                title: '24-hour time',
                kind: SettingsRowKind.toggle,
                trailing: PwToggle(
                  value: state.use24HourTime,
                  onChanged: controller.set24Hour,
                ),
              ),
              SettingsRow(
                title: 'Light theme',
                kind: SettingsRowKind.toggle,
                trailing: PwToggle(
                  value: state.themeMode == ThemeMode.light,
                  onChanged: (v) =>
                      controller.setTheme(v ? ThemeMode.light : ThemeMode.dark),
                ),
              ),
            ],
          ),
          const SectionHeader('Support & legal'),
          SettingsGroup(
            children: [
              SettingsRow(
                title: 'Contact us',
                subtitle: 'contact@orbitlabbs.com',
                onTap: () => _openUri(
                  context,
                  ref,
                  Uri(scheme: 'mailto', path: 'contact@orbitlabbs.com'),
                ),
              ),
              SettingsRow(
                title: 'Help us improve',
                subtitle: 'Send feedback to the Playwayk team',
                onTap: () => _openUri(
                  context,
                  ref,
                  Uri(
                    scheme: 'mailto',
                    path: 'contact@orbitlabbs.com',
                    query: _encodeQuery(<String, String>{
                      'subject': 'Playwayk feedback',
                      'body': 'What could we improve?\n\n',
                    }),
                  ),
                ),
              ),
              SettingsRow(
                title: 'Privacy Policy',
                onTap: () => _openUri(
                  context,
                  ref,
                  Uri.parse('https://orbitlabbs.com/privacy/'),
                ),
              ),
              SettingsRow(
                title: 'Terms & Conditions',
                onTap: () => _openUri(
                  context,
                  ref,
                  Uri.parse('https://orbitlabbs.com/terms/'),
                ),
              ),
            ],
          ),
          const SectionHeader('Account'),
          SettingsGroup(
            children: [
              SettingsRow(
                title: 'Sign out',
                kind: SettingsRowKind.plain,
                onTap: () => _signOut(context, ref),
              ),
              SettingsRow(
                title: 'Delete account',
                kind: SettingsRowKind.plain,
                destructive: true,
                onTap: () => _confirmDeleteAccount(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openUri(BuildContext context, WidgetRef ref, Uri uri) async {
    var opened = false;
    try {
      opened = await ref.read(settingsUriLauncherProvider)(uri);
    } on Object {
      opened = false;
    }
    if (!context.mounted || opened) return;
    showPwToast(context, 'Could not open this link. Please try again.');
  }

  String _encodeQuery(Map<String, String> parameters) => parameters.entries
      .map(
        (entry) =>
            '${Uri.encodeComponent(entry.key)}=${Uri.encodeComponent(entry.value)}',
      )
      .join('&');

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(authServiceProvider).signOut();
      if (context.mounted) context.go(AppRoutes.authentication);
    } on AuthException catch (error) {
      if (context.mounted) showPwToast(context, error.message);
    } on Object {
      if (context.mounted) {
        showPwToast(context, 'Could not sign out. Please try again.');
      }
    }
  }

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This permanently deletes your Playwayk account. No alarms or local '
          'data stored on this device will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete account'),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) return;
    try {
      await ref.read(authServiceProvider).deleteAccount();
      if (context.mounted) context.go(AppRoutes.authentication);
    } on AuthCancelledException {
      // The reauthentication sheet was intentionally closed.
    } on AuthException catch (error) {
      if (context.mounted) showPwToast(context, error.message);
    } on Object {
      if (context.mounted) {
        showPwToast(context, 'Could not delete the account. Please try again.');
      }
    }
  }

  Widget _profileRow(BuildContext context, WidgetRef ref, AuthUser? user) {
    final name = user?.displayName?.trim();
    final email = user?.email?.trim();
    final uid = user?.id;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: PwSurface.card(context),
        border: Border.all(color: PwSurface.border(context)),
        borderRadius: PwRadii.all(26),
        boxShadow: PwSurface.cardShadow(context),
      ),
      child: Row(
        children: [
          _profileAvatar(user),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name?.isNotEmpty == true ? name! : 'Playwayk user',
                  style: PwText.label(PwSurface.ink(context)),
                ),
                const SizedBox(height: 4),
                Text(
                  email?.isNotEmpty == true ? '$email · synced' : 'Signed in',
                  style: PwText.small(PwSurface.inkMuted(context, 0.45)),
                ),
                if (uid != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'UID: $uid',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PwText.mono(
                            PwSurface.inkMuted(context, 0.42),
                            size: 10,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Semantics(
                        button: true,
                        label: 'Copy user ID',
                        child: InkWell(
                          onTap: () => _copyUserId(context, ref, uid),
                          borderRadius: PwRadii.all(10),
                          child: Padding(
                            padding: const EdgeInsets.all(5),
                            child: Icon(
                              Icons.copy_rounded,
                              size: 16,
                              color: PwSurface.inkMuted(context, 0.5),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileAvatar(AuthUser? user) {
    final photoUrl = user?.photoUrl?.trim();
    Widget fallback() => Container(
      decoration: const BoxDecoration(
        gradient: PwColors.primaryGradient,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(user?.initials ?? 'P', style: PwText.titleLg(Colors.white)),
    );

    return SizedBox(
      width: 60,
      height: 60,
      child: ClipOval(
        child: photoUrl?.isNotEmpty == true
            ? Image.network(
                photoUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback(),
              )
            : fallback(),
      ),
    );
  }

  Future<void> _copyUserId(
    BuildContext context,
    WidgetRef ref,
    String uid,
  ) async {
    await ref.read(settingsClipboardWriterProvider)(uid);
    if (context.mounted) showPwToast(context, 'User ID copied');
  }

  Widget _permissionsGroup(
    BuildContext context,
    AsyncValue<AlarmPermissionStatus> permissions,
  ) {
    return permissions.when(
      loading: () => const SettingsGroup(
        children: [
          SettingsRow(
            title: 'Checking permissions…',
            kind: SettingsRowKind.plain,
            trailing: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ],
      ),
      error: (_, _) => SettingsGroup(
        children: [
          SettingsRow(
            title: 'Permission status unavailable',
            subtitle: 'Tap to try again',
            onTap: () => ref.invalidate(alarmPermissionStatusProvider),
          ),
        ],
      ),
      data: (status) => SettingsGroup(
        children: [
          _permissionRow(
            context,
            title: 'Notifications',
            subtitle: status.notificationsAllowed
                ? 'Alarm notifications are allowed'
                : 'Required to show and sound alarms',
            allowed: status.notificationsAllowed,
            permission: AlarmPermissionKind.notifications,
          ),
          if (status.exactAlarmsAllowed case final allowed?)
            _permissionRow(
              context,
              title: 'Exact alarms',
              subtitle: allowed
                  ? 'Alarms can run at the selected time'
                  : 'Required for precise alarm timing',
              allowed: allowed,
              permission: AlarmPermissionKind.exactAlarms,
            ),
          if (status.fullScreenIntentAllowed case final allowed?)
            _permissionRow(
              context,
              title: 'Full-screen alarms',
              subtitle: allowed
                  ? 'Ringing screen can appear over the lock screen'
                  : 'Allow alarms to open the ringing screen',
              allowed: allowed,
              permission: AlarmPermissionKind.fullScreenIntent,
            ),
          if (status.batteryOptimizationDisabled case final allowed?)
            _permissionRow(
              context,
              title: 'Battery optimization',
              subtitle: allowed
                  ? 'Playwayk is not battery restricted'
                  : 'Recommended to prevent alarm delays',
              allowed: allowed,
              permission: AlarmPermissionKind.batteryOptimization,
            ),
        ],
      ),
    );
  }

  SettingsRow _permissionRow(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool allowed,
    required AlarmPermissionKind permission,
  }) {
    return SettingsRow(
      title: title,
      subtitle: subtitle,
      kind: SettingsRowKind.toggle,
      trailing: PwToggle(
        value: allowed,
        onChanged: (enable) =>
            _changePermission(context, permission, enable: enable),
      ),
    );
  }

  Future<void> _changePermission(
    BuildContext context,
    AlarmPermissionKind permission, {
    required bool enable,
  }) async {
    try {
      final service = ref.read(alarmServiceProvider);
      if (enable) {
        await service.requestPermission(permission);
      } else {
        await service.openPermissionSettings(permission);
      }
    } on PlatformException catch (error) {
      debugPrint('Could not request alarm permission: $error');
      if (context.mounted) {
        showPwToast(context, 'Could not open system settings.');
      }
    } on Object catch (error) {
      debugPrint('Could not request alarm permission: $error');
      if (context.mounted) showPwToast(context, 'Could not update permission.');
    } finally {
      ref.invalidate(alarmPermissionStatusProvider);
    }
  }

  void _pickDifficulty(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        padding: const EdgeInsets.fromLTRB(26, 12, 26, 34),
        decoration: BoxDecoration(
          color: PwSurface.card(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(38)),
          border: Border.all(color: PwSurface.border(context)),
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
            for (final spec in DifficultySpec.all)
              SettingsRow(
                title: '${spec.label} · ${spec.targetScore} pts',
                subtitle: 'Target score only · ${spec.estimate}',
                kind: SettingsRowKind.plain,
                trailing: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: spec.color,
                    shape: BoxShape.circle,
                  ),
                ),
                onTap: () {
                  ref
                      .read(appStateProvider.notifier)
                      .setDefaultDifficulty(spec.difficulty);
                  Navigator.of(sheetContext).pop();
                },
              ),
          ],
        ),
      ),
    );
  }
}
