import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettingsStore extends ChangeNotifier {
  static const _prefThemeMode = 'settings_theme_mode';
  static const _prefNotifications = 'settings_notifications_enabled'; // master
  static const _prefNotifCouche = 'settings_notif_couche';
  static const _prefNotifAlim = 'settings_notif_alimentation';
  static const _prefNotifSleep = 'settings_notif_sommeil';
  static const _prefAlertThreshold = 'settings_alert_threshold_percent';

  // Per-category reminder intervals (stored in minutes)
  static const _prefIntervalCoucheMin = 'settings_notif_interval_couche_min';
  static const _prefIntervalAlimMin = 'settings_notif_interval_alimentation_min';
  static const _prefIntervalSleepMin = 'settings_notif_interval_sommeil_min';

  ThemeMode _themeMode = ThemeMode.system;
  bool _notificationsEnabled = true; // master toggle
  bool _notifCouche = true;
  bool _notifAlimentation = true;
  bool _notifSommeil = true;
  bool _loaded = false;

  // Defaults: 2h for couche, 2h for alimentation, 4h for sommeil
  int _intervalCoucheMin = 120;
  int _intervalAlimMin = 120;
  int _intervalSleepMin = 240;

  // Global alert threshold for percentage drop considered significant (used in Stats warnings)
  double _alertDropThresholdPercent = 25; // default 25%

  ThemeMode get themeMode => _themeMode;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get notifCouche => _notifCouche;
  bool get notifAlimentation => _notifAlimentation;
  bool get notifSommeil => _notifSommeil;
  bool get isLoaded => _loaded;

  double get alertDropThresholdPercent => _alertDropThresholdPercent;

  bool get areAllCategoriesOn => _notifCouche && _notifAlimentation && _notifSommeil;

  // Expose intervals as Durations
  Duration get notifIntervalCouche => Duration(minutes: _intervalCoucheMin);
  Duration get notifIntervalAlimentation => Duration(minutes: _intervalAlimMin);
  Duration get notifIntervalSommeil => Duration(minutes: _intervalSleepMin);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeIndex = prefs.getInt(_prefThemeMode);
    if (themeIndex != null && themeIndex >= 0 && themeIndex < ThemeMode.values.length) {
      _themeMode = ThemeMode.values[themeIndex];
    }
    _notificationsEnabled = prefs.getBool(_prefNotifications) ?? true;
    _notifCouche = prefs.getBool(_prefNotifCouche) ?? true;
    _notifAlimentation = prefs.getBool(_prefNotifAlim) ?? true;
    _notifSommeil = prefs.getBool(_prefNotifSleep) ?? true;
    _alertDropThresholdPercent = prefs.getDouble(_prefAlertThreshold) ?? 25;

    _intervalCoucheMin = prefs.getInt(_prefIntervalCoucheMin) ?? _intervalCoucheMin;
    _intervalAlimMin = prefs.getInt(_prefIntervalAlimMin) ?? _intervalAlimMin;
    _intervalSleepMin = prefs.getInt(_prefIntervalSleepMin) ?? _intervalSleepMin;

    _loaded = true;
    notifyListeners();
  }

  Future<void> setDarkMode(bool dark) async {
    _themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefThemeMode, _themeMode.index);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefThemeMode, mode.index);
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _notificationsEnabled = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefNotifications, enabled);
  }

  Future<void> setNotifCouche(bool enabled) async {
    _notifCouche = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefNotifCouche, enabled);
  }

  Future<void> setNotifAlimentation(bool enabled) async {
    _notifAlimentation = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefNotifAlim, enabled);
  }

  Future<void> setNotifSommeil(bool enabled) async {
    _notifSommeil = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefNotifSleep, enabled);
  }

  Future<void> setAllCategories(bool enabled) async {
    _notifCouche = enabled;
    _notifAlimentation = enabled;
    _notifSommeil = enabled;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefNotifCouche, enabled);
    await prefs.setBool(_prefNotifAlim, enabled);
    await prefs.setBool(_prefNotifSleep, enabled);
  }

  Future<void> setAlertDropThresholdPercent(double percent) async {
    _alertDropThresholdPercent = percent.clamp(0, 100);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_prefAlertThreshold, _alertDropThresholdPercent);
  }

  // Interval setters
  Future<void> setNotifIntervalCouche(Duration interval) async {
    _intervalCoucheMin = interval.inMinutes.clamp(5, 24 * 60);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefIntervalCoucheMin, _intervalCoucheMin);
  }

  Future<void> setNotifIntervalAlimentation(Duration interval) async {
    _intervalAlimMin = interval.inMinutes.clamp(5, 24 * 60);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefIntervalAlimMin, _intervalAlimMin);
  }

  Future<void> setNotifIntervalSommeil(Duration interval) async {
    _intervalSleepMin = interval.inMinutes.clamp(5, 24 * 60);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefIntervalSleepMin, _intervalSleepMin);
  }

  Future<void> setAllNotifIntervals(Duration interval) async {
    final minutes = interval.inMinutes.clamp(5, 24 * 60);
    _intervalCoucheMin = minutes;
    _intervalAlimMin = minutes;
    _intervalSleepMin = minutes;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefIntervalCoucheMin, _intervalCoucheMin);
    await prefs.setInt(_prefIntervalAlimMin, _intervalAlimMin);
    await prefs.setInt(_prefIntervalSleepMin, _intervalSleepMin);
  }
}
