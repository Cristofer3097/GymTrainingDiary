import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../models/rest_timer_state.dart';
import '../services/notification_permission_service.dart';
import '../services/rest_timer_platform_service.dart';
import '../services/timer_preferences_service.dart';

enum NotificationToggleResult {
  enabled,
  disabled,
  denied,
  permanentlyDenied,
}

/// MVC Controller managing rest timer countdown, wall-clock background sync,
/// native alarms, notifications, and stoppable vibration.
class RestTimerController extends ChangeNotifier {
  static const Duration _uiTickInterval = Duration(milliseconds: 250);
  static const Duration _vibrationAutoStopDuration = Duration(seconds: 3);
  static const int _staleThresholdMs = 10 * 60 * 1000;

  static final RestTimerController instance = RestTimerController();

  final TimerPreferencesService _prefsService;
  final RestTimerPlatformService _platformService;
  final NotificationPermissionService _permissionService;
  final DateTime Function() _now;

  RestTimerState _state = const RestTimerState();
  TimerNotificationMessages _messages = TimerNotificationMessages.fallback;
  Timer? _ticker;
  Timer? _vibrationAutoStopTimer;
  StreamSubscription<RestTimerNativeSnapshot>? _nativeSubscription;
  int _operationToken = 0;
  bool _hasInitialized = false;
  bool _disposed = false;

  RestTimerController({
    TimerPreferencesService? prefsService,
    RestTimerPlatformService? platformService,
    NotificationPermissionService? permissionService,
    DateTime Function()? nowProvider,
  })  : _prefsService = prefsService ?? SharedPrefsTimerService(),
        _platformService =
            platformService ?? AndroidMethodChannelRestTimerService(),
        _permissionService =
            permissionService ?? const PermissionHandlerNotificationService(),
        _now = nowProvider ?? DateTime.now;

  RestTimerState get state => _state;

  /// Updates localized strings used when scheduling Android notifications.
  void updateNotificationMessages(TimerNotificationMessages messages) {
    _messages = messages;
  }

  /// Loads saved duration, reconciles any active or missed background timer,
  /// and synchronizes notification preference + vibration state with native Android.
  Future<void> initialize() async {
    _attachNativeListener();
    final int entryToken = _operationToken;

    final int defaultSeconds = await _prefsService.getDefaultSeconds();
    final int? savedEndMs = await _prefsService.getEndTimeEpochMs();
    final bool notificationsEnabled =
        await _resolveEffectiveNotificationsEnabled();
    final RestTimerNativeSnapshot nativeSnapshot =
        await _platformService.getNativeState();

    if (_disposed) return;

    // If a user action happened while awaiting storage/platform, avoid overwriting active state.
    if (entryToken != _operationToken) {
      _updateState(
        _state.copyWith(
          initialSeconds: defaultSeconds,
          notificationsEnabled: notificationsEnabled,
        ),
      );
      return;
    }

    final int? effectiveEndMs =
        nativeSnapshot.scheduledEndTimeMs ?? savedEndMs;

    await _platformService.syncDefaultDuration(defaultSeconds);
    if (_disposed) return;

    final bool wasInitialized = _hasInitialized;
    _hasInitialized = true;

    await _reconcileClockAndNative(
      defaultSeconds: defaultSeconds,
      notificationsEnabled: notificationsEnabled,
      effectiveEndMs: effectiveEndMs,
      nativeSnapshot: nativeSnapshot,
      keepExistingIdleRemaining: wasInitialized,
    );
  }

  /// Recomputes remaining time after the app returns from background or another app.
  Future<void> onAppResumed() async {
    if (_disposed) return;
    final int entryToken = _operationToken;

    final bool notificationsEnabled =
        await _resolveEffectiveNotificationsEnabled();
    final RestTimerNativeSnapshot nativeSnapshot =
        await _platformService.getNativeState();

    if (_disposed || entryToken != _operationToken) return;

    await _reconcileClockAndNative(
      defaultSeconds: _state.initialSeconds,
      notificationsEnabled: notificationsEnabled,
      effectiveEndMs:
          nativeSnapshot.scheduledEndTimeMs ?? _state.endTimeEpochMs,
      nativeSnapshot: nativeSnapshot,
      keepExistingIdleRemaining: true,
    );
  }

  /// Toggles between running and paused, or stops active vibration first.
  Future<void> startOrPause() async {
    if (_disposed) return;
    final int opToken = ++_operationToken;

    if (_state.isRunning && _state.endTimeEpochMs != null) {
      final int nowMs = _now().millisecondsSinceEpoch;
      final int remainingMs = _state.endTimeEpochMs! - nowMs;
      final int pausedRemaining =
          remainingMs <= 0 ? 0 : math.max(1, (remainingMs / 1000).ceil());

      _stopTicker();
      _updateState(
        _state.copyWith(
          isRunning: false,
          isVibrating: false,
          remainingSeconds: pausedRemaining,
          clearEndTime: true,
        ),
      );

      await _prefsService.setEndTimeEpochMs(null);
      await _platformService.cancelAlarm();
      await _platformService.stopVibration();
      return;
    }

    final int startingSeconds = _state.remainingSeconds <= 0
        ? _state.initialSeconds
        : _state.remainingSeconds;
    final int endMs = _now().millisecondsSinceEpoch + (startingSeconds * 1000);

    _updateState(
      _state.copyWith(
        isRunning: true,
        isVibrating: false,
        remainingSeconds: startingSeconds,
        endTimeEpochMs: endMs,
      ),
    );
    _startTicker();

    await _platformService.stopVibration();
    if (_disposed || opToken != _operationToken) return;

    await _prefsService.setEndTimeEpochMs(endMs);
    final bool showNotification = await _resolveEffectiveNotificationsEnabled();
    if (_disposed || opToken != _operationToken) {
      await _platformService.cancelAlarm();
      return;
    }

    _updateState(_state.copyWith(notificationsEnabled: showNotification));

    await _platformService.scheduleAlarm(
      endTimeEpochMs: endMs,
      durationSeconds: _state.initialSeconds,
      showNotification: showNotification,
      messages: _messages,
    );
  }

  /// Stops timer, cancels scheduled OS alarm, stops vibration, and resets duration.
  Future<void> reset() async {
    if (_disposed) return;
    ++_operationToken;
    _stopTicker();

    _updateState(
      _state.copyWith(
        isRunning: false,
        isVibrating: false,
        remainingSeconds: _state.initialSeconds,
        clearEndTime: true,
      ),
    );

    await _prefsService.setEndTimeEpochMs(null);
    await _platformService.cancelAlarm();
    await _platformService.stopVibration();
  }

  /// Stops ongoing alarm vibration and dismisses the timer notification.
  Future<void> stopVibration() async {
    if (_disposed) return;
    _updateState(_state.copyWith(isVibrating: false));
    await _platformService.stopVibration();
  }

  /// Saves a new default rest duration in seconds.
  Future<void> updateDefaultSeconds(int seconds) async {
    if (seconds <= 0 || _disposed) return;

    await _prefsService.setDefaultSeconds(seconds);
    await _platformService.syncDefaultDuration(seconds);
    if (_disposed) return;

    final int nextRemaining =
        (!_state.isRunning && !_state.isVibrating)
            ? seconds
            : _state.remainingSeconds;

    _updateState(
      _state.copyWith(
        initialSeconds: seconds,
        remainingSeconds: nextRemaining,
      ),
    );
  }

  /// Refreshes effective notification state against saved preference and OS permission.
  Future<bool> refreshNotificationsEnabled() async {
    final bool effective = await _resolveEffectiveNotificationsEnabled();
    if (!_disposed) {
      _updateState(_state.copyWith(notificationsEnabled: effective));
    }
    return effective;
  }

  /// Enables or disables timer notifications, requesting Android runtime permission if needed.
  Future<NotificationToggleResult> setNotificationsEnabled(bool enabled) async {
    if (!enabled) {
      await _prefsService.setNotificationsEnabled(false);
      await _rescheduleIfRunning(showNotification: false);
      if (!_disposed) {
        _updateState(_state.copyWith(notificationsEnabled: false));
      }
      return NotificationToggleResult.disabled;
    }

    NotificationPermissionStatus permission =
        await _permissionService.checkStatus();
    if (permission != NotificationPermissionStatus.granted) {
      permission = await _permissionService.requestPermission();
    }

    if (permission == NotificationPermissionStatus.granted) {
      await _prefsService.setNotificationsEnabled(true);
      await _rescheduleIfRunning(showNotification: true);
      if (!_disposed) {
        _updateState(_state.copyWith(notificationsEnabled: true));
      }
      return NotificationToggleResult.enabled;
    }

    await _prefsService.setNotificationsEnabled(false);
    await _rescheduleIfRunning(showNotification: false);
    if (!_disposed) {
      _updateState(_state.copyWith(notificationsEnabled: false));
    }

    return permission == NotificationPermissionStatus.permanentlyDenied
        ? NotificationToggleResult.permanentlyDenied
        : NotificationToggleResult.denied;
  }

  Future<bool> openNotificationSystemSettings() {
    return _permissionService.openSystemSettings();
  }

  Future<bool> isNotificationPermissionGranted() async {
    return (await _permissionService.checkStatus()) ==
        NotificationPermissionStatus.granted;
  }

  void _attachNativeListener() {
    _nativeSubscription ??=
        _platformService.onNativeStateChanged.listen(_handleNativeSnapshot);
  }

  void _handleNativeSnapshot(RestTimerNativeSnapshot snapshot) {
    if (_disposed) return;

    final int? scheduledEndMs = snapshot.scheduledEndTimeMs;
    if (scheduledEndMs != null && scheduledEndMs != _state.endTimeEpochMs) {
      final int remainingMs = scheduledEndMs - _now().millisecondsSinceEpoch;
      if (remainingMs > 0) {
        final int remainingSeconds = math.max(1, (remainingMs / 1000).ceil());
        unawaited(_prefsService.setEndTimeEpochMs(scheduledEndMs));
        _updateState(
          _state.copyWith(
            isRunning: true,
            isVibrating: false,
            remainingSeconds: remainingSeconds,
            endTimeEpochMs: scheduledEndMs,
          ),
        );
        _startTicker();
        return;
      }
    }

    final int? activeEndMs = _state.endTimeEpochMs;
    if (activeEndMs != null &&
        snapshot.lastHandledEndTimeMs == activeEndMs) {
      _stopTicker();
      _prefsService.setEndTimeEpochMs(null);
      _updateState(
        _state.copyWith(
          isRunning: false,
          remainingSeconds: 0,
          isVibrating: snapshot.isVibrating,
          clearEndTime: true,
        ),
      );
      return;
    }

    if (snapshot.isVibrating != _state.isVibrating) {
      _updateState(_state.copyWith(isVibrating: snapshot.isVibrating));
    }
  }

  Future<void> _reconcileClockAndNative({
    required int defaultSeconds,
    required bool notificationsEnabled,
    required int? effectiveEndMs,
    required RestTimerNativeSnapshot nativeSnapshot,
    required bool keepExistingIdleRemaining,
  }) async {
    final int nowMs = _now().millisecondsSinceEpoch;

    if (effectiveEndMs != null) {
      final int remainingMs = effectiveEndMs - nowMs;
      if (remainingMs > 0) {
        final int remainingSeconds = math.max(1, (remainingMs / 1000).ceil());
        if (nativeSnapshot.scheduledEndTimeMs == effectiveEndMs) {
          await _prefsService.setEndTimeEpochMs(effectiveEndMs);
          if (_disposed) return;
        }
        _updateState(
          _state.copyWith(
            initialSeconds: defaultSeconds,
            notificationsEnabled: notificationsEnabled,
            isRunning: true,
            isVibrating: false,
            remainingSeconds: remainingSeconds,
            endTimeEpochMs: effectiveEndMs,
          ),
        );
        _startTicker();
        return;
      }

      // Target end time already elapsed while backgrounded or closed.
      _stopTicker();
      await _prefsService.setEndTimeEpochMs(null);

      if (nativeSnapshot.lastHandledEndTimeMs == effectiveEndMs) {
        _updateState(
          _state.copyWith(
            initialSeconds: defaultSeconds,
            notificationsEnabled: notificationsEnabled,
            isRunning: false,
            remainingSeconds: 0,
            isVibrating: nativeSnapshot.isVibrating,
            clearEndTime: true,
          ),
        );
        return;
      }

      if ((nowMs - effectiveEndMs) <= _staleThresholdMs) {
        final completed = await _platformService.completeTimerNow(
          endTimeEpochMs: effectiveEndMs,
          durationSeconds: defaultSeconds,
          showNotification: notificationsEnabled,
          messages: _messages,
        );
        if (_disposed) return;
        _updateState(
          _state.copyWith(
            initialSeconds: defaultSeconds,
            notificationsEnabled: notificationsEnabled,
            isRunning: false,
            remainingSeconds: 0,
            isVibrating: completed.isVibrating,
            clearEndTime: true,
          ),
        );
        return;
      }

      // Very old abandoned timer -> reset cleanly.
      await _platformService.cancelAlarm();
      if (_disposed) return;
      _updateState(
        _state.copyWith(
          initialSeconds: defaultSeconds,
          notificationsEnabled: notificationsEnabled,
          isRunning: false,
          remainingSeconds: defaultSeconds,
          isVibrating: nativeSnapshot.isVibrating,
          clearEndTime: true,
        ),
      );
      return;
    }

    _stopTicker();
    final int resolvedIdleRemaining = nativeSnapshot.isVibrating
        ? 0
        : (keepExistingIdleRemaining ? _state.remainingSeconds : defaultSeconds);

    _updateState(
      _state.copyWith(
        initialSeconds: defaultSeconds,
        notificationsEnabled: notificationsEnabled,
        isRunning: false,
        remainingSeconds: resolvedIdleRemaining,
        isVibrating: nativeSnapshot.isVibrating,
        clearEndTime: true,
      ),
    );
  }

  Future<bool> _resolveEffectiveNotificationsEnabled() async {
    final bool saved = await _prefsService.getNotificationsEnabled();
    if (!saved) return false;
    final status = await _permissionService.checkStatus();
    return status == NotificationPermissionStatus.granted;
  }

  Future<void> _rescheduleIfRunning({required bool showNotification}) async {
    final int? endMs = _state.endTimeEpochMs;
    if (!_state.isRunning || endMs == null) return;
    if (endMs <= _now().millisecondsSinceEpoch) return;

    await _platformService.scheduleAlarm(
      endTimeEpochMs: endMs,
      durationSeconds: _state.initialSeconds,
      showNotification: showNotification,
      messages: _messages,
    );
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(_uiTickInterval, (_) => _onTick());
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _onTick() {
    if (_disposed || !_state.isRunning || _state.endTimeEpochMs == null) {
      _stopTicker();
      return;
    }

    final int targetEndMs = _state.endTimeEpochMs!;
    final int remainingMs = targetEndMs - _now().millisecondsSinceEpoch;

    if (remainingMs <= 0) {
      _completeFromClock(targetEndMs);
      return;
    }

    final int nextRemaining = math.max(1, (remainingMs / 1000).ceil());
    if (nextRemaining != _state.remainingSeconds) {
      _updateState(_state.copyWith(remainingSeconds: nextRemaining));
    }
  }

  Future<void> _completeFromClock(int targetEndMs) async {
    final int opToken = _operationToken;
    _stopTicker();

    _updateState(
      _state.copyWith(
        isRunning: false,
        remainingSeconds: 0,
        clearEndTime: true,
      ),
    );

    await _prefsService.setEndTimeEpochMs(null);
    final bool showNotification = await _resolveEffectiveNotificationsEnabled();
    final RestTimerNativeSnapshot completed =
        await _platformService.completeTimerNow(
      endTimeEpochMs: targetEndMs,
      durationSeconds: _state.initialSeconds,
      showNotification: showNotification,
      messages: _messages,
    );

    if (_disposed || opToken != _operationToken) return;
    _updateState(
      _state.copyWith(
        isRunning: false,
        remainingSeconds: 0,
        isVibrating: completed.isVibrating,
        notificationsEnabled: showNotification,
        clearEndTime: true,
      ),
    );
  }

  void _updateState(RestTimerState next) {
    if (_disposed || next == _state) return;
    final bool startedVibrating = !_state.isVibrating && next.isVibrating;
    _state = next;

    if (!next.isVibrating) {
      _vibrationAutoStopTimer?.cancel();
      _vibrationAutoStopTimer = null;
    } else if (startedVibrating) {
      _scheduleVibrationAutoStop();
    }

    notifyListeners();
  }

  void _scheduleVibrationAutoStop() {
    _vibrationAutoStopTimer?.cancel();
    _vibrationAutoStopTimer = Timer(_vibrationAutoStopDuration, () {
      if (_disposed || !_state.isVibrating) return;
      _updateState(_state.copyWith(isVibrating: false));
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTicker();
    _vibrationAutoStopTimer?.cancel();
    _vibrationAutoStopTimer = null;
    _nativeSubscription?.cancel();
    super.dispose();
  }
}
