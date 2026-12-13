import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/widgets.dart';
import '../controllers/onboarding_controller.dart';
import '../data/onboarding_items.dart';
import 'widgets/onboarding_page.dart';

class OnboardingView extends GetView<OnboardingController> {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: controller.finish,
              child: Text('Skip',
                  style: TextStyle(color: context.palette.textMuted)),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: controller.pageController,
              onPageChanged: controller.onPageChanged,
              itemCount: onboardingItems.length,
              itemBuilder: (_, i) => OnboardingPage(item: onboardingItems[i]),
            ),
          ),
          Obx(() => PageDots(
                count: onboardingItems.length,
                index: controller.page.value,
              )),
          const Gap(AppSpacing.lg),
          Obx(() => GradientButton(
                label: controller.isLast ? 'Get started' : 'Next',
                onPressed: controller.next,
              )),
          const Gap(AppSpacing.xl),
        ],
      ),
    );
  }
}