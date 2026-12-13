import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:local_auth/local_auth.dart';
import 'settings_service.dart';

/// Locks the whole app behind the phone's fingerprint / PIN.
class AppLockService extends GetxService with WidgetsBindingObserver {
  final _settings = Get.find<SettingsService>();
  final _auth = LocalAuthentication();

  final locked = false.obs;
  final message = ''.obs;

  bool _authenticating = false;
  DateTime? _pausedAt;

  // Short trips to the system camera or gallery should not lock the app.
  static const _grace = Duration(seconds: 30);

  Future<AppLockService> init() async {
    WidgetsBinding.instance.addObserver(this);
    // Cold start: locked if the setting is on.
    locked.value = _settings.appLock.value;
    // Ask again every time the app becomes locked.
    ever<bool>(locked, (v) {
      if (v) unlock();
    });
    return this;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_settings.appLock.value || _authenticating) return;

    if (state == AppLifecycleState.paused) {
      _pausedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final at = _pausedAt;
      _pausedAt = null;
      if (at != null && DateTime.now().difference(at) >= _grace) {
        locked.value = true;
      }
    }
  }

  /// Shows the system fingerprint / PIN prompt and unlocks on success.
  Future<void> unlock() async {
    final ok = await _prompt('Unlock QR Toolkit');
    if (ok) locked.value = false;
  }

  /// Used by Settings before turning the lock on or off.
  Future<bool> confirmDeviceLock() async {
    try {
      if (!await _auth.isDeviceSupported()) {
        Get.snackbar('No screen lock',
            'Set a fingerprint, PIN or pattern in your phone settings first.');
        return false;
      }
    } catch (_) {
      return false;
    }
    return _prompt('Confirm it is you');
  }

  Future<bool> _prompt(String reason) async {
    if (_authenticating) return false;
    _authenticating = true;
    message.value = '';
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false, // allows PIN / pattern as a fallback
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      message.value = 'Could not authenticate. Please try again.';
      return false;
    } finally {
      _authenticating = false;
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}