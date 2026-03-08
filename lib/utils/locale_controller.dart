import 'package:flutter/material.dart';
import '../services/local_storage.dart';

class LocaleController {
  LocaleController._();
  static final ValueNotifier<Locale?> notifier = ValueNotifier<Locale?>(null);

  static Future<void> load() async {
    final code = await LocalStorage.getLocale();
    notifier.value = (code == null || code.isEmpty) ? null : Locale(code);
  }

  static Future<void> setLocale(String? code) async {
    notifier.value = (code == null || code.isEmpty) ? null : Locale(code);
    await LocalStorage.setLocale(code);
  }
}

