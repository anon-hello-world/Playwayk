import 'package:flutter/foundation.dart';

enum AlarmPermissionKind {
  notifications,
  exactAlarms,
  fullScreenIntent,
  batteryOptimization,
}

@immutable
class AlarmPermissionStatus {
  const AlarmPermissionStatus({
    required this.notificationsAllowed,
    this.exactAlarmsAllowed,
    this.fullScreenIntentAllowed,
    this.batteryOptimizationDisabled,
  });

  final bool notificationsAllowed;

  /// Null means this Android-only capability does not apply on the platform.
  final bool? exactAlarmsAllowed;
  final bool? fullScreenIntentAllowed;
  final bool? batteryOptimizationDisabled;

  bool get requiredPermissionsAllowed =>
      notificationsAllowed &&
      exactAlarmsAllowed != false &&
      fullScreenIntentAllowed != false;

  int get requiredIssueCount => [
    notificationsAllowed,
    ?exactAlarmsAllowed,
    ?fullScreenIntentAllowed,
  ].where((allowed) => !allowed).length;
}
