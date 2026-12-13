import 'package:get/get.dart';

void showComingSoon(String name) =>
    Get.snackbar(name, 'Coming in the next step',
        snackPosition: SnackPosition.BOTTOM);