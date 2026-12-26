import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Phone-local app preferences: light/dark/system, and whether the intro
/// slides have been seen.
class AppSettings extends ChangeNotifier {
  AppSettings._(this._prefs);

  final SharedPreferences _prefs;

  static const _themeKey = 'theme_mode';
  static const _introKey = 'intro_seen';

  static Future<AppSettings> load() async =>
      AppSettings._(await SharedPreferences.getInstance());

  /// Follows the phone unless the user picked Light or Dark.
  ThemeMode get themeMode => ThemeMode.values.firstWhere(
        (m) => m.name == _prefs.getString(_themeKey),
        orElse: () => ThemeMode.system,
      );

  Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs.setString(_themeKey, mode.name);
    notifyListeners();
  }

  bool get introSeen => _prefs.getBool(_introKey) ?? false;

  Future<void> markIntroSeen() => _prefs.setBool(_introKey, true);
}
