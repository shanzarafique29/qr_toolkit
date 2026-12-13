import 'package:flutter/material.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../data/models/scan_item.dart';
import '../../../history/views/history_detail_view.dart';

class RecentScanTile extends StatelessWidget {
  const RecentScanTile({super.key, required this.item});
  final ScanItem item;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final type = item.type;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: GlassCard(
        padding: const EdgeInsets.all(AppSpacing.sm),
        onTap: () => HistoryDetailView.open(item.id),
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
                    style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text('${type.label} · ${item.time}', style: t.bodySmall),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.textMuted),
          ],
        ),
      ),
    );
  }
}
