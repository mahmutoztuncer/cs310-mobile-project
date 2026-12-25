import 'package:shared_preferences/shared_preferences.dart';

/// Reads and writes small local settings with Shared Preferences.
///
/// Reads never throw: a missing, wrong-type or invalid value returns the
/// fallback, so a bad saved value cannot crash the app.
class PreferencesService {
  const PreferencesService();

  /// Returns the saved int for [key], or [fallback] if it is missing,
  /// not an int, or outside [min]..[max].
  Future<int> readInt(
      String key, {
        required int fallback,
        int? min,
        int? max,
      }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.get(key);
      if (value is! int) return fallback;
      if (min != null && value < min) return fallback;
      if (max != null && value > max) return fallback;
      return value;
    } catch (_) {
      return fallback;
    }
  }

  /// Returns the saved string for [key], or [fallback] if it is missing,
  /// not a string, or not one of [allowed] (when given).
  Future<String> readString(
      String key, {
        required String fallback,
        Set<String>? allowed,
      }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.get(key);
      if (value is! String) return fallback;
      if (allowed != null && !allowed.contains(value)) return fallback;
      return value;
    } catch (_) {
      return fallback;
    }
  }

  /// Saves [value] for [key]. Returns false if it could not be saved.
  Future<bool> writeInt(String key, int value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setInt(key, value);
    } catch (_) {
      return false;
    }
  }

  /// Saves [value] for [key]. Returns false if it could not be saved.
  Future<bool> writeString(String key, String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setString(key, value);
    } catch (_) {
      return false;
    }
  }

  /// Deletes the saved value for [key], for example a finished draft.
  Future<bool> remove(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.remove(key);
    } catch (_) {
      return false;
    }
  }
}