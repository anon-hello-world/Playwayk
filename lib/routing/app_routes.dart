import '../models/alarm.dart';

abstract final class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const authentication = '/authentication';
  static const alarms = '/alarms';
  static const games = '/games';
  static const stats = '/stats';
  static const settings = '/settings';
  static const newAlarm = '/alarm/new';
  static const gamePicker = '/game-picker';
  static const reliability = '/reliability';
  static const ringing = '/ringing';
  static const gamePlay = '/game-play';
  static const success = '/success';

  static String editAlarm(String id) => '/alarm/$id';

  static String gameDetail(String id, {bool pickMode = false}) {
    return Uri(
      path: '/game/$id',
      queryParameters: pickMode ? const {'pick': 'true'} : null,
    ).toString();
  }
}

class AlarmEditorRouteData {
  const AlarmEditorRouteData({required this.alarm, required this.isNew});

  final Alarm alarm;
  final bool isNew;
}

class SuccessRouteData {
  const SuccessRouteData({required this.alarm, required this.finalScore});

  final Alarm alarm;
  final int finalScore;
}
