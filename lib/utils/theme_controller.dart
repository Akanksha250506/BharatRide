import 'package:flutter/material.dart';
import '../services/local_storage.dart';

class ThemeController {
  ThemeController._();
  static final ValueNotifier<ThemeMode> notifier = ValueNotifier(ThemeMode.light);

  static Future<void> load() async {
    final isDark = await LocalStorage.getDarkMode();
    notifier.value = isDark ? ThemeMode.dark : ThemeMode.light;
  }

  static Future<void> setDark(bool isDark) async {
    notifier.value = isDark ? ThemeMode.dark : ThemeMode.light;
    await LocalStorage.setDarkMode(isDark);
  }
}

