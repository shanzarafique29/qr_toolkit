import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 120});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: const [
          BoxShadow(color: AppColors.violetGlow, blurRadius: 40, spreadRadius: 4),
        ],
      ),
      child: Icon(Icons.qr_code_2_rounded,
          size: size * 0.6, color: AppColors.onGradient),
    );
  }
}