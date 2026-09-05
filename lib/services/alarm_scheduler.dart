import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'alarm_service.dart';

export 'alarm_service.dart';

/// Compatibility surface for existing widgets and tests.
typedef AlarmScheduler = AlarmService;

final Provider<AlarmService> alarmSchedulerProvider = alarmServiceProvider;
