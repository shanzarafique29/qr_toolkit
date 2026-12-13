import 'package:flutter/material.dart';
import '../theme/app_palette.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: t.titleLarge?.copyWith(fontSize: 16)),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(action!,
                style: t.bodySmall?.copyWith(color: context.palette.accent)),
          ),
      ],
    );
  }
}