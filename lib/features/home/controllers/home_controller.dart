import 'package:get/get.dart';
import '../../../core/services/day_clock.dart';
import '../../../data/models/scan_item.dart';
import '../../../data/repositories/scan_repository.dart';

/// Last 7 days of activity, computed once per read.
class WeeklyStats {
  const WeeklyStats(this.counts, this.labels);
  final List<int> counts; // oldest first, today last
  final List<String> labels; // M T W T F S S

  int get total => counts.fold(0, (a, b) => a + b);
  int get peak => counts.reduce((a, b) => a > b ? a : b);

  /// Bar heights between 0.08 and 1.
  List<double> get bars =>
      counts.map((c) => peak == 0 || c == 0 ? 0.08 : c / peak).toList();
}

class HomeController extends GetxController {
  final _repo = Get.find<ScanRepository>();
  final _clock = DayClock.instance;

  static const _weekdayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  String get greeting {
    final h = _clock.now.value.hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Iterable<ScanItem> get _active => _repo.items.where((e) => !e.inVault);

  DateTime get _today {
    final t = _clock.today;
    return DateTime(t.year, t.month, t.day);
  }

  List<ScanItem> get recent => _active.take(3).toList();

  WeeklyStats get weekly {
    final today = _today;
    final counts = List<int>.filled(7, 0);
    for (final s in _active) {
      final diff = DayClock.daysBetween(s.createdAt, today);
      if (diff >= 0 && diff < 7) counts[6 - diff]++;
    }
    final labels = List<String>.generate(7, (i) {
      final d = DateTime(today.year, today.month, today.day - (6 - i));
      return _weekdayLetters[d.weekday - 1];
    });
    return WeeklyStats(counts, labels);
  }

  /// Consecutive days with at least one scan. Today not scanned yet?
  /// The streak still counts from yesterday.
  int get streak {
    final days = _active
        .map((s) =>
            DateTime(s.createdAt.year, s.createdAt.month, s.createdAt.day))
        .toSet();
    var cursor = _today;
    if (!days.contains(cursor)) {
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    var count = 0;
    while (days.contains(cursor)) {
      count++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return count;
  }
}