import 'package:shared_preferences/shared_preferences.dart';

/// Persistence contract for rest timer configuration and active wall-clock end time.
abstract class TimerPreferencesService {
  Future<int> getDefaultSeconds();
  Future<void> setDefaultSeconds(int seconds);
  Future<int?> getEndTimeEpochMs();
  Future<void> setEndTimeEpochMs(int? epochMs);
  Future<bool> getNotificationsEnabled();
  Future<void> setNotificationsEnabled(bool enabled);
}

class SharedPrefsTimerService implements TimerPreferencesService {
  static const String defaultSecondsKey = 'timer_default_seconds';
  static const String endTimeEpochMsKey = 'timer_end_epoch_ms';
  static const String notificationsEnabledKey = 'notifications_enabled';
  static const int fallbackDefaultSeconds = 120;

  @override
  Future<int> getDefaultSeconds() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(defaultSecondsKey);
    if (saved == null || saved <= 0) return fallbackDefaultSeconds;
    return saved;
  }

  @override
  Future<void> setDefaultSeconds(int seconds) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(defaultSecondsKey, seconds);
  }

  @override
  Future<int?> getEndTimeEpochMs() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(endTimeEpochMsKey);
    if (value == null || value <= 0) return null;
    return value;
  }

  @override
  Future<void> setEndTimeEpochMs(int? epochMs) async {
    final prefs = await SharedPreferences.getInstance();
    if (epochMs == null || epochMs <= 0) {
      await prefs.remove(endTimeEpochMsKey);
    } else {
      await prefs.setInt(endTimeEpochMsKey, epochMs);
    }
  }

  @override
  Future<bool> getNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(notificationsEnabledKey) ?? false;
  }

  @override
  Future<void> setNotificationsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(notificationsEnabledKey, enabled);
  }
}
