import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'theme.dart';

class ThemeController extends ChangeNotifier {
  static const _modeKey    = 'theme_mode';
  static const _paletteKey = 'theme_palette';

  ThemeMode _themeMode = ThemeMode.light;
  String    _palette   = AppPalette.midnightNavy;

  ThemeMode get themeMode   => _themeMode;
  bool      get isDarkMode  => _themeMode == ThemeMode.dark;
  String    get palette     => _palette;

  // Live computed theme refs used by MaterialApp
  ThemeData get activeLight => AppTheme.getLightTheme(_palette);
  ThemeData get activeDark  => AppTheme.getDarkTheme(_palette);

  ThemeController() { _loadFromPrefs(); }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool(_modeKey) ?? false;
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    _palette   = prefs.getString(_paletteKey) ?? AppPalette.midnightNavy;
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _themeMode = isDarkMode ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_modeKey, isDarkMode);
  }

  Future<void> setPalette(String paletteName, {bool? dark}) async {
    _palette = paletteName;
    if (dark != null) {
      _themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_paletteKey, paletteName);
    if (dark != null) await prefs.setBool(_modeKey, isDarkMode);
  }

  Future<void> clearPalette() async {
    _palette = AppPalette.midnightNavy;
    _themeMode = ThemeMode.dark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_paletteKey);
    await prefs.remove(_modeKey);
  }
}

