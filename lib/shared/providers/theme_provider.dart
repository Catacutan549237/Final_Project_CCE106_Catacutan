import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppThemeStyle { light, dark, green, yellow }

class ThemeProvider extends ChangeNotifier {
  static const _themeKey = 'selected_theme';
  AppThemeStyle _currentTheme = AppThemeStyle.light;

  ThemeProvider() {
    _loadTheme();
  }

  AppThemeStyle get currentTheme => _currentTheme;

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final themeStr = prefs.getString(_themeKey);
    if (themeStr != null) {
      _currentTheme = AppThemeStyle.values.firstWhere(
        (e) => e.name == themeStr,
        orElse: () => AppThemeStyle.light,
      );
      notifyListeners();
    }
  }

  Future<void> setTheme(AppThemeStyle theme) async {
    _currentTheme = theme;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, theme.name);
  }
}
