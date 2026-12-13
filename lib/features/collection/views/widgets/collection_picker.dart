import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/scan_collection.dart';
import '../../../../data/models/scan_item.dart';
import '../../../../data/repositories/collection_repository.dart';
import '../../../../data/repositories/scan_repository.dart';
import 'collection_editor.dart';
import 'collection_widgets.dart';

class CollectionPicker {
  /// One scan.
  static Future<void> show(ScanItem item) async {
    await showMany([item.id]);
  }

  /// Several scans at once (History select mode).
  /// Returns true if the user picked a collection (or removed it).
  static Future<bool> showMany(List<String> ids) async {
    final p = Get.context?.palette ?? AppPalette.dark;
    final done = await Get.bottomSheet<bool>(
      _PickerSheet(itemIds: ids),
      backgroundColor: p.sheetSolid,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    );
    return done ?? false;
  }
}

class _PickerSheet extends StatefulWidget {
  const _PickerSheet({required this.itemIds});
  final List<String> itemIds;

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  bool _busy = false;

  /// [target] null means "remove from collection".
  Future<void> _assign(ScanCollection? target) async {
    if (_busy) return;
    setState(() => _busy = true);
    HapticFeedback.selectionClick();

    final scans = Get.find<ScanRepository>();
    var moved = 0;
    try {
      for (final id in widget.itemIds) {
        final cur = scans.items.firstWhereOrNull((e) => e.id == id);
        if (cur == null) continue;
        await scans.update(
          target == null
              ? cur.copyWith(clearCollection: true)
              : cur.copyWith(collectionId: target.id),
        );
        moved++;
      }
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      Get.snackbar('Error', 'Could not update the collection.');
      return;
    }

    Get.back(result: true);
    final many = moved > 1;
    Get.snackbar(
      target == null ? 'Removed' : 'Added',
      target == null
          ? (many
              ? '$moved scans removed from their collection'
              : 'Removed from collection')
          : (many
              ? '$moved scans added to ${target.name}'
              : 'Added to ${target.name}'),
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> _createNew() async {
    final col = await CollectionEditor.show();
    if (col != null) await _assign(col);
  }

  @override
  Widget build(BuildContext context) {
    final repo = Get.find<CollectionRepository>();
    final scans = Get.find<ScanRepository>();
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final many = widget.itemIds.length > 1;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.75,
        ),
        child: Obx(() {
          // Collections the chosen scans are in right now.
          final cols = scans.items
              .where((e) => widget.itemIds.contains(e.id))
              .map((e) => e.collectionId)
              .toSet();
          final current = cols.length == 1 ? cols.first : null;
          final anyInCollection = cols.any((c) => c != null);

          return ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            children: [
              const SheetHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 0, 6, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      many
                          ? 'Add ${widget.itemIds.length} scans'
                          : 'Add to collection',
                      style: t.titleLarge?.copyWith(
                          fontSize: 20, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text('Choose where to keep ${many ? 'them' : 'it'}',
                        style: t.bodySmall),
                  ],
                ),
              ),
              for (final c in repo.items)
                _PickerRow(
                  leading: CollectionBadge(
                      color: c.color, icon: c.icon, size: 42),
                  title: c.name,
                  subtitle: _countLabel(repo.countOf(c.id)),
                  selected: current == c.id,
                  tint: c.color,
                  onTap: () => _assign(c),
                ),
              _PickerRow(
                leading: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(Icons.add_rounded,
                      color: AppColors.onGradient),
                ),
                title: 'New collection',
                subtitle: 'Create one and add right away',
                onTap: _createNew,
              ),
              if (anyInCollection)
                _PickerRow(
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: p.glassFill,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: p.glassBorder),
                    ),
                    child: Icon(Icons.folder_off_rounded,
                        size: 20, color: p.textPrimary),
                  ),
                  title: 'Remove from collection',
                  onTap: () => _assign(null),
                ),
            ],
          );
        }),
      ),
    );
  }

  String _countLabel(int n) => n == 1 ? '1 scan' : '$n scans';
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.leading,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.selected = false,
    this.tint,
  });
  final Widget leading;
  final String title;
  final String? subtitle;
  final bool selected;
  final Color? tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final radius = BorderRadius.circular(18);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected
            ? (tint ?? AppColors.violet).withOpacity(0.12)
            : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected
                    ? (tint ?? AppColors.violet).withOpacity(0.5)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600)),
                      if (subtitle != null)
                        Text(subtitle!, style: t.bodySmall),
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, color: p.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}