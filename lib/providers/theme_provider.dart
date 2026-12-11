import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/colors.dart';

/// Holds the light/dark theme choice and saves it with Shared Preferences,
/// so the app opens with the same theme the user picked last time.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider(this._prefs)
      : _mode = (_prefs.getBool(_key) ?? false) ? ThemeMode.dark : ThemeMode.light;

  static const _key = 'isDarkMode';

  final SharedPreferences _prefs;
  ThemeMode _mode;

  ThemeMode get mode => _mode;
  bool get isDark => _mode == ThemeMode.dark;

  Future<void> toggle() async {
    _mode = isDark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    await _prefs.setBool(_key, isDark);
  }

  static ThemeData buildTheme(Brightness brightness) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: brightness,
      ),
      fontFamily: 'Poppins',
    );
  }
}
