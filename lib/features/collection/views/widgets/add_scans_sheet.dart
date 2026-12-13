import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../data/models/scan_collection.dart';
import '../../../../data/repositories/collection_repository.dart';
import '../../../../data/repositories/scan_repository.dart';
import '../../../scanner/views/widgets/result_parts.dart';
import 'collection_widgets.dart';

/// Pick scans from History and move them into a collection.
class AddScansSheet {
  static Future<int?> show(ScanCollection col) {
    final p = Get.context?.palette ?? AppPalette.dark;
    return Get.bottomSheet<int>(
      _Sheet(col: col),
      backgroundColor: p.sheetSolid,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    );
  }
}

class _Sheet extends StatefulWidget {
  const _Sheet({required this.col});
  final ScanCollection col;

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  final _scans = Get.find<ScanRepository>();
  final _cols = Get.find<CollectionRepository>();
  final _selected = <String>{};
  String _query = '';
  bool _busy = false;

  // Snapshot of scans that can be added (not private, not already here).
  late final _all = _scans.items
      .where((e) => !e.inVault && e.collectionId != widget.col.id)
      .toList();

  Future<void> _add() async {
    if (_busy || _selected.isEmpty) return;
    setState(() => _busy = true);
    var n = 0;
    try {
      for (final s in _all.where((e) => _selected.contains(e.id))) {
        await _scans.update(s.copyWith(collectionId: widget.col.id));
        n++;
      }
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      Get.snackbar('Error', 'Could not add some scans.');
      return;
    }
    Get.back(result: n);
    Get.snackbar('Added', n == 1 ? '1 scan added' : '$n scans added',
        duration: const Duration(seconds: 2));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = context.palette;
    final q = _query.trim().toLowerCase();
    final list = q.isEmpty
        ? _all
        : _all
            .where((e) =>
                e.title.toLowerCase().contains(q) ||
                e.raw.toLowerCase().contains(q))
            .toList();
    final n = _selected.length;

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.8,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                const SheetHandle(),
                Row(
                  children: [
                    CollectionBadge(
                        color: widget.col.color,
                        icon: widget.col.icon,
                        size: 38),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('Add to ${widget.col.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.titleLarge?.copyWith(
                              fontSize: 18, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Search your scans',
                    hintStyle: TextStyle(color: p.textFaint),
                    prefixIcon:
                        Icon(Icons.search_rounded, color: p.textMuted),
                    filled: true,
                    fillColor: p.glassFill,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: p.glassBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: AppColors.violet),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: list.isEmpty
                      ? Center(
                          child: Text(
                            _all.isEmpty
                                ? 'Every scan is already in this collection.'
                                : 'No scans match your search.',
                            style: t.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        )
                      : ListView.builder(
                          itemCount: list.length,
                          itemBuilder: (_, i) {
                            final s = list[i];
                            final on = _selected.contains(s.id);
                            final other = s.collectionId == null
                                ? null
                                : _cols.items
                                    .firstWhereOrNull(
                                        (c) => c.id == s.collectionId)
                                    ?.name;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Material(
                                color: on
                                    ? AppColors.violet.withOpacity(0.12)
                                    : p.glassFill,
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => on
                                        ? _selected.remove(s.id)
                                        : _selected.add(s.id));
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Row(
                                      children: [
                                        TintIcon(
                                            icon: s.type.icon,
                                            color: s.type.color,
                                            tint: s.type.tint),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(s.title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: t.bodyMedium
                                                      ?.copyWith(
                                                          fontWeight:
                                                              FontWeight
                                                                  .w600)),
                                              Text(
                                                other == null
                                                    ? '${s.type.label} · ${s.time}'
                                                    : '${s.type.label} · in $other',
                                                style: t.bodySmall,
                                              ),
                                            ],
                                          ),
                                        ),
                                        AnimatedContainer(
                                          duration: const Duration(
                                              milliseconds: 160),
                                          width: 24,
                                          height: 24,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: on
                                                ? AppColors.violet
                                                : Colors.transparent,
                                            border: Border.all(
                                              color: on
                                                  ? AppColors.violet
                                                  : p.glassBorderStrong,
                                              width: 1.6,
                                            ),
                                          ),
                                          child: on
                                              ? const Icon(Icons.check_rounded,
                                                  size: 16,
                                                  color: Colors.white)
                                              : null,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 8),
                n == 0
                    ? Opacity(
                        opacity: 0.55,
                        child: SecondaryButton(
                          icon: Icons.touch_app_rounded,
                          label: 'Select scans',
                          onTap: () {},
                        ),
                      )
                    : PrimaryButton(
                        icon: Icons.add_rounded,
                        label: n == 1 ? 'Add 1 scan' : 'Add $n scans',
                        onTap: _add,
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}