import 'package:flutter/material.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../../../core/widgets/shield_badge.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../data/models/scan_item.dart';

class ScanListTile extends StatelessWidget {
  const ScanListTile({
    super.key,
    required this.item,
    required this.onTap,
    this.onLongPress,
    this.selected = false,
    this.trailing,
  });

  final ScanItem item;
  final VoidCallback onTap;

  /// Long-press (History uses it to start select mode).
  final VoidCallback? onLongPress;

  /// Highlights the tile border when it is selected.
  final bool selected;

  /// Replaces the default chevron (for example a check mark in select mode).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final type = item.type;
    final hasNote = item.note.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: PressScale(
        // Soft glow + a tiny shrink when the tile is selected.
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: p.accent.withValues(alpha: 0.28),
                      blurRadius: 16,
                    ),
                  ]
                : const [],
          ),
          child: AnimatedScale(
            scale: selected ? 0.985 : 1,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: GlassCard(
              padding: const EdgeInsets.all(AppSpacing.sm),
              borderColor: selected ? p.accent : null,
              onTap: onTap,
              onLongPress: onLongPress,
              child: Row(
                children: [
                  TintIcon(icon: type.icon, color: type.color, tint: type.tint),
                  const Gap(AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                '${type.label} · ${item.time}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodySmall,
                              ),
                            ),
                            if (hasNote) ...[
                              const SizedBox(width: 6),
                              Icon(Icons.sticky_note_2_rounded,
                                  size: 13, color: p.textMuted),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (item.shield != null) ...[
                    ShieldBadge(score: item.shield!),
                    const SizedBox(width: 4),
                  ],
                  // Chevron <-> check mark switch with a small pop.
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(trailing == null ? 'chev' : 'sel-$selected'),
                      child: trailing ??
                          Icon(Icons.chevron_right_rounded,
                              color: p.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}