import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';

/// "Step 1 of 2" progress: filled segments up to [step].
class StepBar extends StatelessWidget {
  const StepBar({super.key, required this.step, this.total = 2});
  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        for (var i = 0; i < total; i++)
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 4,
              margin: EdgeInsets.only(right: i == total - 1 ? 0 : 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                gradient: i < step ? AppColors.primaryGradient : null,
                color: i < step ? null : p.glassBorderStrong,
              ),
            ),
          ),
      ],
    );
  }
}