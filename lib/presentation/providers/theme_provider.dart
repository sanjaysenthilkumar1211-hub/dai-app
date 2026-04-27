import 'package:flutter/material.dart';

import '../../data/local/hive_storage.dart';

/// Manages theme mode (dark / light) and persists the choice via Hive.
class ThemeProvider extends ChangeNotifier {
  static const String _key = 'is_dark_mode';

  final HiveStorage _storage;
  late bool _isDarkMode;

  ThemeProvider({required HiveStorage storage}) : _storage = storage {
    _isDarkMode = _storage.getSetting(_key, defaultValue: true) as bool;
  }

  bool get isDarkMode => _isDarkMode;
  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    await _storage.saveSetting(_key, _isDarkMode);
    notifyListeners();
  }
}
