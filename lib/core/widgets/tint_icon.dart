import 'package:flutter/material.dart';
import '../constants/app_spacing.dart';
import '../theme/app_palette.dart';

class TintIcon extends StatelessWidget {
  const TintIcon({
    super.key,
    required this.icon,
    required this.color,
    required this.tint,
    this.size = 34,
  });

  final IconData icon;
  final Color color;
  final Color tint;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Icon(icon, size: size * 0.5, color: context.palette.readable(color)),
    );
  }
}