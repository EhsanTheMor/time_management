import 'package:flutter_test/flutter_test.dart';
import 'package:time_manager/features/time_tracking/domain/tracker.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_reports.dart';

void main() {
  test('live totals split at local midnight and agree with stopped totals', () {
    final started = Tracker().start(DateTime(2026, 5, 14, 23, 55));
    final next = DateTime(2026, 5, 15, 0, 15);
    for (final state in [started, started.finish(next)]) {
      final reports = state.history(next);
      expect(state.today(next), const Duration(minutes: 15));
      expect(reports.map((day) => day.day), [
        DateTime(2026, 5, 15),
        DateTime(2026, 5, 14),
      ]);
      expect(reports.first.total, const Duration(minutes: 15));
      expect(reports.last.total, const Duration(minutes: 5));
    }
  });

  test('history combines saved and live intervals without merging duplicate task names', () {
    final now = DateTime(2026, 6, 2);
    const task = (name: 'Review', minutes: 0);
    final state = Tracker()
        .add(task, now)
        .add(task, now)
        .start(now)
        .toggleTimer(2, now.add(const Duration(seconds: 10)))
        .toggleTimer(1, now.add(const Duration(seconds: 25)));
    final end = now.add(const Duration(seconds: 30));
    final report = state.history(end).single;
    expect(report.total, const Duration(seconds: 30));
    expect(report.entries.length, 2);
    expect(state.taskTime(state.current, end), const Duration(seconds: 15));
    expect(state.today(end), report.total);
  });
}
