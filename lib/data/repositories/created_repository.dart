import 'dart:convert';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/created_code.dart';

/// Stores the QR codes the user created. Newest first.
class CreatedRepository extends GetxService {
  static const _key = 'created_codes_v1';
  static const _maxItems = 30;

  final items = <CreatedCode>[].obs;
  late final SharedPreferences _prefs;

  Future<CreatedRepository> init() async {
    _prefs = await SharedPreferences.getInstance();
    final saved = _prefs.getStringList(_key) ?? const <String>[];
    final parsed = <CreatedCode>[];
    for (final s in saved) {
      try {
        parsed.add(CreatedCode.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {
        // Skip corrupted entries instead of crashing the app.
      }
    }
    items.assignAll(parsed);
    return this;
  }

  Future<void> add(CreatedCode item) async {
    items.insert(0, item);
    if (items.length > _maxItems) items.removeRange(_maxItems, items.length);
    await _persist();
  }

  Future<void> update(CreatedCode item) async {
    final i = items.indexWhere((e) => e.id == item.id);
    if (i == -1) return;
    items[i] = item;
    await _persist();
  }

  Future<void> delete(String id) async {
    items.removeWhere((e) => e.id == id);
    await _persist();
  }

  /// Adds created codes that are not in the list yet (matched by id).
Future<int> mergeAll(List<CreatedCode> incoming) async {
  final known = items.map((e) => e.id).toSet();
  final fresh = incoming.where((e) => known.add(e.id)).toList();
  if (fresh.isEmpty) return 0;
  items.addAll(fresh);
  items.sort((a, b) => b.createdAt.compareTo(a.createdAt)); // newest first
  await _persist();
  return fresh.length;
}
  Future<void> _persist() => _prefs.setStringList(
        _key,
        items.map((e) => jsonEncode(e.toJson())).toList(),
      );
}