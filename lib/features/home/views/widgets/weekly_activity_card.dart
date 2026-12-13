import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/widgets.dart';
import '../../controllers/home_controller.dart';

class WeeklyActivityCard extends StatelessWidget {
  const WeeklyActivityCard({
    super.key,
    required this.stats,
    required this.onTap,
  });
  final WeeklyStats stats;
  final VoidCallback onTap;

  static const _chartHeight = 118.0; // total chart area (count + bar + label)

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final bars = stats.bars;

    // Busiest day of the week (first one wins on a tie).
    var peak = -1;
    var peakCount = 0;
    for (var i = 0; i < stats.counts.length; i++) {
      if (stats.counts[i] > peakCount) {
        peakCount = stats.counts[i];
        peak = i;
      }
    }

    return Semantics(
      label: 'This week, ${stats.total} scans. Tap to open insights.',
      button: true,
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: AppColors.primaryGradient,
                  ),
                  child: const Icon(
                    Icons.bar_chart_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'This week',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: stats.total.toDouble()),
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, __) {
                            final n = v.round();
                            return Text(
                              stats.total == 0
                                  ? 'No scans yet'
                                  : '$n ${stats.total == 1 ? 'scan' : 'scans'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodySmall?.copyWith(
                                color: p.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: p.textMuted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Chart
            SizedBox(
              height: _chartHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < bars.length; i++)
                    Expanded(
                      child: _Bar(
                        index: i,
                        value: bars[i].clamp(0.0, 1.0),
                        count: stats.counts[i],
                        label: stats.labels[i],
                        isToday: i == bars.length - 1,
                        isPeak: i == peak,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.index,
    required this.value,
    required this.count,
    required this.label,
    required this.isToday,
    required this.isPeak,
  });
  final int index;
  final double value;
  final int count;
  final String label;
  final bool isToday;
  final bool isPeak;

  bool get hasData => count > 0;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;

    // Heights follow the user's text scale so nothing overflows.
    final scaler = MediaQuery.textScalerOf(context);
    final labelStyle = t.bodySmall?.copyWith(
      fontSize: 11,
      color: isToday ? p.textPrimary : p.textMuted,
      fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
    );
    final countStyle = t.bodySmall?.copyWith(
      fontSize: 10,
      fontWeight: FontWeight.w700,
      color: p.textPrimary,
    );
    final labelHeight = scaler.scale(11) * 1.4;
    final countHeight = scaler.scale(10) * 1.4 + 4;
    const gap = 6.0;
    final showCount = hasData && (isToday || isPeak);

    return LayoutBuilder(
      builder: (context, c) {
        final maxBarHeight = (c.maxHeight - labelHeight - countHeight - gap)
            .clamp(0.0, double.infinity);
        final barWidth = (c.maxWidth * 0.5).clamp(6.0, 14.0);
        // Days with data never look empty; days without get a small stub.
        final target = hasData ? math.max(value, 0.1) : 0.0;

        return Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: target),
              // Later days take slightly longer = left-to-right wave.
              duration: Duration(milliseconds: 550 + index * 70),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: countHeight,
                    child: showCount
                        ? Opacity(
                            opacity: v.clamp(0.0, 1.0),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Text('$count', style: countStyle),
                            ),
                          )
                        : null,
                  ),
                  Container(
                    width: barWidth,
                    height: math.max(maxBarHeight * v, 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(barWidth / 2),
                      gradient:
                          isToday && hasData ? AppColors.primaryGradient : null,
                      color: isToday && hasData
                          ? null
                          : (hasData
                              ? AppColors.violet.withOpacity(0.55)
                              : p.textMuted.withOpacity(0.22)),
                      boxShadow: isToday && hasData
                          ? [
                              BoxShadow(
                                color: AppColors.cyan.withOpacity(0.35),
                                blurRadius: 10,
                                spreadRadius: 0.5,
                              ),
                            ]
                          : null,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: gap),
            SizedBox(
              height: labelHeight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, maxLines: 1, style: labelStyle),
              ),
            ),
          ],
        );
      },
    );
  }
}