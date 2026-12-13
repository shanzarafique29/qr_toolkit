import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/splash_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';

class SplashView extends GetView<SplashController> {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;

    // AppScaffold: theme ka background, glow aur status bar ke icons khud sambhalta hai
    return AppScaffold(
      padding: EdgeInsets.zero,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.8, end: 1.0),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutBack,
          builder: (_, v, child) => Opacity(
            opacity: v.clamp(0.0, 1.0),
            child: Transform.scale(scale: v, child: child),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // QR card: hamesha safed par kaala (har mode mein)
              Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.violet.withAlpha(115),
                      blurRadius: 45,
                      spreadRadius: 8,
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: const Padding(
                  padding: EdgeInsets.all(16.0),
                  // Apni QR image yahan laga sakti hain:
                  // Image.asset('assets/images/qr_logo.png', fit: BoxFit.contain)
                  child: Center(
                    child: Icon(
                      Icons.qr_code_2_rounded,
                      size: 130,
                      color: AppColors.qrDark,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              Text(
                'QR Toolkit',
                style: t.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                ),
              ),

              const SizedBox(height: 8),

              // bodySmall pehle se theme ka muted rang hai
              Text(
                'Scan. Create. Stay safe.',
                style: t.bodySmall?.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}