import 'package:flutter/foundation.dart';

/// Immutable snapshot of the countdown timer domain state (MVC Model).
@immutable
class RestTimerState {
  static const int defaultDurationSeconds = 120;

  final int initialSeconds;
  final int remainingSeconds;
  final bool isRunning;
  final bool isVibrating;
  final int? endTimeEpochMs;
  final bool notificationsEnabled;

  const RestTimerState({
    this.initialSeconds = defaultDurationSeconds,
    this.remainingSeconds = defaultDurationSeconds,
    this.isRunning = false,
    this.isVibrating = false,
    this.endTimeEpochMs,
    this.notificationsEnabled = false,
  });

  double get progressRatio =>
      initialSeconds > 0 ? remainingSeconds / initialSeconds : 0.0;

  RestTimerState copyWith({
    int? initialSeconds,
    int? remainingSeconds,
    bool? isRunning,
    bool? isVibrating,
    int? endTimeEpochMs,
    bool clearEndTime = false,
    bool? notificationsEnabled,
  }) {
    return RestTimerState(
      initialSeconds: initialSeconds ?? this.initialSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isRunning: isRunning ?? this.isRunning,
      isVibrating: isVibrating ?? this.isVibrating,
      endTimeEpochMs: clearEndTime
          ? null
          : (endTimeEpochMs ?? this.endTimeEpochMs),
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RestTimerState &&
        other.initialSeconds == initialSeconds &&
        other.remainingSeconds == remainingSeconds &&
        other.isRunning == isRunning &&
        other.isVibrating == isVibrating &&
        other.endTimeEpochMs == endTimeEpochMs &&
        other.notificationsEnabled == notificationsEnabled;
  }

  @override
  int get hashCode => Object.hash(
        initialSeconds,
        remainingSeconds,
        isRunning,
        isVibrating,
        endTimeEpochMs,
        notificationsEnabled,
      );
}

/// Snapshot reported by the native Android timer/alarm layer.
@immutable
class RestTimerNativeSnapshot {
  final bool isVibrating;
  final int? scheduledEndTimeMs;
  final int? lastHandledEndTimeMs;

  const RestTimerNativeSnapshot({
    this.isVibrating = false,
    this.scheduledEndTimeMs,
    this.lastHandledEndTimeMs,
  });

  factory RestTimerNativeSnapshot.fromMap(Map<Object?, Object?> map) {
    int? asNullableEpochMs(Object? value) {
      if (value is int && value > 0) return value;
      return null;
    }

    return RestTimerNativeSnapshot(
      isVibrating: map['isVibrating'] == true,
      scheduledEndTimeMs: asNullableEpochMs(map['scheduledEndTimeMs']),
      lastHandledEndTimeMs: asNullableEpochMs(map['lastHandledEndTimeMs']),
    );
  }
}

/// Localized strings passed to Android so background notifications match the active locale.
@immutable
class TimerNotificationMessages {
  final String title;
  final String body;
  final String stopActionLabel;
  final String restartActionLabel;

  const TimerNotificationMessages({
    required this.title,
    required this.body,
    required this.stopActionLabel,
    this.restartActionLabel = 'Restart',
  });

  static const TimerNotificationMessages fallback = TimerNotificationMessages(
    title: 'Timer finished',
    body: 'The timer has finished.',
    stopActionLabel: 'Stop vibration',
    restartActionLabel: 'Restart',
  );
}
