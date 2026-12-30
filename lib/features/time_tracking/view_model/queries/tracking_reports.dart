import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/time_interval.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/timer_status.dart';

final class GoalProgress {
  final GoalPeriod period;
  final int targetMinutes;
  final Duration tracked;

  bool get reached => tracked.inMinutes >= targetMinutes;
  double get fraction => reached
      ? 1
      : tracked.inMilliseconds /
            Duration(minutes: targetMinutes).inMilliseconds;

  const GoalProgress(this.period, this.targetMinutes, this.tracked);
}

final class DailyReport {
  final DateTime day;
  final Map<Task, Duration> entries;
  late final Duration total = entries.values.fold(
    Duration.zero,
    (a, b) => a + b,
  );

  DailyReport(this.day, Map<Task, Duration> entries)
    : entries = Map.unmodifiable(entries);
}

/// Compute saved totals once per snapshot. Clock ticks only change live time.
final class TrackingReports {
  final List<Task> tasks;
  final TimerStatus timer;
  final _daily = <DateTime, Map<Task, Duration>>{};
  final _totals = <int, Duration>{};

  late final Map<DateTime, Duration> daily = Map.unmodifiable({
    for (final day in _daily.entries)
      day.key: day.value.values.fold<Duration>(Duration.zero, (a, b) => a + b),
  });

  TrackingReports(TrackingState state)
    : tasks = state.tasks,
      timer = TimerStatus(state) {
    for (final task in tasks) {
      task.legacyDaily.forEach((day, time) => _record(task, day, time));
      for (final session in task.sessions) {
        splitByDay(
          session.start,
          session.end,
        ).forEach((day, time) => _record(task, day, time));
      }
    }
  }

  void _record(Task task, DateTime day, Duration time) {
    final entries = _daily[day] ??= {};
    entries[task] = (entries[task] ?? Duration.zero) + time;
    _totals[task.id] = (_totals[task.id] ?? Duration.zero) + time;
  }

  Duration today(DateTime now) {
    final day = localDay(now);
    return (daily[day] ?? Duration.zero) + _activeSince(day, now);
  }

  Duration _activeSince(DateTime first, DateTime now) {
    final start = timer.startedAt;
    final end = timer.activeUntil(now);
    if (!end.isAfter(first)) return Duration.zero;
    return start != null && start.isBefore(first)
        ? end.difference(first)
        : timer.activeTime(now);
  }

  List<GoalProgress> goalProgress(int taskId, DateTime now) {
    final task = tasks[taskId];
    final progress = <GoalProgress>[];
    for (final period in GoalPeriod.values) {
      final target = task.goals[period];
      if (target == null) continue;
      final first = switch (period) {
        GoalPeriod.daily => localDay(now),
        GoalPeriod.weekly => startOfWeek(now),
        GoalPeriod.monthly => DateTime(now.year, now.month),
      };
      var tracked = timer.isRunning(taskId)
          ? _activeSince(first, now)
          : Duration.zero;
      for (
        var day = first;
        !day.isAfter(now);
        day = DateTime(day.year, day.month, day.day + 1)
      ) {
        tracked += _daily[day]?[task] ?? Duration.zero;
      }
      progress.add(GoalProgress(period, target, tracked));
    }
    return progress;
  }

  Duration taskTime(int taskId, DateTime now) {
    final saved = _totals[taskId] ?? Duration.zero;
    return saved +
        (timer.isRunning(taskId) ? timer.activeTime(now) : Duration.zero);
  }

  List<DailyReport> history(DateTime now) {
    final days = {
      for (final entry in _daily.entries) entry.key: {...entry.value},
    };
    final start = timer.startedAt;
    if (start != null) {
      splitByDay(start, timer.activeUntil(now)).forEach((day, duration) {
        final entries = days[day] ??= {};
        entries[timer.current] =
            (entries[timer.current] ?? Duration.zero) + duration;
      });
    }
    final dates = days.keys.toList()..sort((a, b) => b.compareTo(a));
    return [for (final day in dates) DailyReport(day, days[day]!)];
  }
}
