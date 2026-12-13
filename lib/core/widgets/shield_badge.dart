import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';

class ShieldBadge extends StatelessWidget {
  const ShieldBadge({super.key, required this.score});
  final int score;

  @override
  Widget build(BuildContext context) {
    final (label, color) = score >= 80
        ? ('Safe', AppColors.mint)
        : (score >= 50
            ? ('Caution', AppColors.amber)
            : ('Risky', AppColors.danger));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(35),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withAlpha(110)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: context.palette.readable(color),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}