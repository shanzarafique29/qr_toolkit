import 'package:flutter/material.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/widgets.dart';

class RecentEmpty extends StatelessWidget {
  const RecentEmpty({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history_rounded, color: p.textMuted),
            const Gap(AppSpacing.sm),
            Text('No recent scans yet  ',
                style: t.bodySmall),
          ],
        ),
      ),
    );
  }
}