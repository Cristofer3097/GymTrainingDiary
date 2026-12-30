import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistence contract for storing and restoring the user's selected theme mode.
abstract class ThemePreferencesService {
  Future<ThemeMode> getThemeMode();
  Future<void> setThemeMode(ThemeMode mode);
}

class SharedPrefsThemeService implements ThemePreferencesService {
  static const String themeModeKey = 'user_theme_mode';
  static const String _lightValue = 'light';
  static const String _darkValue = 'dark';

  @override
  Future<ThemeMode> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(themeModeKey);
    if (saved == _lightValue) {
      return ThemeMode.light;
    }
    return ThemeMode.dark;
  }

  @override
  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      themeModeKey,
      mode == ThemeMode.light ? _lightValue : _darkValue,
    );
  }
}
