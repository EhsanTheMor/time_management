import 'package:flutter_test/flutter_test.dart';
import 'package:time_manager/features/time_tracking/domain/session.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/tracking_reports.dart';

void main() {
  test('goal progress counts only this task in each local calendar period', () {
    final now = DateTime(2026, 5, 14, 12);
    final task = Task(
      id: 1,
      name: 'Read',
      goals: const {
        GoalPeriod.daily: 10,
        GoalPeriod.weekly: 70,
        GoalPeriod.monthly: 130,
      },
      legacyDaily: {
        DateTime(2026, 4, 30): const Duration(hours: 1),
        DateTime(2026, 5, 10): const Duration(minutes: 30),
        DateTime(2026, 5, 11): const Duration(minutes: 10),
      },
      sessions: [
        Session(DateTime(2026, 5, 13, 23, 50), DateTime(2026, 5, 14, 0, 10)),
      ],
    );
    final reports = TrackingReports(
      TrackingState(
        tasks: [
          Task(
            id: 0,
            name: 'General focus',
            legacyDaily: {DateTime(2026, 5, 14): const Duration(hours: 3)},
          ),
          task,
        ],
        selectedId: 1,
        startedAt: now.subtract(const Duration(minutes: 5)),
      ),
    );
    final goals = reports.goalProgress(1, now);
    expect(goals.map((g) => g.period), GoalPeriod.values);
    expect(goals.map((g) => g.tracked.inMinutes), [15, 35, 65]);
    expect(goals.map((g) => g.fraction), [1, 0.5, 0.5]);
    expect(goals.first.reached, isTrue);
    expect(reports.goalProgress(0, now), isEmpty);
  });

  test('goals reset at midnight even when a session keeps running', () {
    final start = DateTime(2026, 5, 31, 23, 55);
    final monday = DateTime(2026, 6, 1, 0, 2);
    final task = Task(
      id: 1,
      name: 'Read',
      goals: const {
        GoalPeriod.daily: 10,
        GoalPeriod.weekly: 50,
        GoalPeriod.monthly: 200,
      },
    );
    for (final state in [
      TrackingState(
        tasks: [...TrackingState.initial().tasks, task],
        selectedId: 1,
        startedAt: start,
      ),
      TrackingState(
        tasks: [
          ...TrackingState.initial().tasks,
          task.copyWith(sessions: [Session(start, monday)]),
        ],
      ),
    ]) {
      final goals = TrackingReports(state).goalProgress(1, monday);
      expect(goals.map((g) => g.tracked.inMinutes), [2, 2, 2]);
    }
  });

  test('live totals split at local midnight and agree with stopped totals', () {
    final start = DateTime(2026, 5, 14, 23, 55);
    final next = DateTime(2026, 5, 15, 0, 15);
    final general = TrackingState.initial().tasks.first;
    for (final state in [
      TrackingState(tasks: [general], startedAt: start),
      TrackingState(
        tasks: [
          general.copyWith(sessions: [Session(start, next)]),
        ],
      ),
    ]) {
      final reports = TrackingReports(state);
      final history = reports.history(next);
      expect(reports.today(next), const Duration(minutes: 15));
      expect(history.map((day) => day.day), [
        DateTime(2026, 5, 15),
        DateTime(2026, 5, 14),
      ]);
      expect(history.first.total, const Duration(minutes: 15));
      expect(history.last.total, const Duration(minutes: 5));
    }
  });

  test('history combines saved and live intervals without merging duplicate task names', () {
    final now = DateTime(2026, 6, 2);
    final switchAt = now.add(const Duration(seconds: 10));
    final resumed = now.add(const Duration(seconds: 25));
    final state = TrackingState(
      tasks: [
        ...TrackingState.initial().tasks,
        Task(id: 1, name: 'Review', sessions: [Session(now, switchAt)]),
        Task(id: 2, name: 'Review', sessions: [Session(switchAt, resumed)]),
      ],
      selectedId: 1,
      startedAt: resumed,
    );
    final reports = TrackingReports(state);
    final end = now.add(const Duration(seconds: 30));
    final report = reports.history(end).single;
    expect(report.total, const Duration(seconds: 30));
    expect(report.entries.length, 2);
    expect(
      reports.taskTime(reports.timer.current.id, end),
      const Duration(seconds: 15),
    );
    expect(reports.today(end), report.total);
  });
}
