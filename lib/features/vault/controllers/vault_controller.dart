import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:local_auth/local_auth.dart';
import '../../../data/models/scan_item.dart';
import '../../../data/repositories/scan_repository.dart';

class VaultController extends GetxController with WidgetsBindingObserver {
  final _repo = Get.find<ScanRepository>();
  final _auth = LocalAuthentication();

  final unlocked = false.obs;
  final checking = false.obs;
  final message = ''.obs;

  /// Scans that were moved to the vault.
  List<ScanItem> get items => _repo.items.where((e) => e.inVault).toList();

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void onReady() {
    super.onReady();
    unlock(); // ask for the fingerprint as soon as the screen opens
  }

  // Lock the vault again when the app goes to the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) unlocked.value = false;
  }

  void lock() => unlocked.value = false;

  /// [pinOnly] true skips biometrics and uses the phone PIN/pattern.
  /// [pinOnly] true skips biometrics and uses the phone PIN/pattern.
  Future<void> unlock({bool pinOnly = false}) async {
    if (checking.value) return;
    checking.value = true;
    message.value = '';
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) {
        message.value =
            'Set a screen lock (fingerprint, PIN or pattern) in your phone settings first.';
        return;
      }

      final hasBiometrics = (await _auth.getAvailableBiometrics()).isNotEmpty;
      // local_auth 3.x: options are plain parameters (no AuthenticationOptions).
      final ok = await _auth.authenticate(
        localizedReason: 'Unlock your private vault',
        biometricOnly: hasBiometrics && !pinOnly,
        persistAcrossBackgrounding: true,
      );
      unlocked.value = ok;
    } catch (_) {
      // v3 throws LocalAuthException, v2 throws PlatformException.
      // A generic catch works for both versions.
      message.value = 'Could not authenticate. Please try again.';
    } finally {
      checking.value = false;
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
