import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/scan_collection.dart';
import '../../../data/models/scan_item.dart';
import '../../../data/repositories/collection_repository.dart';
import '../../../data/repositories/scan_repository.dart';
import '../../history/views/history_detail_view.dart';
import '../../history/views/widgets/scan_list_tile.dart';
import '../../scanner/views/widgets/result_parts.dart';
import 'widgets/add_scans_sheet.dart';
import 'widgets/collection_actions.dart';
import 'widgets/collection_editor.dart';
import 'widgets/collection_widgets.dart';

class CollectionDetailView extends StatelessWidget {
  const CollectionDetailView({super.key, required this.id});
  final String id;

  static void open(String id) => Get.to(() => CollectionDetailView(id: id));

  Future<void> _remove(ScanRepository scans, ScanItem item) async {
    await scans.update(item.copyWith(clearCollection: true));
    Get.closeAllSnackbars();
    Get.snackbar(
      'Removed',
      '"${item.title}" removed from the collection',
      duration: const Duration(seconds: 4),
      mainButton: TextButton(
        onPressed: () {
          Get.closeAllSnackbars();
          scans.update(item.copyWith(collectionId: id));
        },
        child: const Text('Undo'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = Get.find<CollectionRepository>();
    final scans = Get.find<ScanRepository>();
    final t = Theme.of(context).textTheme;
    final p = context.palette;

    return AppScaffold(
      body: Obx(() {
        final col = repo.items.firstWhereOrNull((c) => c.id == id);
        if (col == null) return const SizedBox.shrink();
        final items = repo.itemsOf(id);

        return Column(
          children: [
            _TopBar(col: col),
            const Gap(AppSpacing.sm),
            _Hero(col: col, count: items.length),
            const Gap(AppSpacing.md),
            if (items.isNotEmpty) ...[
              Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      icon: Icons.add_rounded,
                      label: 'Add scans',
                      onTap: () => AddScansSheet.show(col),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SecondaryButton(
                      icon: Icons.ios_share_rounded,
                      label: 'Share all',
                      onTap: () => CollectionActions.shareAll(col),
                    ),
                  ),
                ],
              ),
              const Gap(AppSpacing.md),
            ],
            Expanded(
              child: items.isEmpty
                  ? _Empty(col: col)
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding:
                          const EdgeInsets.only(bottom: AppSpacing.lg),
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final item = items[i];
                        return ScanListTile(
                          item: item,
                          onTap: () => HistoryDetailView.open(item.id),
                          trailing: IconButton(
                            tooltip: 'Remove from collection',
                            onPressed: () => _remove(scans, item),
                            icon: Icon(Icons.close_rounded,
                                color: p.textMuted),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      }),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.col});
  final ScanCollection col;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        GlassCircleButton(
            icon: Icons.arrow_back_rounded, onTap: () => Get.back()),
        const Spacer(),
        PopupMenuButton<String>(
          color: p.sheetSolid,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onSelected: (v) {
            if (v == 'edit') CollectionEditor.show(existing: col);
            if (v == 'share') CollectionActions.shareAll(col);
            if (v == 'delete') {
              CollectionActions.delete(col, popScreen: true);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: 'edit',
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.edit_rounded),
                title: Text('Edit'),
              ),
            ),
            PopupMenuItem(
              value: 'share',
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.ios_share_rounded),
                title: Text('Share all'),
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.delete_outline_rounded),
                title: Text('Delete'),
              ),
            ),
          ],
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.glassFill,
              border: Border.all(color: p.glassBorder),
            ),
            child: Icon(Icons.more_horiz_rounded, color: p.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.col, required this.count});
  final ScanCollection col;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [col.color, Color.lerp(col.color, Colors.black, 0.55)!],
        ),
        boxShadow: [
          BoxShadow(
            color: col.color.withOpacity(0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            bottom: -22,
            child: Icon(col.icon,
                size: 130, color: Colors.white.withOpacity(0.10)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(col.icon, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        col.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleLarge?.copyWith(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        count == 1 ? '1 scan' : '$count scans',
                        style: t.bodySmall?.copyWith(color: Colors.white70),
                      ),
                    ],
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

class _Empty extends StatelessWidget {
  const _Empty({required this.col});
  final ScanCollection col;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(
              opacity: 0.85,
              child: CollectionBadge(
                  color: col.color, icon: col.icon, size: 72),
            ),
            const SizedBox(height: 18),
            Text('Nothing here yet',
                style: t.titleLarge
                    ?.copyWith(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
              'Add scans from your History, or open any scan and tap Collection.',
              textAlign: TextAlign.center,
              style: t.bodySmall,
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: 220,
              child: PrimaryButton(
                icon: Icons.add_rounded,
                label: 'Add scans',
                onTap: () => AddScansSheet.show(col),
              ),
            ),
          ],
        ),
      ),
    );
  }
}