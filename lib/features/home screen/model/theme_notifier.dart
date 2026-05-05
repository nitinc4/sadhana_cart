import 'package:flutter/material.dart';

class ThemeNotifier extends ChangeNotifier {
  ThemeData _themeData;

  ThemeNotifier() : _themeData = ThemeData.light();

  ThemeData get themeData => _themeData;

  ThemeMode get themeMode =>
      _themeData.brightness == Brightness.dark ? ThemeMode.dark : ThemeMode.light;

  void setTheme(ThemeData theme) {
    _themeData = theme;
    notifyListeners();
  }

  void toggleTheme(bool isDarkMode) {
    _themeData = isDarkMode ? ThemeData.dark() : ThemeData.light();
    notifyListeners();
  }
}
