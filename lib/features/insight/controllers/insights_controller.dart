import 'package:get/get.dart';
import '../../../core/services/day_clock.dart';
import '../../../data/models/scan_item.dart';
import '../../../data/models/scan_type.dart';
import '../../../data/repositories/scan_repository.dart';

/// Every value is computed from the real scan history (vault excluded),
/// so the screen updates live when scans change.
class InsightsController extends GetxController {
  final _repo = Get.find<ScanRepository>();

  static const periods = [7, 30, 90];
  static const typeLabels = {
    ScanType.url: 'Links',
    ScanType.product: 'Products',
    ScanType.wifi: 'Wi-Fi',
  };
  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  final days = 30.obs;

  /// Bar currently tapped in the bar chart (null = none).
  final selectedBar = RxnInt();

  void setDays(int d) {
    if (d == days.value) return;
    selectedBar.value = null;
    days.value = d;
  }

  void selectBar(int i) =>
      selectedBar.value = selectedBar.value == i ? null : i;

  DateTime _day(DateTime d) {
    final l = d.toLocal();
    return DateTime(l.year, l.month, l.day);
  }

  int _diffDays(DateTime from) =>
      DayClock.daysBetween(_day(from), DayClock.instance.today);

  List<ScanItem> get _all => _repo.items.where((e) => !e.inVault).toList();

  List<ScanItem> get scans => _all.where((e) {
        final d = _diffDays(e.createdAt);
        return d >= 0 && d < days.value;
      }).toList();

  /// The same-length period right before the selected one.
  List<ScanItem> get _previous => _all.where((e) {
        final d = _diffDays(e.createdAt);
        return d >= days.value && d < days.value * 2;
      }).toList();

  int get total => scans.length;
  int get previousTotal => _previous.length;

  /// Change vs the previous period in %, or null if there is nothing to
  /// compare with.
  int? get trendPercent {
    final prev = previousTotal;
    if (prev == 0) return null;
    return ((total - prev) * 100 / prev).round();
  }

  double get avgPerDay => days.value == 0 ? 0 : total / days.value;

  /// Types with at least one scan, biggest first.
  List<(ScanType, int)> get typeParts {
    final map = <ScanType, int>{};
    for (final s in scans) {
      map[s.type] = (map[s.type] ?? 0) + 1;
    }
    final list = map.entries.map((e) => (e.key, e.value)).toList();
    list.sort((a, b) => b.$2.compareTo(a.$2));
    return list;
  }

  /// Up to 30 days: one bar per day. 90 days: one bar per week.
  bool get weekly => days.value > 30;

  List<int> get buckets {
    final n = days.value;
    final count = weekly ? (n / 7).ceil() : n;
    final counts = List<int>.filled(count, 0);
    for (final s in scans) {
      final diff = _diffDays(s.createdAt);
      final idx = weekly ? count - 1 - (diff ~/ 7) : count - 1 - diff;
      if (idx >= 0 && idx < count) counts[idx]++;
    }
    return counts;
  }

  /// Label for the bar at [index], shown when a bar is tapped.
  String bucketLabel(int index) {
    final today = DayClock.instance.today;
    String fmt(DateTime d) => '${d.day} ${_months[d.month - 1]}';
    if (!weekly) {
      final d = DateTime(
          today.year, today.month, today.day - (days.value - 1 - index));
      return fmt(d);
    }
    final count = (days.value / 7).ceil();
    final end = DateTime(
        today.year, today.month, today.day - (count - 1 - index) * 7);
    final start = DateTime(end.year, end.month, end.day - 6);
    return '${fmt(start)} - ${fmt(end)}';
  }

  /// Weekday initial for the bar at [index] (used for the 7 day view).
  String dayInitial(int index) {
    final today = DayClock.instance.today;
    final d = DateTime(today.year, today.month, today.day - (6 - index));
    return const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][d.weekday - 1];
  }

  /// Consecutive days with a scan. Still counts from yesterday if nothing
  /// was scanned today yet.
  int get streak {
    final set = _all.map((s) => _day(s.createdAt)).toSet();
    var cursor = DayClock.instance.today;
    if (!set.contains(cursor)) {
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    var count = 0;
    while (set.contains(cursor)) {
      count++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return count;
  }

  /// Most scanned website in the period (link titles are the domain).
  /// FIX: "www.Site.com" and "site.com" are now counted as the same domain.
  String? get topDomain {
    final map = <String, int>{};
    for (final s in scans) {
      if (s.type != ScanType.url) continue;
      var key = s.title.trim().toLowerCase();
      if (key.startsWith('www.')) key = key.substring(4);
      if (key.isEmpty) continue;
      map[key] = (map[key] ?? 0) + 1;
    }
    if (map.isEmpty) return null;
    return map.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  /// Weekday with the most scans in the period.
  (String, int)? get busiestDay {
    final list = scans;
    if (list.isEmpty) return null;
    final counts = List<int>.filled(7, 0);
    for (final s in list) {
      counts[s.createdAt.toLocal().weekday - 1]++;
    }
    var best = 0;
    for (var i = 1; i < 7; i++) {
      if (counts[i] > counts[best]) best = i;
    }
    return (_weekdays[best], counts[best]);
  }

  // ---------- Link Shield stats ----------

  List<ScanItem> get _checkedLinks => scans
      .where((s) => s.type == ScanType.url && s.shield != null)
      .toList();

  int get shieldChecked => _checkedLinks.length;
  int get shieldSafe => _checkedLinks.where((s) => s.shield! >= 80).length;
  int get shieldRisky => _checkedLinks.where((s) => s.shield! < 50).length;
  int get shieldCaution =>
      _checkedLinks.where((s) => s.shield! >= 50 && s.shield! < 80).length;

  /// Share of checked links that are Safe (score 80+), or null if no link
  /// in this period has been checked yet.
  int? get safeLinkPercent {
    final n = shieldChecked;
    if (n == 0) return null;
    return (shieldSafe * 100 / n).round();
  }

  /// One line for the Safe links card.
  String get shieldSummary {
    if (shieldChecked == 0) return 'No links checked in this period yet';
    final n = shieldChecked;
    return '$n link${n == 1 ? '' : 's'} checked';
  }
}