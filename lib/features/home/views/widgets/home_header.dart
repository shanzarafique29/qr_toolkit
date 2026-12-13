import 'package:flutter/material.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/widgets.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.greeting, required this.streak});
  final String greeting;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final active = streak > 0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(greeting,
                  style: t.bodySmall?.copyWith(letterSpacing: 0.4)),
              const Gap(2),
              Text('Ready to scan?',
                  style: t.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700, letterSpacing: -0.3)),
            ],
          ),
        ),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                size: 18,
                color: active ? p.readable(AppColors.amber) : p.textMuted,
              ),
              const Gap(AppSpacing.xs),
              Text(
                active ? '$streak day streak' : 'Start a streak',
                style: t.bodySmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ],
    );
  }
}