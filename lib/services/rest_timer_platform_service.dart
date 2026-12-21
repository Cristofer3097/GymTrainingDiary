import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/rest_timer_state.dart';

/// Platform abstraction for background rest-timer alarms, notifications, and stoppable vibration.
abstract class RestTimerPlatformService {
  Future<void> scheduleAlarm({
    required int endTimeEpochMs,
    required int durationSeconds,
    required bool showNotification,
    required TimerNotificationMessages messages,
  });

  Future<void> cancelAlarm();

  Future<RestTimerNativeSnapshot> completeTimerNow({
    required int endTimeEpochMs,
    required int durationSeconds,
    required bool showNotification,
    required TimerNotificationMessages messages,
  });

  Future<void> syncDefaultDuration(int durationSeconds);

  Future<void> stopVibration();

  Future<RestTimerNativeSnapshot> getNativeState();

  Stream<RestTimerNativeSnapshot> get onNativeStateChanged;
}

class AndroidMethodChannelRestTimerService implements RestTimerPlatformService {
  static const String channelName = 'com.example.gym/rest_timer';

  final MethodChannel _channel = const MethodChannel(channelName);
  final StreamController<RestTimerNativeSnapshot> _stateController =
      StreamController<RestTimerNativeSnapshot>.broadcast();

  AndroidMethodChannelRestTimerService() {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  bool get _isAndroid => !kIsWeb && Platform.isAndroid;

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (call.method == 'onStateChanged' && call.arguments is Map) {
      _stateController.add(
        RestTimerNativeSnapshot.fromMap(call.arguments as Map<Object?, Object?>),
      );
    }
  }

  @override
  Stream<RestTimerNativeSnapshot> get onNativeStateChanged =>
      _stateController.stream;

  @override
  Future<void> scheduleAlarm({
    required int endTimeEpochMs,
    required int durationSeconds,
    required bool showNotification,
    required TimerNotificationMessages messages,
  }) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('scheduleAlarm', {
        'endTimeEpochMs': endTimeEpochMs,
        'durationSeconds': durationSeconds,
        'showNotification': showNotification,
        'title': messages.title,
        'body': messages.body,
        'stopActionLabel': messages.stopActionLabel,
        'restartActionLabel': messages.restartActionLabel,
      });
    } on MissingPluginException {
      // Ignored in test / non-host environments.
    }
  }

  @override
  Future<void> cancelAlarm() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('cancelAlarm');
    } on MissingPluginException {
      // Ignored in test / non-host environments.
    }
  }

  @override
  Future<RestTimerNativeSnapshot> completeTimerNow({
    required int endTimeEpochMs,
    required int durationSeconds,
    required bool showNotification,
    required TimerNotificationMessages messages,
  }) async {
    if (!_isAndroid) {
      return const RestTimerNativeSnapshot();
    }
    try {
      final result = await _channel.invokeMapMethod<Object?, Object?>(
        'completeTimerNow',
        {
          'endTimeEpochMs': endTimeEpochMs,
          'durationSeconds': durationSeconds,
          'showNotification': showNotification,
          'title': messages.title,
          'body': messages.body,
          'stopActionLabel': messages.stopActionLabel,
          'restartActionLabel': messages.restartActionLabel,
        },
      );
      if (result == null) return const RestTimerNativeSnapshot();
      return RestTimerNativeSnapshot.fromMap(result);
    } on MissingPluginException {
      return const RestTimerNativeSnapshot();
    }
  }

  @override
  Future<void> syncDefaultDuration(int durationSeconds) async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('syncDefaultDuration', {
        'durationSeconds': durationSeconds,
      });
    } on MissingPluginException {
      // Ignored in test / non-host environments.
    }
  }

  @override
  Future<void> stopVibration() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('stopVibration');
    } on MissingPluginException {
      // Ignored in test / non-host environments.
    }
  }

  @override
  Future<RestTimerNativeSnapshot> getNativeState() async {
    if (!_isAndroid) {
      return const RestTimerNativeSnapshot();
    }
    try {
      final result =
          await _channel.invokeMapMethod<Object?, Object?>('getNativeState');
      if (result == null) return const RestTimerNativeSnapshot();
      return RestTimerNativeSnapshot.fromMap(result);
    } on MissingPluginException {
      return const RestTimerNativeSnapshot();
    }
  }
}
