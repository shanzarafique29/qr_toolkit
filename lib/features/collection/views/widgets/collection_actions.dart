import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/scan_collection.dart';
import '../../../../data/repositories/collection_repository.dart';
import '../../../../data/repositories/scan_repository.dart';
import 'collection_editor.dart';
import 'collection_widgets.dart';

/// Actions shared by the Collections list and the detail screen.
class CollectionActions {
  /// Asks first, then deletes. Returns true if the collection was deleted.
  /// [popScreen] closes the detail screen before deleting.
  static Future<bool> delete(ScanCollection col,
      {bool popScreen = false}) async {
    final repo = Get.find<CollectionRepository>();
    final scans = Get.find<ScanRepository>();
    final count = repo.countOf(col.id);

    final ok = await Get.dialog<bool>(
          AlertDialog(
            title: Text('Delete "${col.name}"?'),
            content: Text(count == 0
                ? 'This collection is empty.'
                : (count == 1
                    ? 'The scan stays in your History.'
                    : 'The $count scans stay in your History.')),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Cancel'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: () => Get.back(result: true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok) return false;

    if (popScreen) Get.back();

    // Release the scans first, so none keeps the id of a deleted collection.
    for (final s in repo.itemsOf(col.id).toList()) {
      await scans.update(s.copyWith(clearCollection: true));
    }
    await repo.delete(col.id);
    Get.snackbar('Deleted', '"${col.name}" was deleted',
        duration: const Duration(seconds: 2));
    return true;
  }

  /// Shares the raw content of every scan in the collection as text.
  static Future<void> shareAll(ScanCollection col) async {
    final items = Get.find<CollectionRepository>().itemsOf(col.id);
    if (items.isEmpty) {
      Get.snackbar('Nothing to share', 'This collection is empty.');
      return;
    }
    await Share.share('${col.name}\n\n${items.map((e) => e.raw).join('\n')}');
  }

  /// Long-press menu for a collection tile.
  static Future<void> showMenu(ScanCollection col) {
    final p = Get.context?.palette ?? AppPalette.dark;
    return Get.bottomSheet(
      _MenuSheet(col: col),
      backgroundColor: p.sheetSolid,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    );
  }
}

class _MenuSheet extends StatelessWidget {
  const _MenuSheet({required this.col});
  final ScanCollection col;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Row(
                children: [
                  CollectionBadge(color: col.color, icon: col.icon, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(col.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleLarge?.copyWith(fontSize: 17)),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('Edit'),
              onTap: () {
                Get.back();
                CollectionEditor.show(existing: col);
              },
            ),
            ListTile(
              leading: const Icon(Icons.ios_share_rounded),
              title: const Text('Share all'),
              onTap: () {
                Get.back();
                CollectionActions.shareAll(col);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
              title: const Text('Delete',
                  style: TextStyle(color: AppColors.danger)),
              onTap: () {
                Get.back();
                CollectionActions.delete(col);
              },
            ),
          ],
        ),
      ),
    );
  }
}