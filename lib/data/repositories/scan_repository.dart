import 'dart:convert';
import 'package:get/get.dart';
import 'package:qr_toolkit/core/services/link_shield_service.dart';
import 'package:qr_toolkit/core/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/scan_item.dart';
import '../models/scan_type.dart';
import 'collection_repository.dart';

/// Single source of truth for scan history. Newest item is first.
/// UI listens to [items] through Obx, so every change shows up instantly.
class ScanRepository extends GetxService {
  static const _key = 'scan_history_v1';
  static const _maxItems = 500;

  final items = <ScanItem>[].obs;
  late final SharedPreferences _prefs;

  Future<ScanRepository> init() async {
    _prefs = await SharedPreferences.getInstance();
    final saved = _prefs.getStringList(_key) ?? const <String>[];
    final parsed = <ScanItem>[];
    for (final s in saved) {
      try {
        parsed.add(ScanItem.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {
        // Skip corrupted entries instead of crashing the app.
      }
    }
    items.assignAll(parsed);
    return this;
  }

  /// Puts Wi-Fi, product and event scans into their starter folder.
  /// Skipped when the switch is off, when the scan already has a folder,
  /// or when the user deleted that folder (it is never re-created).
  ScanItem _autoFile(ScanItem item) {
    if (item.collectionId != null) return item;
    if (!Get.isRegistered<SettingsService>() ||
        !Get.find<SettingsService>().autoOrganize.value) {
      return item;
    }
    if (!Get.isRegistered<CollectionRepository>()) return item;

    const folderFor = {
      ScanType.wifi: 'wifi',
      ScanType.product: 'shopping',
      ScanType.event: 'events',
    };
    final id = folderFor[item.type];
    if (id == null) return item;
    final exists = Get.find<CollectionRepository>().items.any((c) => c.id == id);
    return exists ? item.copyWith(collectionId: id) : item;
  }

  Future<void> add(ScanItem input) async {
    final item = _autoFile(input);
    items.insert(0, item);
    if (items.length > _maxItems) {
      items.removeRange(_maxItems, items.length);
    }
    await _persist();

    // Score new links in the background so History can show Safe / Risky.
    if (item.type == ScanType.url && item.shield == null) {
      _scoreLink(item);
    }
  }

  Future<void> _scoreLink(ScanItem item) async {
    try {
      final report = await LinkShieldService().analyze(item.raw);
      // Use the latest saved copy, the user may have added a note meanwhile.
      final cur = items.firstWhereOrNull((e) => e.id == item.id);
      if (cur == null) return; // deleted in the meantime
      await update(cur.copyWith(shield: report.score));
    } catch (_) {
      // No score is fine, the badge simply stays hidden.
    }
  }

  /// Replaces the item with the same id (note edit, vault move...).
  Future<void> update(ScanItem item) async {
    final i = items.indexWhere((e) => e.id == item.id);
    if (i == -1) return;
    items[i] = item;
    await _persist();
  }

  Future<void> delete(String id) async {
    items.removeWhere((e) => e.id == id);
    await _persist();
  }

  /// Deletes scans older than [days]. 0 or less means keep everything.
  Future<void> purgeOlderThan(int days) async {
    if (days <= 0) return;
    final cutoff = DateTime.now().subtract(Duration(days: days));
    final before = items.length;
    // Vault scans are never auto-deleted.
    items.removeWhere((e) => !e.inVault && e.createdAt.isBefore(cutoff));
    if (items.length != before) await _persist();
  }

  /// Removes the collection link from every scan of a deleted collection.
  Future<void> clearCollection(String collectionId) async {
    var changed = false;
    for (var i = 0; i < items.length; i++) {
      if (items[i].collectionId == collectionId) {
        items[i] = items[i].copyWith(clearCollection: true);
        changed = true;
      }
    }
    if (changed) await _persist();
  }
 
 /// Adds scans that are not in the list yet (matched by id).
/// Returns how many were added.
Future<int> mergeAll(List<ScanItem> incoming) async {
  final known = items.map((e) => e.id).toSet();
  final fresh = incoming.where((e) => known.add(e.id)).toList();
  if (fresh.isEmpty) return 0;

  items.addAll(fresh);
  items.sort((a, b) => b.createdAt.compareTo(a.createdAt)); // newest first
  if (items.length > _maxItems) items.removeRange(_maxItems, items.length);
  await _persist();
  return fresh.length;
}
  Future<void> clear() async {
    items.clear();
    await _persist();
  }

  Future<void> _persist() => _prefs.setStringList(
        _key,
        items.map((e) => jsonEncode(e.toJson())).toList(),
      );
}