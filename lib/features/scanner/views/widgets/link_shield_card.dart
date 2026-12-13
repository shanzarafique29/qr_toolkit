import 'package:flutter/material.dart';
import 'package:qr_toolkit/core/services/link_shield_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/widgets.dart';

/// Animated score ring plus the list of checks.
class LinkShieldCard extends StatefulWidget {
  const LinkShieldCard({super.key, required this.url, this.future});
  final String url;

  /// Reuse a report that was already requested by the parent screen.
  final Future<ShieldReport>? future;

  @override
  State<LinkShieldCard> createState() => _LinkShieldCardState();
}

class _LinkShieldCardState extends State<LinkShieldCard> {
  late Future<ShieldReport> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.future ?? LinkShieldService().analyze(widget.url);
  }

  void _retry() {
    setState(() => _future = LinkShieldService().analyze(widget.url));
  }

  Color _color(int score) => score >= 80
      ? AppColors.mint
      : (score >= 50 ? AppColors.amber : AppColors.danger);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: FutureBuilder<ShieldReport>(
        future: _future,
        builder: (context, snap) {
          // The check failed (offline, timeout...).
          if (snap.hasError) {
            return Row(
              children: [
                Icon(Icons.shield_outlined, color: p.textMuted),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Link Shield could not check this link.',
                      style: t.bodySmall),
                ),
                TextButton(onPressed: _retry, child: const Text('Retry')),
              ],
            );
          }
          if (!snap.hasData) {
            return Row(
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 12),
                Text('Link Shield is checking...', style: t.bodySmall),
              ],
            );
          }

          final r = snap.data!;
          final color = _color(r.score);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: r.score / 100),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: v,
                          strokeWidth: 6,
                          strokeCap: StrokeCap.round,
                          color: color,
                          backgroundColor: p.glassBorderStrong,
                        ),
                      ),
                      Text(
                        '${(v * 100).round()}',
                        style: t.titleLarge?.copyWith(
                            fontSize: 22, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Link Shield: ${r.verdict}',
                      style: t.bodyMedium?.copyWith(
                        color: p.readable(color),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final c in r.checks)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 1),
                              child: Icon(
                                c.ok
                                    ? Icons.check_circle_rounded
                                    : Icons.warning_rounded,
                                size: 15,
                                color: p.readable(
                                    c.ok ? AppColors.mint : AppColors.amber),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(child: Text(c.label, style: t.bodySmall)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}