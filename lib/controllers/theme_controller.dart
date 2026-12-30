import 'package:flutter/material.dart';

import '../services/theme_preferences_service.dart';

/// MVC Controller responsible for the active Light/Dark ThemeMode and its persistence.
class ThemeController extends ChangeNotifier {
  static final ThemeController instance = ThemeController();

  final ThemePreferencesService _prefsService;
  ThemeMode _themeMode = ThemeMode.dark;
  int _changeToken = 0;

  ThemeController({ThemePreferencesService? prefsService})
      : _prefsService = prefsService ?? SharedPrefsThemeService();

  ThemeMode get themeMode => _themeMode;
  bool get isLightMode => _themeMode == ThemeMode.light;

  /// Loads the persisted theme preference without overriding more recent user changes.
  Future<void> initialize() async {
    final int entryToken = _changeToken;
    final ThemeMode savedMode = await _prefsService.getThemeMode();
    if (entryToken != _changeToken) return;
    if (_themeMode != savedMode) {
      _themeMode = savedMode;
      notifyListeners();
    }
  }

  /// Updates the active theme mode and persists it to local preferences.
  Future<void> setThemeMode(ThemeMode mode) async {
    _changeToken++;
    if (_themeMode != mode) {
      _themeMode = mode;
      notifyListeners();
    }
    await _prefsService.setThemeMode(mode);
  }

  /// Convenience toggle used by settings switches (true -> Light, false -> Dark).
  Future<void> setLightMode(bool enabled) {
    return setThemeMode(enabled ? ThemeMode.light : ThemeMode.dark);
  }
}
