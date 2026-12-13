import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/services/storage_service.dart';

class PermissionController extends GetxController {
  final isLoading = false.obs;

  Future<void> allowCamera() async {
    isLoading.value = true;
    final status = await Permission.camera.request();
    isLoading.value = false;

    if (status.isGranted) {
      goToApp();
    } else if (status.isPermanentlyDenied) {
      await openAppSettings();
    } else {
      Get.snackbar('Camera needed', 'Allow the camera to scan codes.',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  void goToApp() {
    Get.find<StorageService>().setPermissionShown();
    Get.offAllNamed(AppRoutes.main);
  }
}