import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/widgets.dart';
import '../controllers/insights_controller.dart';

const _cautionColor = Colors.amber;
const _riskyColor = Colors.redAccent;

class InsightsView extends StatelessWidget {
  const InsightsView({super.key});

  static void open() => Get.to(() => const InsightsView());

  @override
  Widget build(BuildContext context) {
    final c = Get.put(InsightsController());
    final t = Theme.of(context).textTheme;

    return AppScaffold(
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        children: [
          // Header
          _Reveal(
            index: 0,
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Get.back(),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                Expanded(child: Text('Insights', style: t.titleLarge)),
                const Icon(Icons.insights_rounded,
                    color: AppColors.cyan, size: 22),
                const SizedBox(width: 12),
              ],
            ),
          ),
          const Gap(AppSpacing.sm),

          // Period picker
          _Reveal(index: 1, child: _PeriodPicker(c: c)),
          const Gap(AppSpacing.sm),

          // Summary numbers
          _Reveal(index: 2, child: _SummaryCard(c: c)),
          const Gap(AppSpacing.sm),

          // Donut + legend
          _Reveal(index: 3, child: _TypeCard(c: c)),
          const Gap(AppSpacing.sm),

          // Bar chart
          _Reveal(index: 4, child: _BarChartCard(c: c)),
          const Gap(AppSpacing.sm),

          // Streak and top domain
          _Reveal(
            index: 5,
            child: Row(
              children: [
                Expanded(child: _StreakCard(c: c)),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: _TopDomainCard(c: c)),
              ],
            ),
          ),
          const Gap(AppSpacing.sm),

          // Busiest day
          _Reveal(index: 6, child: _BusiestDayCard(c: c)),
          const Gap(AppSpacing.sm),

          // Safe links
          _Reveal(index: 7, child: _ShieldCard(c: c)),
        ],
      ),
    );
  }
}

// ======================================================================
// Animation helpers
// ======================================================================

/// Fade + slide-up entrance. Later items take a bit longer, which gives a
/// natural staggered effect without any controller.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 450 + index * 90),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - v) * 24),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Number that counts up (and re-animates whenever the value changes).
class _CountUp extends StatelessWidget {
  const _CountUp(
    this.value, {
    this.style,
    this.decimals = 0,
    this.suffix = '',
  });
  final double value;
  final TextStyle? style;
  final int decimals;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) =>
          Text('${v.toStringAsFixed(decimals)}$suffix', style: style),
    );
  }
}

// ======================================================================
// Period picker
// ======================================================================

class _PeriodPicker extends StatelessWidget {
  const _PeriodPicker({required this.c});
  final InsightsController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = context.palette;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: pal.glassFill,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: pal.glassBorder),
      ),
      child: Obx(
        () => Row(
          children: [
            for (final p in InsightsController.periods)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    c.setDays(p);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: c.days.value == p
                          ? const LinearGradient(
                              colors: [AppColors.cyan, AppColors.violet],
                            )
                          : null,
                    ),
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 260),
                      style: (t.bodySmall ?? const TextStyle()).copyWith(
                        color:
                            c.days.value == p ? Colors.white : pal.textMuted,
                        fontWeight: c.days.value == p
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                      child: Text('$p days'),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ======================================================================
// Summary: total / daily average / trend
// ======================================================================

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.c});
  final InsightsController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = context.palette;

    return GlassCard(
      child: Obx(() {
        final trend = c.trendPercent;
        final up = (trend ?? 0) > 0;
        final down = (trend ?? 0) < 0;
        final trendColor = up
            ? pal.readable(AppColors.mint)
            : down
                ? _cautionColor
                : pal.textMuted;
        final trendIcon = up
            ? Icons.trending_up_rounded
            : down
                ? Icons.trending_down_rounded
                : Icons.trending_flat_rounded;

        Widget divider() => Container(
              width: 1,
              height: 40,
              color: pal.glassBorderStrong,
            );

        return Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  _CountUp(
                    c.total.toDouble(),
                    style: t.titleLarge?.copyWith(fontSize: 24),
                  ),
                  const SizedBox(height: 2),
                  Text('Total scans', style: t.bodySmall),
                ],
              ),
            ),
            divider(),
            Expanded(
              child: Column(
                children: [
                  _CountUp(
                    c.avgPerDay,
                    decimals: 1,
                    style: t.titleLarge?.copyWith(fontSize: 24),
                  ),
                  const SizedBox(height: 2),
                  Text('Per day', style: t.bodySmall),
                ],
              ),
            ),
            divider(),
            Expanded(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(trendIcon, size: 20, color: trendColor),
                      const SizedBox(width: 4),
                      Text(
                        trend == null
                            ? '-'
                            : '${trend > 0 ? '+' : ''}$trend%',
                        style: t.titleLarge
                            ?.copyWith(fontSize: 20, color: trendColor),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('vs previous', style: t.bodySmall),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ======================================================================
// Donut chart + legend
// ======================================================================

class _TypeCard extends StatelessWidget {
  const _TypeCard({required this.c});
  final InsightsController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = context.palette;

    return GlassCard(
      child: Obx(() {
        final total = c.total;
        if (total == 0) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.qr_code_scanner_rounded,
                      size: 34, color: pal.textMuted),
                  const SizedBox(height: 8),
                  Text('No scans in this period yet.', style: t.bodySmall),
                ],
              ),
            ),
          );
        }
        final parts = c.typeParts;
        return Row(
          children: [
            SizedBox(
              width: 120,
              height: 120,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // key restarts the sweep when period or data changes
                  TweenAnimationBuilder<double>(
                    key: ValueKey('donut-${c.days.value}-$total'),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 1000),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => CustomPaint(
                      size: const Size.square(120),
                      painter: _DonutPainter(
                        [
                          for (final p in parts) (p.$2 / total, p.$1.color),
                        ],
                        ringColor: pal.glassBorderStrong,
                        progress: v,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _CountUp(
                        total.toDouble(),
                        style: t.titleLarge?.copyWith(fontSize: 26),
                      ),
                      Text('scans', style: t.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                children: [
                  for (final p in parts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: p.$1.color,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: p.$1.color.withOpacity(0.5),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              InsightsController.typeLabels[p.$1] ??
                                  p.$1.label,
                              style: t.bodySmall,
                            ),
                          ),
                          Text(
                            '${p.$2}',
                            style: t.bodySmall,
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 36,
                            child: Text(
                              '${(p.$2 * 100 / total).round()}%',
                              textAlign: TextAlign.end,
                              style: t.bodySmall?.copyWith(
                                color: pal.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ======================================================================
// Bar chart (tap a bar to see its date + count)
// ======================================================================

class _BarChartCard extends StatelessWidget {
  const _BarChartCard({required this.c});
  final InsightsController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = context.palette;

    return GlassCard(
      child: Obx(() {
        final counts = c.buckets;
        final maxV = counts.fold<int>(0, (a, b) => math.max(a, b));
        final thin = counts.length > 14;
        final days = c.days.value;
        final raw = c.selectedBar.value;
        final sel = (raw != null && raw < counts.length) ? raw : null;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  c.weekly ? 'Per week' : 'Per day',
                  style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    sel == null
                        ? 'Tap a bar'
                        : '${c.bucketLabel(sel)}  •  ${counts[sel]}',
                    key: ValueKey(sel),
                    style: t.bodySmall?.copyWith(
                      color: sel == null ? pal.textMuted : pal.textPrimary,
                      fontWeight:
                          sel == null ? FontWeight.w400 : FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 110,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < counts.length; i++)
                    Expanded(
                      key: ValueKey('$days-$i'),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          c.selectBar(i);
                        },
                        child: Padding(
                          padding:
                              EdgeInsets.symmetric(horizontal: thin ? 1 : 4),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: TweenAnimationBuilder<double>(
                              tween: Tween(
                                begin: 0,
                                end: (counts[i] == 0 || maxV == 0)
                                    ? 0.03
                                    : math.max(counts[i] / maxV, 0.06),
                              ),
                              duration: Duration(
                                milliseconds: 450 + math.min(i * 15, 400),
                              ),
                              curve: Curves.easeOutCubic,
                              builder: (_, h, __) => FractionallySizedBox(
                                heightFactor: h,
                                child: AnimatedOpacity(
                                  duration: const Duration(milliseconds: 200),
                                  opacity:
                                      (sel != null && sel != i) ? 0.35 : 1,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(4),
                                      color: counts[i] == 0
                                          ? pal.glassBorderStrong
                                          : null,
                                      gradient: counts[i] == 0
                                          ? null
                                          : const LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [
                                                AppColors.cyan,
                                                AppColors.violet,
                                              ],
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            if (days == 7)
              Row(
                children: [
                  for (var i = 0; i < counts.length; i++)
                    Expanded(
                      child: Center(
                        child: Text(c.dayInitial(i), style: t.bodySmall),
                      ),
                    ),
                ],
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    c.weekly
                        ? '${counts.length} weeks ago'
                        : '$days days ago',
                    style: t.bodySmall,
                  ),
                  Text('Today', style: t.bodySmall),
                ],
              ),
          ],
        );
      }),
    );
  }
}

// ======================================================================
// Small cards
// ======================================================================

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.c});
  final InsightsController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GlassCard(
      child: Obx(() {
        final s = c.streak;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 18,
                  color: s > 0 ? Colors.orangeAccent : null,
                ),
                const SizedBox(width: 6),
                Text('Streak', style: t.bodySmall),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                _CountUp(
                  s.toDouble(),
                  style: t.titleLarge?.copyWith(fontSize: 22),
                ),
                const SizedBox(width: 4),
                Text(s == 1 ? 'day' : 'days', style: t.bodySmall),
              ],
            ),
          ],
        );
      }),
    );
  }
}

class _TopDomainCard extends StatelessWidget {
  const _TopDomainCard({required this.c});
  final InsightsController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.language_rounded,
                  size: 18, color: AppColors.cyan),
              const SizedBox(width: 6),
              Text('Top domain', style: t.bodySmall),
            ],
          ),
          const SizedBox(height: 6),
          Obx(
            () => AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                c.topDomain ?? '-',
                key: ValueKey(c.topDomain),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BusiestDayCard extends StatelessWidget {
  const _BusiestDayCard({required this.c});
  final InsightsController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return GlassCard(
      child: Obx(() {
        final b = c.busiestDay;
        return Row(
          children: [
            const Icon(Icons.event_available_rounded,
                size: 18, color: AppColors.violet),
            const SizedBox(width: 8),
            Text('Busiest day', style: t.bodySmall),
            const Spacer(),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                b == null ? '-' : '${b.$1}, ${b.$2} scans',
                key: ValueKey(b),
                style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ======================================================================
// Link Shield card (segmented safe / caution / risky bar)
// ======================================================================

class _ShieldCard extends StatelessWidget {
  const _ShieldCard({required this.c});
  final InsightsController c;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pal = context.palette;

    Widget chip(Color color, String label, int n) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text('$label $n', style: t.bodySmall),
          ],
        );

    return GlassCard(
      child: Obx(() {
        final percent = c.safeLinkPercent;
        final checked = c.shieldChecked;
        final safe = c.shieldSafe;
        final caution = c.shieldCaution;
        final risky = c.shieldRisky;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.shield_rounded,
                    size: 18, color: pal.readable(AppColors.mint)),
                const SizedBox(width: 6),
                Text('Safe links', style: t.bodySmall),
                const Spacer(),
                percent == null
                    ? Text('-', style: t.bodyMedium)
                    : _CountUp(
                        percent.toDouble(),
                        suffix: '%',
                        style: t.bodyMedium?.copyWith(
                          color: pal.readable(AppColors.mint),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (_, box) {
                double w(int n) =>
                    checked == 0 ? 0 : box.maxWidth * n / checked;
                const d = Duration(milliseconds: 700);
                return ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 8,
                    width: box.maxWidth,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: ColoredBox(color: pal.glassBorderStrong),
                        ),
                        Row(
                          children: [
                            AnimatedContainer(
                              duration: d,
                              curve: Curves.easeOutCubic,
                              width: w(safe),
                              height: 8,
                              color: AppColors.mint,
                            ),
                            AnimatedContainer(
                              duration: d,
                              curve: Curves.easeOutCubic,
                              width: w(caution),
                              height: 8,
                              color: _cautionColor,
                            ),
                            AnimatedContainer(
                              duration: d,
                              curve: Curves.easeOutCubic,
                              width: w(risky),
                              height: 8,
                              color: _riskyColor,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            if (checked == 0)
              Text(c.shieldSummary, style: t.bodySmall)
            else
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  chip(AppColors.mint, 'Safe', safe),
                  chip(_cautionColor, 'Caution', caution),
                  chip(_riskyColor, 'Risky', risky),
                ],
              ),
          ],
        );
      }),
    );
  }
}

// ======================================================================
// Donut painter
// ======================================================================

/// Ring chart. Each part is (fraction of the circle, color).
/// [progress] (0..1) drives the sweep-in animation.
class _DonutPainter extends CustomPainter {
  _DonutPainter(
    this.parts, {
    required this.ringColor,
    this.progress = 1,
  });
  final List<(double, Color)> parts;
  final Color ringColor;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);

    // Background ring
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = ringColor,
    );

    final gap = parts.length > 1 ? 0.05 : 0.0;
    var start = -math.pi / 2;
    var remaining = progress * math.pi * 2;
    for (final (fraction, color) in parts) {
      final full = fraction * math.pi * 2;
      final seg = math.min(full, remaining);
      if (seg <= 0) break;
      final sweep = math.max(seg - gap, 0.01);
      canvas.drawArc(
        rect,
        start + gap / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt
          ..color = color,
      );
      start += full;
      remaining -= seg;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.parts != parts ||
      old.ringColor != ringColor ||
      old.progress != progress;
}