import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  static const _keySyncEnabled = 'sync_enabled';
  bool _syncEnabled = true;

  bool get syncEnabled => _syncEnabled;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _syncEnabled = prefs.getBool(_keySyncEnabled) ?? true;
  }

  Future<void> setSyncEnabled(bool value) async {
    _syncEnabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keySyncEnabled, value);
  }
}
