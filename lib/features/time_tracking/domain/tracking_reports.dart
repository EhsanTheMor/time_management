import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/time_interval.dart';
import 'package:time_manager/features/time_tracking/domain/tracker.dart';

final class DailyReport {
  DailyReport(this.day, Map<Task, Duration> entries)
    : entries = Map.unmodifiable(entries);

  final DateTime day;
  final Map<Task, Duration> entries;
  late final Duration total = entries.values.fold(
    Duration.zero,
    (a, b) => a + b,
  );
}

/// Reports include archived tasks. A running interval is projected, never saved here.
extension TrackingReports on Tracker {
  Duration today(DateTime now) {
    final day = localDay(now);
    final saved = items.fold(
      Duration.zero,
      (sum, t) => sum + (t.daily[day] ?? Duration.zero),
    );
    final start = startedAt;
    return saved +
        (start != null && start.isBefore(day)
            ? now.difference(day)
            : activeTime(now));
  }

  Duration taskTime(Task task, DateTime now) =>
      task.total + (task.id == selectedId ? activeTime(now) : Duration.zero);

  List<DailyReport> history(DateTime now) {
    final days = <DateTime, Map<Task, Duration>>{};
    void record(Task task, DateTime day, Duration duration) {
      final entries = days[day] ??= {};
      entries[task] = (entries[task] ?? Duration.zero) + duration;
    }

    for (final task in items) {
      task.daily.forEach((day, duration) => record(task, day, duration));
    }
    final start = startedAt;
    if (start != null) {
      splitByDay(
        start,
        now,
      ).forEach((day, duration) => record(current, day, duration));
    }
    final dates = days.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final day in dates) DailyReport(day, days[day]!)];
  }
}
