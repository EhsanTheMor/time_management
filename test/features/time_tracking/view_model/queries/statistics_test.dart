import 'package:flutter_test/flutter_test.dart';
import 'package:time_manager/features/time_tracking/domain/session.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/statistics.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/tracking_reports.dart';

void main() {
  test('each stop makes one record, newest first, even after task removal', () {
    final start = DateTime(2026, 6, 10, 9);
    final second = DateTime(2026, 6, 10, 12);
    final end = second.add(const Duration(minutes: 11));
    final state = TrackingState(
      tasks: [
        ...TrackingState.initial().tasks,
        Task(
          id: 1,
          name: 'Study',
          minutes: 30,
          archived: true,
          sessions: [
            Session(start, start.add(const Duration(minutes: 9))),
            Session(second, end),
          ],
        ),
      ],
    );
    final stats = Statistics(TrackingReports(state));
    expect(stats.current(end), isNull);
    expect(stats.records.map((r) => r.date), [second, start]);
    expect(stats.records.first.end, end);
    expect(stats.records.first.duration, const Duration(minutes: 11));
    expect(stats.report(Period.week, end).total, const Duration(minutes: 20));
    expect(stats.report(Period.month, end).total, const Duration(minutes: 20));
  });

  test('a session crossing Sunday and month end appears once and splits on both charts', () {
    final start = DateTime(2026, 5, 31, 23, 50);
    final end = DateTime(2026, 6, 1, 0, 20);
    final general = TrackingState.initial().tasks.first;
    for (final state in [
      TrackingState(tasks: [general], startedAt: start),
      TrackingState(
        tasks: [
          general.copyWith(sessions: [Session(start, end)]),
        ],
      ),
    ]) {
      final stats = Statistics(TrackingReports(state));
      for (final period in Period.values) {
        final previous = stats.report(period, end, offset: -1);
        final current = stats.report(period, end);
        expect(previous.total, const Duration(minutes: 10));
        expect(previous.days.last.time, const Duration(minutes: 10));
        expect(current.total, const Duration(minutes: 20));
        expect(current.days.first.time, const Duration(minutes: 20));
        expect(current.days.first.day, DateTime(2026, 6, 1));
      }
      if (state.startedAt != null) {
        expect(stats.current(end)!.duration, const Duration(minutes: 30));
        expect(stats.records, isEmpty);
      } else {
        expect(stats.current(end), isNull);
        expect(stats.records.single.duration, const Duration(minutes: 30));
      }
    }
  });

  test('periods cover leap days and year rollover', () {
    final stats = Statistics(TrackingReports(TrackingState.initial()));
    final yearEnd = stats.report(Period.week, DateTime(2026, 12, 30));
    expect(yearEnd.days.first.day, DateTime(2026, 12, 28));
    expect(yearEnd.days.last.day, DateTime(2027, 1, 3));
    expect(
      stats.report(Period.month, DateTime(2024, 3, 1), offset: -1).days.length,
      29,
    );
    expect(
      stats.report(Period.month, DateTime(2026, 3, 1), offset: -1).days.length,
      28,
    );
    expect(
      stats
          .report(Period.month, DateTime(2027, 1, 1), offset: -1)
          .days
          .first
          .day,
      DateTime(2026, 12),
    );
    expect(yearEnd.total, Duration.zero);
  });

  test('old totals and newly timed sessions count once each', () {
    final start = DateTime(2026, 5, 1, 9);
    final end = start.add(const Duration(minutes: 15));
    final state = TrackingState(
      tasks: [
        Task(
          id: 0,
          name: 'General focus',
          sessions: [Session(start, end)],
          legacyDaily: {DateTime(2026, 5): const Duration(minutes: 5)},
        ),
      ],
    );
    final stats = Statistics(TrackingReports(state));
    expect(stats.records.length, 2);
    expect(stats.records.last.isDailyTotal, isTrue);
    expect(stats.records.first.isDailyTotal, isFalse);
    expect(stats.report(Period.month, end).total, const Duration(minutes: 20));
  });
}
