import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/time_interval.dart';
import 'package:time_manager/features/time_tracking/domain/tracker.dart';

enum Period { week, month }

/// The record list uses one row per interval, while charts use calendar days.
final class TimeRecord {
  const TimeRecord({
    required this.task,
    required this.date,
    required this.duration,
    this.end,
    this.running = false,
  });

  final Task task;
  final DateTime date;
  final Duration duration;
  final DateTime? end;
  final bool running;
  bool get isDailyTotal => end == null && !running;
}

typedef DayValue = ({DateTime day, Duration time});

final class PeriodReport {
  const PeriodReport(this.days);
  final List<DayValue> days;

  Duration get total =>
      days.fold(Duration.zero, (sum, item) => sum + item.time);
  Duration get peak => days.fold(
    Duration.zero,
    (max, item) => item.time > max ? item.time : max,
  );
}

/// Built once per tracker snapshot. Ticks only project the active interval.
final class Statistics {
  Statistics(this.tracker) {
    final rows = <TimeRecord>[];
    for (final task in tracker.items) {
      for (final entry in task.daily.entries) {
        _daily[entry.key] = (_daily[entry.key] ?? Duration.zero) + entry.value;
      }
      for (final entry in task.legacyDaily.entries) {
        rows.add(
          TimeRecord(task: task, date: entry.key, duration: entry.value),
        );
      }
      for (final session in task.sessions) {
        rows.add(
          TimeRecord(
            task: task,
            date: session.start,
            end: session.end,
            duration: session.duration,
          ),
        );
      }
    }
    rows.sort((a, b) => b.date.compareTo(a.date));
    records = List.unmodifiable(rows);
  }

  final Tracker tracker;
  late final List<TimeRecord> records;
  final _daily = <DateTime, Duration>{};

  TimeRecord? current(DateTime now) {
    final start = tracker.startedAt;
    if (start == null) return null;
    return TimeRecord(
      task: tracker.current,
      date: start,
      duration: tracker.activeTime(now),
      running: true,
    );
  }

  /// Offset zero is the current local calendar period. Weeks begin on Monday.
  PeriodReport report(Period period, DateTime now, {int offset = 0}) {
    final week = period == Period.week;
    final first = week
        ? DateTime(now.year, now.month, now.day - now.weekday + 1 + 7 * offset)
        : DateTime(now.year, now.month + offset);
    final end = week
        ? DateTime(first.year, first.month, first.day + 7)
        : DateTime(first.year, first.month + 1);
    final active = tracker.startedAt;
    final live = active == null
        ? const <DateTime, Duration>{}
        : splitByDay(
            active.isBefore(first) ? first : active,
            now.isAfter(end) ? end : now,
          );
    final days = <DayValue>[];
    for (
      var day = first;
      day.isBefore(end);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      days.add((
        day: day,
        time: (_daily[day] ?? Duration.zero) + (live[day] ?? Duration.zero),
      ));
    }
    return PeriodReport(List.unmodifiable(days));
  }
}
