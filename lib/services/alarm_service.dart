import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:hive/hive.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/alarm_model.dart';
import '../models/alarm_permission_status.dart';

const String alarmBoxName = 'alarms';

/// Owns notification scheduling and the native ringing audio/vibration cycle.
class AlarmService {
  AlarmService({
    required Box<AlarmModel> alarmBox,
    FlutterLocalNotificationsPlugin? notifications,
    MethodChannel? platformChannel,
    TargetPlatform? targetPlatform,
  }) : _alarmBox = alarmBox,
       _notifications = notifications ?? FlutterLocalNotificationsPlugin(),
       _targetPlatform = targetPlatform ?? defaultTargetPlatform,
       _platformChannel =
           platformChannel ??
           const MethodChannel('com.orbitlabbs.playwayk/alarm_audio') {
    // Gives direct service callers a safe UTC baseline before async init()
    // replaces it with the device's IANA location.
    tz_data.initializeTimeZones();
  }

  static const String channelId = 'playwayk_ringing_v3';
  static const String channelName = 'Ringing alarms';
  static const String _legacyAndroidChannelId = 'playwayk_alarms_v2';

  final Box<AlarmModel> _alarmBox;
  final FlutterLocalNotificationsPlugin _notifications;
  final MethodChannel _platformChannel;
  final TargetPlatform _targetPlatform;
  final StreamController<String> _alarmTapController =
      StreamController<String>.broadcast();
  final StreamController<String> _alarmStopController =
      StreamController<String>.broadcast();

  String? _pendingLaunchAlarmId;
  String? _ringingAlarmId;
  bool _initialized = false;

  Stream<String> get alarmTaps => _alarmTapController.stream;
  Stream<String> get alarmStops => _alarmStopController.stream;
  String? get ringingAlarmId => _ringingAlarmId;

  Future<void> init() async {
    if (_initialized) return;

    _platformChannel.setMethodCallHandler(_handleNativeMethodCall);
    tz_data.initializeTimeZones();
    try {
      final deviceZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(deviceZone.identifier));
    } on Object catch (error) {
      // UTC is retained on unsupported desktop and widget-test platforms.
      debugPrint('Could not resolve the device timezone: $error');
    }

    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: darwinSettings,
      macOS: darwinSettings,
    );
    await _notifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: _handleNotificationResponse,
    );

    if (_targetPlatform == TargetPlatform.android) {
      await _loadNativeLaunchAndStopState();
    } else {
      final launchDetails = await _notifications
          .getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp ?? false) {
        _pendingLaunchAlarmId = alarmIdFromPayload(
          launchDetails?.notificationResponse?.payload,
        );
      }
    }

    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.deleteNotificationChannel(
      channelId: _legacyAndroidChannelId,
    );
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        channelId,
        channelName,
        description: 'Active Playwayk alarms',
        importance: Importance.max,
        playSound: false,
        enableVibration: false,
      ),
    );
    _initialized = true;
  }

  Future<AlarmPermissionStatus> checkAlarmPermissions() async {
    if (_targetPlatform == TargetPlatform.android) {
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      try {
        final notificationsAllowed = await _androidNotificationsReady(android);
        final exactAlarmsAllowed =
            await android?.canScheduleExactNotifications() ?? false;
        final native = await _nativePermissionStatus();
        return AlarmPermissionStatus(
          notificationsAllowed: notificationsAllowed,
          exactAlarmsAllowed: exactAlarmsAllowed,
          fullScreenIntentAllowed:
              native['fullScreenIntentAllowed'] as bool? ?? false,
          batteryOptimizationDisabled:
              native['batteryOptimizationDisabled'] as bool? ?? false,
        );
      } on MissingPluginException {
        return const AlarmPermissionStatus(
          notificationsAllowed: false,
          exactAlarmsAllowed: false,
          fullScreenIntentAllowed: false,
          batteryOptimizationDisabled: false,
        );
      } on PlatformException catch (error) {
        debugPrint('Could not check Android alarm permissions: $error');
        return const AlarmPermissionStatus(
          notificationsAllowed: false,
          exactAlarmsAllowed: false,
          fullScreenIntentAllowed: false,
          batteryOptimizationDisabled: false,
        );
      }
    }

    if (_targetPlatform == TargetPlatform.iOS) {
      final ios = _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      try {
        final permissions = await ios?.checkPermissions();
        return AlarmPermissionStatus(
          notificationsAllowed:
              permissions?.isEnabled == true &&
              permissions?.isAlertEnabled == true &&
              permissions?.isSoundEnabled == true,
        );
      } on MissingPluginException {
        return const AlarmPermissionStatus(notificationsAllowed: false);
      } on PlatformException catch (error) {
        debugPrint('Could not check iOS alarm permissions: $error');
        return const AlarmPermissionStatus(notificationsAllowed: false);
      }
    }

    return const AlarmPermissionStatus(notificationsAllowed: true);
  }

  Future<AlarmPermissionStatus> requestRequiredPermissions() async {
    if (_targetPlatform == TargetPlatform.android) {
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      try {
        await android?.requestNotificationsPermission();
        if (await android?.canScheduleExactNotifications() == false) {
          await android?.requestExactAlarmsPermission();
        }
        await android?.requestFullScreenIntentPermission();
      } on MissingPluginException {
        // Expected in widget tests and unsupported host environments.
      } on PlatformException catch (error) {
        debugPrint('Could not request Android alarm permissions: $error');
      }
    } else if (_targetPlatform == TargetPlatform.iOS) {
      final ios = _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      try {
        await ios?.requestPermissions(alert: true, sound: true);
      } on MissingPluginException {
        // Expected in widget tests and unsupported host environments.
      } on PlatformException catch (error) {
        debugPrint('Could not request iOS notification permissions: $error');
      }
    }
    return checkAlarmPermissions();
  }

  Future<void> requestPermission(AlarmPermissionKind permission) async {
    if (_targetPlatform == TargetPlatform.iOS) {
      if (permission != AlarmPermissionKind.notifications) return;
      final ios = _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      await ios?.requestPermissions(alert: true, sound: true);
      return;
    }
    if (_targetPlatform != TargetPlatform.android) return;

    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    switch (permission) {
      case AlarmPermissionKind.notifications:
        await android?.requestNotificationsPermission();
        if (!await _androidNotificationsReady(android)) {
          await _invokeNative('openAlarmNotificationSettings', <String, Object>{
            'channelId': channelId,
          });
        }
        return;
      case AlarmPermissionKind.exactAlarms:
        // USE_EXACT_ALARM is install-granted for qualifying alarm apps. This
        // fallback opens the system access page if an OEM reports it disabled.
        await android?.requestExactAlarmsPermission();
        return;
      case AlarmPermissionKind.fullScreenIntent:
        await android?.requestFullScreenIntentPermission();
        return;
      case AlarmPermissionKind.batteryOptimization:
        await _invokeNative('openBatteryOptimizationSettings');
        return;
    }
  }

  /// Opens the matching system page when an enabled permission switch is
  /// tapped. Android does not let apps revoke these permissions directly.
  Future<void> openPermissionSettings(AlarmPermissionKind permission) async {
    if (_targetPlatform == TargetPlatform.iOS) {
      await requestPermission(permission);
      return;
    }
    if (_targetPlatform != TargetPlatform.android) return;

    switch (permission) {
      case AlarmPermissionKind.notifications:
        await _invokeNative('openAlarmNotificationSettings', <String, Object>{
          'channelId': channelId,
        });
        return;
      case AlarmPermissionKind.exactAlarms:
        await _invokeNative('openExactAlarmSettings');
        return;
      case AlarmPermissionKind.fullScreenIntent:
        await _invokeNative('openFullScreenIntentSettings');
        return;
      case AlarmPermissionKind.batteryOptimization:
        await _invokeNative('openBatteryOptimizationSettings');
        return;
    }
  }

  Future<Map<String, Object?>> _nativePermissionStatus() async {
    try {
      final result = await _platformChannel.invokeMapMethod<String, Object?>(
        'getAlarmPermissionStatus',
      );
      return result ?? const <String, Object?>{};
    } on MissingPluginException {
      return const <String, Object?>{};
    } on PlatformException catch (error) {
      debugPrint('Native alarm permission check failed: $error');
      return const <String, Object?>{};
    }
  }

  Future<bool> _androidNotificationsReady(
    AndroidFlutterLocalNotificationsPlugin? android,
  ) async {
    if (await android?.areNotificationsEnabled() != true) return false;
    final channels = await android?.getNotificationChannels();
    AndroidNotificationChannel? alarmChannel;
    for (final channel in channels ?? const <AndroidNotificationChannel>[]) {
      if (channel.id == channelId) {
        alarmChannel = channel;
        break;
      }
    }
    return alarmChannel == null || alarmChannel.importance != Importance.none;
  }

  String? takePendingLaunchAlarmId() {
    final alarmId = _pendingLaunchAlarmId;
    _pendingLaunchAlarmId = null;
    return alarmId;
  }

  void _handleNotificationResponse(NotificationResponse response) {
    // Android alarm taps are validated by the native ringing service. Ignore
    // legacy plugin responses so a stale launch payload cannot restart audio.
    if (_targetPlatform == TargetPlatform.android) return;
    final alarmId = alarmIdFromPayload(response.payload);
    if (alarmId != null) _alarmTapController.add(alarmId);
  }

  Future<void> _handleNativeMethodCall(MethodCall call) async {
    final arguments = call.arguments;
    final alarmId = arguments is Map ? arguments['alarmId'] as String? : null;
    if (alarmId == null || alarmId.isEmpty) return;
    switch (call.method) {
      case 'alarmNotificationTapped':
        _alarmTapController.add(alarmId);
        return;
      case 'alarmStopped':
        await _markStoppedFromNotification(alarmId);
        _alarmStopController.add(alarmId);
        return;
    }
  }

  Future<void> _loadNativeLaunchAndStopState() async {
    try {
      final nativeAlarmId = await _platformChannel.invokeMethod<String>(
        'takePendingAlarmId',
      );
      if (nativeAlarmId != null && nativeAlarmId.isNotEmpty) {
        _pendingLaunchAlarmId = nativeAlarmId;
      }
      final stoppedAlarmIds =
          await _platformChannel.invokeListMethod<String>(
            'takeStoppedAlarmIds',
          ) ??
          const <String>[];
      for (final alarmId in stoppedAlarmIds) {
        await _markStoppedFromNotification(alarmId);
      }
    } on MissingPluginException {
      // Expected in tests and on non-Android hosts.
    } on PlatformException catch (error) {
      debugPrint('Could not restore native alarm state: $error');
    }
  }

  Future<void> _markStoppedFromNotification(String alarmId) async {
    final alarm = _alarmBox.get(alarmId);
    if (alarm == null) return;
    final reset = alarm.copyWith(currentSnoozeCount: 0);
    await _alarmBox.put(
      alarmId,
      reset.repeatDays.isEmpty ? reset.copyWith(isEnabled: false) : reset,
    );
    if (_ringingAlarmId == alarmId) _ringingAlarmId = null;
  }

  Future<void> scheduleAlarm(
    AlarmModel alarm, {
    bool resetSnoozeCount = true,
  }) async {
    if (!alarm.isEnabled) {
      await cancelAlarm(alarm.id);
      return;
    }

    var scheduledAlarm = alarm.copyWith(
      currentSnoozeCount: resetSnoozeCount ? 0 : alarm.currentSnoozeCount,
    );
    await _alarmBox.put(scheduledAlarm.id, scheduledAlarm);
    await _scheduleAt(scheduledAlarm, nextAlarmOccurrence(scheduledAlarm));
  }

  Future<void> _scheduleAt(
    AlarmModel alarm,
    tz.TZDateTime scheduledDate,
  ) async {
    final notificationId = notificationIdForAlarm(alarm.id);
    await _cancelNotification(alarm.id);

    if (_targetPlatform == TargetPlatform.android) {
      await _invokeNative(
        'scheduleAlarm',
        _nativeAlarmArguments(
          alarm,
          notificationId: notificationId,
          scheduledDate: scheduledDate,
        ),
      );
      return;
    }

    final details = _notificationDetails(alarm);

    try {
      await _notifications.zonedSchedule(
        id: notificationId,
        title: alarm.label.trim().isEmpty ? 'Playwayk alarm' : alarm.label,
        body:
            '${alarm.gameType} • ${alarm.difficulty} — score ${alarm.targetScore} to stop',
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: alarmPayload(alarm.id),
      );
    } on MissingPluginException {
      // Enables deterministic model/service tests on non-mobile platforms.
      return;
    } on PlatformException catch (error) {
      // Exact access may be revoked after scheduling permission was granted.
      // An inexact alarm is safer than silently dropping the alarm entirely.
      debugPrint('Exact alarm scheduling unavailable: $error');
      await _notifications.zonedSchedule(
        id: notificationId,
        title: alarm.label.trim().isEmpty ? 'Playwayk alarm' : alarm.label,
        body:
            '${alarm.gameType} • ${alarm.difficulty} — score ${alarm.targetScore} to stop',
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: alarmPayload(alarm.id),
      );
    }
  }

  NotificationDetails _notificationDetails(AlarmModel alarm) {
    final customSound =
        alarm.sound.trim().isNotEmpty && alarm.sound.toLowerCase() != 'default';
    final rawSound = _androidResourceName(alarm.sound);
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: 'Full-screen alarms that require a game to dismiss',
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.alarm,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        fullScreenIntent: true,
        visibility: NotificationVisibility.public,
        sound: customSound
            ? RawResourceAndroidNotificationSound(rawSound)
            : null,
        enableVibration: alarm.vibrate,
        autoCancel: false,
        ongoing: true,
      ),
      iOS: DarwinNotificationDetails(
        sound: customSound ? alarm.sound : null,
        interruptionLevel: InterruptionLevel.timeSensitive,
      ),
      macOS: DarwinNotificationDetails(sound: customSound ? alarm.sound : null),
    );
  }

  /// Ensures the one native ringing service owns audio, vibration and the
  /// ongoing notification. Reopening Flutter never creates a second player.
  Future<void> startAudioPlayback(AlarmModel alarm) async {
    _ringingAlarmId = alarm.id;
    await _invokeNative(
      'startAlarm',
      _nativeAlarmArguments(
        alarm,
        notificationId: notificationIdForAlarm(alarm.id),
        scheduledDate: tz.TZDateTime.now(tz.local),
      ),
    );
  }

  Future<void> stopAudioPlayback() async {
    final alarmId = _ringingAlarmId;
    _ringingAlarmId = null;
    await _invokeNative(
      'stopAlarm',
      alarmId == null ? null : <String, Object>{'alarmId': alarmId},
    );
  }

  Map<String, Object> _nativeAlarmArguments(
    AlarmModel alarm, {
    required int notificationId,
    required tz.TZDateTime scheduledDate,
  }) {
    final label = alarm.label.trim().isEmpty ? 'Playwayk alarm' : alarm.label;
    return <String, Object>{
      'alarmId': alarm.id,
      'notificationId': notificationId,
      'triggerAtMillis': scheduledDate.millisecondsSinceEpoch,
      'label': label,
      'timeLabel': _timeLabel(scheduledDate),
      'sound': alarm.sound,
      'volumeRamp': alarm.volumeRamp,
      'vibrate': alarm.vibrate,
      'repeatDays': List<int>.of(alarm.repeatDays),
      'hour': alarm.hour,
      'minute': alarm.minute,
    };
  }

  String _timeLabel(tz.TZDateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    return '$hour:${value.minute.toString().padLeft(2, '0')} '
        '${value.hour < 12 ? 'AM' : 'PM'}';
  }

  Future<void> _invokeNative(
    String method, [
    Map<String, Object>? arguments,
  ]) async {
    try {
      await _platformChannel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // Expected on non-Android platforms and in widget tests.
    } on PlatformException catch (error) {
      debugPrint('Native alarm audio "$method" failed: $error');
    }
  }

  Future<void> _cancelNotification(String alarmId) async {
    final notificationId = notificationIdForAlarm(alarmId);
    try {
      await _notifications.cancel(id: notificationId);
    } on MissingPluginException {
      // Expected in pure Dart and widget-test environments.
    } on Object catch (error) {
      // Cancellation must not prevent the native alarm from being updated.
      debugPrint(
        'Could not cancel plugin notification $notificationId: $error',
      );
    }
    if (_targetPlatform == TargetPlatform.android) {
      await _invokeNative('cancelAlarm', <String, Object>{
        'alarmId': alarmId,
        'notificationId': notificationId,
      });
    }
  }

  Future<void> _cancelAllNotifications({String? exceptAlarmId}) async {
    try {
      await _notifications.cancelAll();
    } on MissingPluginException {
      // Expected in pure Dart and widget-test environments.
    } on Object catch (error) {
      debugPrint('Could not cancel plugin notifications: $error');
    }
    if (_targetPlatform == TargetPlatform.android) {
      await _invokeNative(
        'cancelAllAlarms',
        exceptAlarmId == null
            ? null
            : <String, Object>{'exceptAlarmId': exceptAlarmId},
      );
    }
  }

  Future<void> cancelAlarm(String alarmId) async {
    await _cancelNotification(alarmId);
    if (_ringingAlarmId == alarmId) _ringingAlarmId = null;
  }

  Future<void> cancelAll() async {
    await _cancelAllNotifications();
    await stopAudioPlayback();
  }

  /// Stops ringing, persists the new snooze count, and schedules one occurrence.
  Future<bool> snoozeAlarm(AlarmModel alarm) async {
    final stored = _alarmBox.get(alarm.id) ?? alarm;
    if (!stored.canSnooze) return false;

    final snoozed = stored.copyWith(
      currentSnoozeCount: stored.currentSnoozeCount + 1,
    );
    await _alarmBox.put(snoozed.id, snoozed);
    await stopAudioPlayback();
    await _cancelNotification(snoozed.id);
    final scheduledDate = tz.TZDateTime.now(
      tz.local,
    ).add(Duration(minutes: snoozed.snoozeDurationMinutes));
    await _scheduleAt(snoozed, scheduledDate);
    return true;
  }

  /// Compatibility with the original UI service name.
  Future<bool> snooze(AlarmModel alarm) => snoozeAlarm(alarm);

  int remainingSnoozes(AlarmModel alarm) =>
      (_alarmBox.get(alarm.id) ?? alarm).remainingSnoozes;

  Future<void> rescheduleAll() async {
    final ringingAlarmId = _pendingLaunchAlarmId;

    if (_targetPlatform == TargetPlatform.android) {
      // Native schedules survive process death and contain the real snooze
      // trigger time. Preserve them instead of replacing a pending snooze
      // with the alarm's normal hour when Flutter starts again.
      final nativeIds = await _nativeScheduledAlarmIds();
      final enabledAlarms = _alarmBox.values
          .where((alarm) => alarm.isEnabled)
          .toList(growable: false);
      final enabledIds = enabledAlarms.map((alarm) => alarm.id).toSet();

      for (final staleId in nativeIds.difference(enabledIds)) {
        await _cancelNotification(staleId);
      }
      for (final alarm in enabledAlarms) {
        if (alarm.id == ringingAlarmId || nativeIds.contains(alarm.id)) {
          continue;
        }
        await scheduleAlarm(alarm, resetSnoozeCount: false);
      }
      return;
    }

    await _cancelAllNotifications(exceptAlarmId: ringingAlarmId);
    for (final alarm in _alarmBox.values.toList(growable: false)) {
      if (alarm.isEnabled && alarm.id != ringingAlarmId) {
        await scheduleAlarm(alarm, resetSnoozeCount: false);
      }
    }
  }

  Future<Set<String>> _nativeScheduledAlarmIds() async {
    try {
      final ids = await _platformChannel.invokeListMethod<String>(
        'getScheduledAlarmIds',
      );
      return (ids ?? const <String>[]).toSet();
    } on MissingPluginException {
      return const <String>{};
    } on PlatformException catch (error) {
      debugPrint('Could not read native alarm schedules: $error');
      return const <String>{};
    }
  }

  /// Called only after the game reports score >= the alarm's target.
  Future<AlarmModel> handleAlarmDismissed(AlarmModel alarm) async {
    await stopAudioPlayback();
    await _cancelNotification(alarm.id);
    final reset = alarm.copyWith(currentSnoozeCount: 0);

    if (reset.repeatDays.isNotEmpty) {
      await _alarmBox.put(reset.id, reset);
      await scheduleAlarm(reset, resetSnoozeCount: false);
      return reset;
    }

    final disabled = reset.copyWith(isEnabled: false);
    await _alarmBox.put(disabled.id, disabled);
    return disabled;
  }

  void dispose() {
    _alarmTapController.close();
    _alarmStopController.close();
    _platformChannel.setMethodCallHandler(null);
  }

  static String _androidResourceName(String sound) => sound
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9_]'), '_')
      .replaceAll(RegExp('_+'), '_');
}

final alarmServiceProvider = Provider<AlarmService>((ref) {
  final service = AlarmService(alarmBox: Hive.box<AlarmModel>(alarmBoxName));
  ref.onDispose(service.dispose);
  return service;
});

final alarmPermissionStatusProvider =
    FutureProvider.autoDispose<AlarmPermissionStatus>((ref) {
      return ref.watch(alarmServiceProvider).checkAlarmPermissions();
    });

String alarmPayload(String alarmId) =>
    jsonEncode(<String, String>{'alarmId': alarmId});

String? alarmIdFromPayload(String? payload) {
  if (payload == null || payload.trim().isEmpty) return null;
  try {
    final decoded = jsonDecode(payload);
    if (decoded is Map<String, dynamic>) {
      final alarmId = decoded['alarmId'];
      if (alarmId is String && alarmId.isNotEmpty) return alarmId;
    }
  } on FormatException {
    // Pre-migration notifications used a raw ID as their payload.
  }
  return payload;
}

/// Finds the next selected wall-clock occurrence in the device timezone.
@visibleForTesting
tz.TZDateTime nextAlarmOccurrence(AlarmModel alarm, {tz.TZDateTime? from}) {
  final now = from ?? tz.TZDateTime.now(tz.local);
  for (var offset = 0; offset <= 7; offset++) {
    final day = now.add(Duration(days: offset));
    final candidate = tz.TZDateTime(
      tz.local,
      day.year,
      day.month,
      day.day,
      alarm.hour,
      alarm.minute,
    );
    if (!candidate.isAfter(now)) continue;
    if (alarm.repeatDays.isEmpty ||
        alarm.repeatDays.contains(candidate.weekday)) {
      return candidate;
    }
  }
  return tz.TZDateTime(
    tz.local,
    now.year,
    now.month,
    now.day + 1,
    alarm.hour,
    alarm.minute,
  );
}

/// flutter_local_notifications requires a stable signed 32-bit integer ID.
@visibleForTesting
int notificationIdForAlarm(String alarmId) {
  var hash = 0x811c9dc5;
  for (final byte in alarmId.codeUnits) {
    hash ^= byte;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash;
}
