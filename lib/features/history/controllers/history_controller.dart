import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:qr_toolkit/core/utils/csv_export.dart';
import 'package:qr_toolkit/features/collection/views/widgets/collection_picker.dart';
import '../../../data/models/scan_item.dart';
import '../../../data/models/scan_type.dart';
import '../../../data/repositories/scan_repository.dart';

/// The "Text" filter was removed. Text scans still show up under "All".
enum HistoryFilter {
  all('All', null),
  links('Links', ScanType.url),
  wifi('Wi-Fi', ScanType.wifi),
  products('Products', ScanType.product);

  const HistoryFilter(this.label, this.type);
  final String label;
  final ScanType? type;
}

class HistoryController extends GetxController {
  final _repo = Get.find<ScanRepository>();

  final query = ''.obs;
  final filter = HistoryFilter.all.obs;
  final searchCtrl = TextEditingController();

  /// Ids of the selected scans. Select mode is on while this is not empty.
  final selected = <String>{}.obs;

  bool get selecting => selected.isNotEmpty;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  void onInit() {
    super.onInit();
    // A scan can be deleted or moved to the vault from another screen:
    // drop its id so select mode never gets stuck.
    ever(_repo.items, (_) {
      if (selected.isEmpty) return;
      final alive =
          _repo.items.where((e) => !e.inVault).map((e) => e.id).toSet();
      selected.removeWhere((id) => !alive.contains(id));
    });
  }

  @override
  void onClose() {
    searchCtrl.dispose();
    super.onClose();
  }

  Iterable<ScanItem> get _visible => _repo.items.where((e) => !e.inVault);

  int get total => _visible.length;
  bool get hasAny => _visible.isNotEmpty;

  int countOf(HistoryFilter f) => f.type == null
      ? total
      : _visible.where((e) => e.type == f.type).length;

  bool get isFiltering =>
      query.value.trim().isNotEmpty || filter.value != HistoryFilter.all;

  // Selection is cleared when the list changes, so you never act on
  // scans that are hidden by the new search / filter.
  void setQuery(String v) {
    query.value = v;
    clearSelection();
  }

  void clearSearch() {
    searchCtrl.clear();
    setQuery('');
  }

  void setFilter(HistoryFilter f) {
    filter.value = f;
    clearSelection();
  }

  void resetFilters() {
    clearSearch();
    setFilter(HistoryFilter.all);
  }

  /// Newest first. Sorting here means the date groups are always in the
  /// right order, whatever order the repository keeps.
  List<ScanItem> get filtered {
    final q = query.value.trim().toLowerCase();
    final type = filter.value.type;
    final list = _visible.where((e) {
      if (type != null && e.type != type) return false;
      if (q.isEmpty) return true;
      return e.title.toLowerCase().contains(q) ||
          e.raw.toLowerCase().contains(q) ||
          e.note.toLowerCase().contains(q) ||
          e.type.label.toLowerCase().contains(q);
    }).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Map<String, List<ScanItem>> get grouped {
    final map = <String, List<ScanItem>>{};
    for (final s in filtered) {
      (map[_label(s.createdAt)] ??= []).add(s);
    }
    return map;
  }

  String _label(DateTime date) {
    final d = date.toLocal();
    final now = DateTime.now();
    // Whole days between two dates (not hours, so DST cannot shift it).
    final diff = DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(d.year, d.month, d.day))
        .inDays;
    if (diff <= 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  // ---------------- select mode ----------------

  void toggle(String id) {
    if (!selected.remove(id)) selected.add(id);
  }

  bool get allSelected {
    final ids = filtered.map((e) => e.id).toSet();
    return ids.isNotEmpty && selected.containsAll(ids);
  }

  void toggleSelectAll() {
    if (allSelected) {
      selected.clear();
    } else {
      selected.addAll(filtered.map((e) => e.id));
    }
  }

  void clearSelection() => selected.clear();

  List<ScanItem> get _selectedItems =>
      _repo.items.where((e) => selected.contains(e.id)).toList();

  Future<void> shareSelected() async {
    final list = _selectedItems;
    if (list.isEmpty) return;
    await Share.share(list.map((e) => e.raw).join('\n'));
  }

  Future<void> exportSelectedCsv() async {
    final list = _selectedItems;
    if (list.isEmpty) return;
    try {
      await CsvExport.share(list, name: 'qr_toolkit_selected');
    } catch (_) {
      Get.snackbar('Export failed', 'Could not create the file.');
    }
  }

  Future<void> collectionForSelected() async {
    final ids = selected.toList();
    if (ids.isEmpty) return;
    // The picker shows its own "Added to ..." message.
    final done = await CollectionPicker.showMany(ids);
    if (done) clearSelection();
  }

  // ---------------- delete (with Undo) ----------------

  Future<void> deleteSelected() async {
    final items = _selectedItems;
    if (items.isEmpty) return;
    final n = items.length;
    final ok = await Get.dialog<bool>(
          AlertDialog(
            title: Text('Delete $n scan${n > 1 ? 's' : ''}?'),
            content: const Text('You can undo this right after.'),
            actions: [
              TextButton(
                onPressed: () => Get.back(result: false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Get.back(result: true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok) return;
    clearSelection();
    await _remove(items);
  }

  /// Used by swipe-to-delete. The first repo call happens right away,
  /// which the Dismissible widget needs.
  Future<void> deleteOne(ScanItem item) => _remove([item]);

  Future<void> _remove(List<ScanItem> items) async {
    final copy = List<ScanItem>.of(items);
    try {
      for (final e in copy) {
        await _repo.delete(e.id);
      }
    } catch (_) {
      Get.snackbar('Error', 'Could not delete everything.');
      return;
    }
    final n = copy.length;
    Get.closeAllSnackbars();
    Get.snackbar(
      'Deleted',
      n == 1 ? 'Scan deleted' : '$n scans deleted',
      duration: const Duration(seconds: 5),
      mainButton: TextButton(
        onPressed: () async {
          Get.closeAllSnackbars();
          for (final e in copy.reversed) {
            await _repo.add(e);
          }
        },
        child: const Text('Undo'),
      ),
    );
  }

  Future<void> exportCsv() async {
    final list = filtered;
    if (list.isEmpty) {
      Get.snackbar('Nothing to export', 'No scans match the current view.');
      return;
    }
    try {
      await CsvExport.share(list, name: 'qr_toolkit_history');
    } catch (_) {
      Get.snackbar('Export failed', 'Could not create the file.');
    }
  }
}