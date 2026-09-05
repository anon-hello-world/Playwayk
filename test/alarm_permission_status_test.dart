import 'package:flutter_test/flutter_test.dart';
import 'package:playwayk/models/alarm_permission_status.dart';

void main() {
  test('Android required permissions exclude advisory battery status', () {
    const status = AlarmPermissionStatus(
      notificationsAllowed: true,
      exactAlarmsAllowed: true,
      fullScreenIntentAllowed: true,
      batteryOptimizationDisabled: false,
    );

    expect(status.requiredPermissionsAllowed, isTrue);
    expect(status.requiredIssueCount, 0);
  });

  test('Android status counts every missing required capability', () {
    const status = AlarmPermissionStatus(
      notificationsAllowed: false,
      exactAlarmsAllowed: true,
      fullScreenIntentAllowed: false,
      batteryOptimizationDisabled: true,
    );

    expect(status.requiredPermissionsAllowed, isFalse);
    expect(status.requiredIssueCount, 2);
  });

  test('iOS notification status does not imply Android-only capabilities', () {
    const status = AlarmPermissionStatus(notificationsAllowed: true);

    expect(status.requiredPermissionsAllowed, isTrue);
    expect(status.exactAlarmsAllowed, isNull);
    expect(status.fullScreenIntentAllowed, isNull);
  });
}
