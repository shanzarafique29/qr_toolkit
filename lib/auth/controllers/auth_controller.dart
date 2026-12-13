import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/storage_service.dart';

/// State for the login, sign-up and forgot-password screens.
/// (The text fields live in the views, so nothing is disposed too early
/// while the screen is still fading out.)
class AuthController extends GetxController {
  final _auth = Get.find<AuthService>();
  final _storage = Get.find<StorageService>();

  final loading = false.obs;
  final error = RxnString();
  final resetSent = false.obs;

  void clear() {
    error.value = null;
    resetSent.value = false;
  }

  Future<void> signIn(String email, String password) async {
    if (loading.value) return;
    loading.value = true;
    error.value = null;
    final err = await _auth.signIn(email.trim(), password);
    loading.value = false;
    if (err != null) {
      error.value = err;
      return;
    }
    _enterApp();
  }

  Future<void> signUp(String name, String email, String password) async {
    if (loading.value) return;
    loading.value = true;
    error.value = null;
    final err = await _auth.signUp(
      name: name.trim(),
      email: email.trim(),
      password: password,
    );
    loading.value = false;
    if (err != null) {
      error.value = err;
      return;
    }
    _enterApp();
  }

  Future<void> sendReset(String email) async {
    if (loading.value) return;
    loading.value = true;
    error.value = null;
    final err = await _auth.sendReset(email.trim());
    loading.value = false;
    if (err != null) {
      error.value = err;
      return;
    }
    resetSent.value = true;
  }

  /// First login: camera permission screen once, then the app.
  void _enterApp() {
    FocusManager.instance.primaryFocus?.unfocus();
    Get.offAllNamed(
      _storage.permissionShown ? AppRoutes.main : AppRoutes.permission,
    );
  }
}