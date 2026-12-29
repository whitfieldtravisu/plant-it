import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeModeController extends ValueNotifier<ThemeMode> {
  static const String _prefKey = 'app_theme_mode';
  final SharedPreferences _pref;

  ThemeModeController(this._pref) : super(_loadInitial(_pref));

  static ThemeMode _loadInitial(SharedPreferences pref) {
    final String? saved = pref.getString(_prefKey);
    switch (saved) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    value = mode;
    final String raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _pref.setString(_prefKey, raw);
  }

  String get currentLabel => switch (value) {
        ThemeMode.light => '浅色模式',
        ThemeMode.dark => '深色模式',
        ThemeMode.system => '跟随系统',
      };
}
