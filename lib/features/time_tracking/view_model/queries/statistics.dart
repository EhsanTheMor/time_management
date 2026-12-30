import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/time_interval.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/tracking_reports.dart';

enum Period { week, month }

/// The record list uses one row per interval, while charts use calendar days.
final class TimeRecord {
  final Task task;
  final DateTime date;
  final Duration duration;
  final DateTime? end;
  final bool running;

  bool get isDailyTotal => end == null && !running;

  const TimeRecord({
    required this.task,
    required this.date,
    required this.duration,
    this.end,
    this.running = false,
  });
}

typedef DayValue = ({DateTime day, Duration time});

final class PeriodReport {
  final List<DayValue> days;

  Duration get total =>
      days.fold(Duration.zero, (sum, item) => sum + item.time);
  Duration get peak => days.fold(
    Duration.zero,
    (max, item) => item.time > max ? item.time : max,
  );

  const PeriodReport(this.days);
}

/// Built once per snapshot. Ticks only project the active interval.
final class Statistics {
  final TrackingReports reports;
  late final List<TimeRecord> records;

  Statistics(this.reports) {
    final rows = <TimeRecord>[];
    for (final task in reports.tasks) {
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
            duration: session.end.difference(session.start),
          ),
        );
      }
    }
    rows.sort((a, b) => b.date.compareTo(a.date));
    records = List.unmodifiable(rows);
  }

  TimeRecord? current(DateTime now) {
    final start = reports.timer.startedAt;
    if (start == null) return null;
    return TimeRecord(
      task: reports.timer.current,
      date: start,
      duration: reports.timer.activeTime(now),
      running: true,
    );
  }

  /// Offset zero is the current local calendar period. Weeks begin on Monday.
  PeriodReport report(Period period, DateTime now, {int offset = 0}) {
    final week = period == Period.week;
    final first = week
        ? startOfWeek(now, offset: offset)
        : DateTime(now.year, now.month + offset);
    final end = week
        ? DateTime(first.year, first.month, first.day + 7)
        : DateTime(first.year, first.month + 1);
    final active = reports.timer.startedAt;
    final until = reports.timer.activeUntil(now);
    final live = active == null
        ? const <DateTime, Duration>{}
        : splitByDay(
            active.isBefore(first) ? first : active,
            until.isAfter(end) ? end : until,
          );
    final days = <DayValue>[];
    for (
      var day = first;
      day.isBefore(end);
      day = DateTime(day.year, day.month, day.day + 1)
    ) {
      days.add((
        day: day,
        time:
            (reports.daily[day] ?? Duration.zero) +
            (live[day] ?? Duration.zero),
      ));
    }
    return PeriodReport(List.unmodifiable(days));
  }
}
