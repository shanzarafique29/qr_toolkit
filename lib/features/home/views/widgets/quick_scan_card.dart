import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/widgets.dart';

class QuickScanCard extends StatefulWidget {
  const QuickScanCard({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  State<QuickScanCard> createState() => _QuickScanCardState();
}

class _QuickScanCardState extends State<QuickScanCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final glow = p.isDark ? Colors.white : AppColors.violet;

    return GlassCard(
      gradient: AppColors.heroGradient,
      padding: const EdgeInsets.all(20),
      onTap: () {
        HapticFeedback.mediumImpact();
        widget.onTap();
      },
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Quick scan',
                    style: t.titleLarge?.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2)),
                const SizedBox(height: 4),
                Text('Point at any QR or barcode', style: t.bodySmall),
              ],
            ),
          ),
          SizedBox(
            width: 76,
            height: 76,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Two soft rings expanding outwards.
                for (final shift in const [0.0, 0.5])
                  AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, __) {
                      final v = (_pulse.value + shift) % 1.0;
                      return Container(
                        width: 52 + 24 * v,
                        height: 52 + 24 * v,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: glow.withOpacity((1 - v) * 0.35),
                            width: 1.5,
                          ),
                        ),
                      );
                    },
                  ),
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: p.isDark ? Colors.white : null,
                    gradient: p.isDark ? null : AppColors.primaryGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: p.isDark ? Colors.white54 : AppColors.violetGlow,
                        blurRadius: 20,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 26,
                    // Dark mode has a white circle, so the icon must be dark.
                    color: p.isDark ? Colors.black87 : AppColors.onGradient,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}