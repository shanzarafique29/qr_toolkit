import 'dart:convert';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/scan_collection.dart';
import '../models/scan_item.dart';
import 'scan_repository.dart';

/// Stores the user's collections (folders for scans).
class CollectionRepository extends GetxService {
  static const _key = 'collections_v1';

  final items = <ScanCollection>[].obs;
  late final SharedPreferences _prefs;

  // Starter folders, created only the very first time.
  static const _defaults = [
    ScanCollection(id: 'work', name: 'Work', colorIndex: 0, iconIndex: 0),
    ScanCollection(id: 'shopping', name: 'Shopping', colorIndex: 2, iconIndex: 1),
    ScanCollection(id: 'wifi', name: 'Wi-Fi', colorIndex: 1, iconIndex: 2),
    ScanCollection(id: 'events', name: 'Events', colorIndex: 4, iconIndex: 3),
  ];

  Future<CollectionRepository> init() async {
    _prefs = await SharedPreferences.getInstance();
    final saved = _prefs.getStringList(_key);

    if (saved == null) {
      items.assignAll(_defaults);
      await _persist();
      return this;
    }

    final parsed = <ScanCollection>[];
    for (final s in saved) {
      try {
        parsed.add(
            ScanCollection.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {
        // Skip corrupted entries instead of crashing the app.
      }
    }
    items.assignAll(parsed);
    return this;
  }

  /// Scans in a collection (vault scans stay hidden).
  List<ScanItem> itemsOf(String id) => Get.find<ScanRepository>()
      .items
      .where((e) => e.collectionId == id && !e.inVault)
      .toList();

  int countOf(String id) => itemsOf(id).length;

  Future<void> add(ScanCollection c) async {
    items.add(c);
    await _persist();
  }

  Future<void> update(ScanCollection c) async {
    final i = items.indexWhere((e) => e.id == c.id);
    if (i == -1) return;
    items[i] = c;
    await _persist();
  }

  /// Deletes the folder. Its scans stay in History.
  Future<void> delete(String id) async {
    items.removeWhere((e) => e.id == id);
    await Get.find<ScanRepository>().clearCollection(id);
    await _persist();
  }
  
  /// Adds collections that are not in the list yet (matched by id).
Future<int> mergeAll(List<ScanCollection> incoming) async {
  final known = items.map((e) => e.id).toSet();
  final fresh = incoming.where((e) => known.add(e.id)).toList();
  if (fresh.isEmpty) return 0;
  items.addAll(fresh);
  await _persist();
  return fresh.length;
}
  Future<void> _persist() => _prefs.setStringList(
        _key,
        items.map((e) => jsonEncode(e.toJson())).toList(),
      );
}