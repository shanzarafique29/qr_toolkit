import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../data/models/code_type.dart';

class CreateController extends GetxController {
  final query = ''.obs;
  final searchCtrl = TextEditingController();

  void setQuery(String v) => query.value = v;

  void clearSearch() {
    searchCtrl.clear();
    query.value = '';
  }

  /// Types that match the search text (by label or by name).
  List<CodeType> get types {
    final q = query.value.trim().toLowerCase();
    if (q.isEmpty) return CodeType.values;
    return CodeType.values
        .where((t) =>
            t.label.toLowerCase().contains(q) ||
            t.name.toLowerCase().contains(q))
        .toList();
  }

  @override
  void onClose() {
    searchCtrl.dispose();
    super.onClose();
  }
}