import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../services/profile_service.dart';
import '../theme/app_colors.dart';

/// Round avatar: the chosen photo, or the first letter of the name.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, this.size = 48, this.ring = false});
  final double size;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final profile = Get.find<ProfileService>();
    return Obx(() {
      final bytes = profile.photo.value;
      final name = profile.displayName;
      final initial = name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: bytes == null ? AppColors.primaryGradient : null,
          image: bytes == null
              ? null
              : DecorationImage(image: MemoryImage(bytes), fit: BoxFit.cover),
          border: ring
              ? Border.all(color: Colors.white.withOpacity(0.75), width: 2)
              : null,
        ),
        child: bytes == null
            ? Text(
                initial,
                style: TextStyle(
                  color: AppColors.onGradient,
                  fontWeight: FontWeight.w800,
                  fontSize: size * 0.4,
                ),
              )
            : null,
      );
    });
  }
}