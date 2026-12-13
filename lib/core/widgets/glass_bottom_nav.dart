import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:qr_toolkit/core/theme/app_palette.dart';
import '../theme/app_colors.dart';

class GlassBottomNav extends StatelessWidget {
  const GlassBottomNav({
    super.key,
    required this.index,
    required this.onChanged,
    required this.onScan,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback onScan;

  static const _icons = [
    Icons.home_rounded,
    Icons.add_circle_outline_rounded,
    Icons.history_rounded,
    Icons.settings_rounded,
  ];

  Widget _item(int i, AppPalette p) => IconButton(
    onPressed: () => onChanged(i),
    icon: Icon(_icons[i], color: index == i ? p.accent : p.textMuted),
  );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final radius = BorderRadius.circular(30);
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            height: 60,
            decoration: BoxDecoration(
              color: p.nav,
              borderRadius: radius,
              border: Border.all(color: p.glassBorder),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _item(0, p),
                _item(1, p),
                _ScanButton(onTap: onScan),
                _item(2, p),
                _item(3, p),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanButton extends StatelessWidget {
  const _ScanButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        height: 46,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColors.primaryGradient,
          boxShadow: [BoxShadow(color: AppColors.violetGlow, blurRadius: 16)],
        ),
        child: const Icon(
          Icons.qr_code_scanner_rounded,
          color: AppColors.onGradient,
        ),
      ),
    );
  }
}
