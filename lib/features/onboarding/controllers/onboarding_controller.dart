import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/services/storage_service.dart';
import '../data/onboarding_items.dart';

class OnboardingController extends GetxController {
  final pageController = PageController();
  final page = 0.obs;

  bool get isLast => page.value == onboardingItems.length - 1;

  void onPageChanged(int i) => page.value = i;

  void next() {
    if (isLast) {
      finish();
    } else {
      pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> finish() async {
    await Get.find<StorageService>().setOnboardingDone();
    Get.offAllNamed(AppRoutes.login);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}