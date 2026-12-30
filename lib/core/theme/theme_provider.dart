import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the active [ThemeMode] and persists manual choices locally.
///
/// Defaults to [ThemeMode.system] until the user explicitly taps the toggle.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider({ThemeMode initialMode = ThemeMode.system})
    : _themeMode = initialMode;

  static const String _prefKey = 'theme_mode_v1';

  ThemeMode _themeMode;
  bool _disposed = false;

  ThemeMode get themeMode => _themeMode;

  /// Loads any previously saved theme preference without blocking startup.
  Future<void> loadSavedTheme() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved == null || _disposed) return;

      final parsed = switch (saved) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      if (parsed != _themeMode) {
        _themeMode = parsed;
        notifyListeners();
      }
    } catch (_) {
      // Ignore preference read errors and keep the default theme mode.
    }
  }

  /// Toggles between light and dark mode based on the currently rendered theme.
  Future<void> toggleTheme(Brightness currentBrightness) async {
    final nextMode = currentBrightness == Brightness.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    _themeMode = nextMode;
    if (!_disposed) {
      notifyListeners();
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefKey,
        nextMode == ThemeMode.dark ? 'dark' : 'light',
      );
    } catch (_) {
      // Ignore write errors; in-memory theme switch still works.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
