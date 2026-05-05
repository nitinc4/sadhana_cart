import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

final themeNotifierProvider = StateNotifierProvider<ThemeNotifier, bool>((ref) {
  return ThemeNotifier();
});

class ThemeNotifier extends StateNotifier<bool> {
  static const String _box = 'app_settings';
  static const String _key = 'isDarkTheme';

  ThemeNotifier() : super(false) {
    _load();
  }

  Future<void> _load() async {
    try {
      await Hive.initFlutter();
      final box = await Hive.openBox(_box);
      final val = box.get(_key, defaultValue: false) as bool;
      state = val;
    } catch (_) {
      // ignore errors; default to light
      state = false;
    }
  }

  Future<void> toggle() async {
    state = !state;
    try {
      final box = await Hive.openBox(_box);
      await box.put(_key, state);
    } catch (_) {
      // ignore
    }
  }

  // Get current theme (read-only for compatibility)
  ThemeData get currentTheme {
    return state ? ThemeData.dark() : ThemeData.light();
  }

  // Alternative method for toggling theme
  Future<void> toggleTheme() async {
    await toggle();
  }
}

