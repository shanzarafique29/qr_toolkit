import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/widgets.dart';
import '../controllers/permission_controller.dart';

class PermissionView extends GetView<PermissionController> {
  const PermissionView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return AppScaffold(
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 104,
            height: 104,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.violetTint,
              boxShadow: [
                BoxShadow(color: Color(0x1F7C5CFF), spreadRadius: 14),
                BoxShadow(color: Color(0x0F7C5CFF), spreadRadius: 30),
              ],
            ),
            child: Icon(
              Icons.photo_camera_rounded,
              size: 44,
              // light mein halke violet par safed gum ho jata tha
              color: p.isDark ? Colors.white : AppColors.violet,
            ),
          ),
          const Gap(48),
          Text('Allow camera access', style: t.headlineMedium),
          const Gap(AppSpacing.md),
          Text(
            'Codes are read on your phone.\nLink and product checks use the internet.',
            style: t.bodySmall,
            textAlign: TextAlign.center,
          ),
          const Gap(AppSpacing.xl * 1.5),
          Obx(() => GradientButton(
                label: 'Allow camera',
                onPressed:
                    controller.isLoading.value ? null : controller.allowCamera,
              )),
          const Gap(AppSpacing.md),
          GlassButton(
            label: 'Scan from gallery instead',
            onPressed: controller.goToApp,
          ),
        ],
      ),
    );
  }
}