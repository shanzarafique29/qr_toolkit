import 'package:get/get.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/storage_service.dart';

class SplashController extends GetxController {
  final _storage = Get.find<StorageService>();
  final _auth = Get.find<AuthService>();

  @override
  void onReady() {
    super.onReady();
    Future.delayed(const Duration(milliseconds: 2200), _next);
  }

  /// First install:   splash -> onboarding -> login -> main
  /// Logged in:       splash -> main
  /// Logged out:      splash -> login
  void _next() {
    final String route;
    if (!_storage.onboardingDone) {
      route = AppRoutes.onboarding;
    } else if (_auth.isLoggedIn) {
      route = AppRoutes.main;
    } else {
      route = AppRoutes.login;
    }
    Get.offAllNamed(route);
  }
}