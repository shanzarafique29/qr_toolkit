import 'package:flutter/material.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/onboarding_items.dart';

class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key, required this.item});
  final OnboardingItem item;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GlassCard(
          padding: const EdgeInsets.all(44),
          child: Icon(item.icon, size: 84, color: context.palette.accent),
        ),
        const Gap(AppSpacing.xl * 1.5),
        Text(item.title, style: t.headlineMedium, textAlign: TextAlign.center),
        const Gap(AppSpacing.md),
        Text(item.subtitle, style: t.bodySmall, textAlign: TextAlign.center),
      ],
    );
  }
}