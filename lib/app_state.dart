import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/alarm.dart';
import 'models/difficulty.dart';

@immutable
class AppState {
  const AppState({
    this.themeMode = ThemeMode.dark,
    this.isPremium = false,
    this.use24HourTime = false,
    this.defaultGameId = 'fruit_slash',
    this.defaultDifficulty = Difficulty.medium,
  });

  factory AppState.initial() => AppState();

  final ThemeMode themeMode;
  final bool isPremium;
  final bool use24HourTime;
  final String defaultGameId;
  final Difficulty defaultDifficulty;

  Alarm draftAlarm() => Alarm(
    hour: 7,
    minute: 0,
    label: 'New alarm',
    repeatDays: const <int>[1, 2, 3, 4, 5],
    gameId: defaultGameId,
    difficulty: defaultDifficulty,
    targetScore: defaultDifficulty.targetScore,
  );

  bool isLocked({Difficulty? difficulty, MiniGame? game}) {
    return false;
  }

  AppState copyWith({
    ThemeMode? themeMode,
    bool? isPremium,
    bool? use24HourTime,
    String? defaultGameId,
    Difficulty? defaultDifficulty,
  }) {
    return AppState(
      themeMode: themeMode ?? this.themeMode,
      isPremium: isPremium ?? this.isPremium,
      use24HourTime: use24HourTime ?? this.use24HourTime,
      defaultGameId: defaultGameId ?? this.defaultGameId,
      defaultDifficulty: defaultDifficulty ?? this.defaultDifficulty,
    );
  }
}

final appStateProvider = NotifierProvider<AppStateController, AppState>(
  AppStateController.new,
);

class AppStateController extends Notifier<AppState> {
  @override
  AppState build() => AppState.initial();

  void setTheme(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }

  void set24Hour(bool value) {
    state = state.copyWith(use24HourTime: value);
  }

  void setDefaultGame(String gameId) {
    state = state.copyWith(defaultGameId: gameId);
  }

  void setDefaultDifficulty(Difficulty difficulty) {
    state = state.copyWith(defaultDifficulty: difficulty);
  }

  void unlockPremium() {
    if (state.isPremium) return;
    state = state.copyWith(isPremium: true);
  }
}
