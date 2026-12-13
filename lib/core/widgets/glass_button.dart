import 'package:flutter/material.dart';
import '../constants/app_spacing.dart';
import '../theme/app_palette.dart';
import 'glass_card.dart';

class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = color ?? p.textPrimary;
    return GlassCard(
      onTap: onPressed,
      borderColor: p.glassBorderStrong,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: c),
            const SizedBox(width: AppSpacing.sm),
          ],
          Text(label,
              style: TextStyle(color: c, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}