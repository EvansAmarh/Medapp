import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'id_generator.dart';

/// User preferences, saved on the phone.
class SettingsController extends ChangeNotifier {
  SettingsController(this._prefs)
      : _themeMode = _readThemeMode(_prefs),
        _languageCode = _prefs.getString(_languageKey);

  static const String _themeKey = 'theme_mode';
  static const String _languageKey = 'language';
  static const String _deviceIdKey = 'device_id';

  final SharedPreferences _prefs;
  ThemeMode _themeMode;
  String? _languageCode;

  ThemeMode get themeMode => _themeMode;

  /// Null means "follow the phone's language".
  String? get languageCode => _languageCode;

  Locale? get locale => _languageCode == null ? null : Locale(_languageCode!);

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _prefs.setString(_themeKey, mode.name);
  }

  Future<void> setLanguage(String? code) async {
    _languageCode = code;
    notifyListeners();
    if (code == null) {
      await _prefs.remove(_languageKey);
    } else {
      await _prefs.setString(_languageKey, code);
    }
  }

  /// A random ID for this installation. It identifies no person; it lets the
  /// server count how many different phones scanned the same tag.
  String deviceId() {
    final existing = _prefs.getString(_deviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final id = IdGenerator().randomString(20);
    _prefs.setString(_deviceIdKey, id);
    return id;
  }

  static ThemeMode _readThemeMode(SharedPreferences prefs) {
    final name = prefs.getString(_themeKey);
    return ThemeMode.values.firstWhere(
      (m) => m.name == name,
      orElse: () => ThemeMode.system,
    );
  }
}
