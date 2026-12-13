import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService extends GetxService {
  late final SharedPreferences _prefs;
  static const _kOnboarding = 'onboarding_done';
  static const _kPermission = 'permission_shown';

  Future<StorageService> init() async {
    _prefs = await SharedPreferences.getInstance();
    return this;
  }

  bool get onboardingDone => _prefs.getBool(_kOnboarding) ?? false;
  Future<void> setOnboardingDone() => _prefs.setBool(_kOnboarding, true);

  /// The camera permission screen is shown only once (after the first login).
  bool get permissionShown => _prefs.getBool(_kPermission) ?? false;
  Future<void> setPermissionShown() => _prefs.setBool(_kPermission, true);
}