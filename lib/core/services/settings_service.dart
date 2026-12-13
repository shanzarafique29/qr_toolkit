import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_toolkit/data/repositories/scan_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppThemeMode {
  light('Light'),
  dark('Dark'),
  amoled('AMOLED');

  const AppThemeMode(this.label);
  final String label;
}

/// All user settings. Every change is saved to disk automatically.
class SettingsService extends GetxService {
  late final SharedPreferences _p;

  final themeMode = AppThemeMode.dark.obs;
  final beep = true.obs;
  final vibrate = true.obs;
  final autoOpenLinks = false.obs;
  final continuousScan = false.obs;

  /// Wi-Fi, product and event scans go into their folder automatically.
  final autoOrganize = true.obs;
  final appLock = false.obs;

  /// 0 means never delete.
  final deleteAfterDays = 0.obs;

  /// AMOLED is a dark theme with a pure black background.
  ThemeMode get flutterThemeMode =>
      themeMode.value == AppThemeMode.light ? ThemeMode.light : ThemeMode.dark;

  Future<SettingsService> init() async {
    _p = await SharedPreferences.getInstance();

    final savedTheme = _p.getString('set_theme');
    themeMode.value = AppThemeMode.values.firstWhere(
      (e) => e.name == savedTheme,
      orElse: () => AppThemeMode.dark,
    );
    beep.value = _p.getBool('set_beep') ?? true;
    vibrate.value = _p.getBool('set_vibrate') ?? true;
    autoOpenLinks.value = _p.getBool('set_auto_open') ?? false;
    continuousScan.value = _p.getBool('set_continuous') ?? false;
    autoOrganize.value = _p.getBool('set_auto_org') ?? true;
    appLock.value = _p.getBool('set_app_lock') ?? false;
    deleteAfterDays.value = _p.getInt('set_delete_days') ?? 0;

    // Persist every change.
    ever<AppThemeMode>(themeMode, (v) => _p.setString('set_theme', v.name));
    ever<bool>(beep, (v) => _p.setBool('set_beep', v));
    ever<bool>(vibrate, (v) => _p.setBool('set_vibrate', v));
    ever<bool>(autoOpenLinks, (v) => _p.setBool('set_auto_open', v));
    ever<bool>(continuousScan, (v) => _p.setBool('set_continuous', v));
    ever<bool>(autoOrganize, (v) => _p.setBool('set_auto_org', v));
    ever<bool>(appLock, (v) => _p.setBool('set_app_lock', v));
    ever<int>(deleteAfterDays, (d) {
      _p.setInt('set_delete_days', d);
      Get.find<ScanRepository>().purgeOlderThan(d);
    });

    // Apply the retention rule at app start.
    await Get.find<ScanRepository>().purgeOlderThan(deleteAfterDays.value);
    return this;
  }

  /// Settings stored in a backup. App lock and history retention are left out
  /// on purpose: restoring a file must not switch the lock on or delete scans.
  Map<String, dynamic> toBackup() => {
    'theme': themeMode.value.name,
    'beep': beep.value,
    'vibrate': vibrate.value,
    'autoOpenLinks': autoOpenLinks.value,
    'continuousScan': continuousScan.value,
  };

  void applyBackup(Map<String, dynamic> m) {
    final theme = AppThemeMode.values.where((e) => e.name == m['theme']);
    if (theme.isNotEmpty) themeMode.value = theme.first;
    if (m['beep'] is bool) beep.value = m['beep'] as bool;
    if (m['vibrate'] is bool) vibrate.value = m['vibrate'] as bool;
    if (m['autoOpenLinks'] is bool) {
      autoOpenLinks.value = m['autoOpenLinks'] as bool;
    }
    if (m['continuousScan'] is bool) {
      continuousScan.value = m['continuousScan'] as bool;
    }
  }
}