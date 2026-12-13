import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// A live clock for "today" based features (streak, weekly chart, greeting).
///
/// [now] changes when the hour or the day changes, and again when the app
/// comes back from the background. Anything read inside Obx refreshes by
/// itself at midnight, even if the app was left open overnight.
class DayClock extends GetxService with WidgetsBindingObserver {
  static DayClock get instance => Get.isRegistered<DayClock>()
      ? Get.find<DayClock>()
      : Get.put(DayClock(), permanent: true);

  final now = DateTime.now().obs;
  Timer? _timer;

  /// Today at 00:00 (local time).
  DateTime get today {
    final n = now.value;
    return DateTime(n.year, n.month, n.day);
  }

  /// Calendar days from [from] to [to] (DST safe).
  static int daysBetween(DateTime from, DateTime to) {
    final a = DateTime.utc(from.year, from.month, from.day);
    final b = DateTime.utc(to.year, to.month, to.day);
    return b.difference(a).inDays;
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _tick());
  }

  void _tick() {
    final n = DateTime.now();
    final o = now.value;
    if (n.year != o.year ||
        n.month != o.month ||
        n.day != o.day ||
        n.hour != o.hour) {
      now.value = n;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _tick();
  }

  @override
  void onClose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}