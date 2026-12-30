import 'package:flutter_test/flutter_test.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';
import 'package:time_manager/features/time_tracking/view_model/commands/task_commands.dart';
import 'package:time_manager/features/time_tracking/view_model/commands/timer_commands.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/task_queries.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/timer_status.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/tracking_reports.dart';

void main() {
  final start = DateTime(2026, 5, 14, 12);
  const reading = TaskDetails(name: 'Reading', minutes: 25);
  final initial = TrackingState.initial();

  test('pause, resume and finish only count active time', () {
    final active = const StartTimer().apply(initial, start);
    final paused = const PauseTimer().apply(
      active,
      start.add(const Duration(seconds: 15)),
    );
    expect(
      TimerStatus(paused).elapsed(start.add(const Duration(minutes: 1))),
      const Duration(seconds: 15),
    );
    final resumed = const StartTimer().apply(
      paused,
      start.add(const Duration(minutes: 2)),
    );
    final finished = const FinishTimer().apply(
      resumed,
      start.add(const Duration(minutes: 2, seconds: 5)),
    );
    expect(TrackingReports(finished).today(start), const Duration(seconds: 20));
    expect(TimerStatus(finished).elapsed(start), Duration.zero);
    expect(TimerStatus(finished).running, isFalse);
  });

  test('switching and completing a task commit each interval exactly once', () {
    final middle = start.add(const Duration(minutes: 4));
    final end = middle.add(const Duration(minutes: 25));
    final first = const AddTask(TaskDetails(name: 'Email'))
        .apply(initial, start);
    final both = const AddTask(reading).apply(first, start);
    final active = const StartTimer().apply(both, start);
    final switched = const ToggleTimer(2).apply(active, middle);
    final state = const ToggleCompletion(2).apply(switched, end);
    final reports = TrackingReports(state);
    expect(reports.taskTime(1, end), const Duration(minutes: 4));
    expect(reports.taskTime(2, end), const Duration(minutes: 25));
    expect(reports.timer.running, isFalse);
    expect(state.tasks[2].done, isTrue);
    expect(state.selectedId, 0);
    final archived = const DeleteTask(1).apply(state, end);
    expect(const ListTasks().read(archived).single.id, 2);
    final archivedReports = TrackingReports(archived);
    expect(archivedReports.today(end), const Duration(minutes: 29));
    expect(
      archivedReports.history(end).single.entries[archived.tasks[1]],
      const Duration(minutes: 4),
    );
    final restored = const RestoreTask(1).apply(archived, end);
    expect(const ListTasks().read(restored).first.id, 1);
    expect(
      TrackingReports(restored).taskTime(1, end),
      const Duration(minutes: 4),
    );
  });

  test('deleting a running task preserves its time and leaves earlier snapshots intact', () {
    final added = const AddTask(reading).apply(initial, start);
    final active = const StartTimer().apply(added, start);
    final end = start.add(const Duration(seconds: 45));
    final archived = const DeleteTask(1).apply(active, end);
    expect(TimerStatus(active).running, isTrue);
    expect(active.tasks[1].sessions, isEmpty);
    expect(TimerStatus(archived).running, isFalse);
    expect(const ListTasks().read(archived), isEmpty);
    expect(
      TrackingReports(archived).history(end).single.total,
      const Duration(seconds: 45),
    );
    expect(() => const SelectTask(1).apply(archived, end), throwsStateError);
    expect(() => active.tasks.clear(), throwsUnsupportedError);
    expect(() => active.tasks[1].sessions.clear(), throwsUnsupportedError);
    expect(() => active.tasks[1].legacyDaily.clear(), throwsUnsupportedError);
  });

  test(
    'an added task only interrupts active work when explicitly selected',
    () {
      final running = const StartTimer().apply(initial, start);
      final active = const AddTask(reading).apply(running, start);
      expect(active.selectedId, 0);
      final selected = const AddTask(
        reading,
        selectNew: true,
      ).apply(active, start.add(const Duration(seconds: 20)));
      expect(selected.selectedId, 2);
      expect(TimerStatus(selected).running, isFalse);
      expect(
        const LastSessionDuration(0).read(selected),
        const Duration(seconds: 20),
      );
    },
  );

  test('the general timer is permanent and completed tasks must reopen before selection', () {
    final added = const AddTask(reading).apply(initial, start);
    final completed = const ToggleCompletion(1).apply(added, start);
    expect(() => const SelectTask(1).apply(completed, start), throwsStateError);
    expect(() => const DeleteTask(0).apply(completed, start), throwsStateError);
    expect(
      () => const EditTask(0, reading).apply(completed, start),
      throwsStateError,
    );
    final reopened = const ToggleTimer(1).apply(completed, start);
    expect(reopened.tasks[1].done, isFalse);
    expect(TimerStatus(reopened).isRunning(1), isTrue);
  });

  test('invalid input is rejected by task commands', () {
    final added = const AddTask(reading).apply(initial, start);
    for (final details in [
      const TaskDetails(name: ' ', minutes: 1),
      const TaskDetails(name: 'Read', minutes: -1),
      const TaskDetails(name: 'Read', minutes: 100000),
      const TaskDetails(name: 'Read', goals: {GoalPeriod.daily: 0}),
      const TaskDetails(name: 'Read', goals: {GoalPeriod.weekly: -1}),
      const TaskDetails(name: 'Read', goals: {GoalPeriod.monthly: 100000}),
    ]) {
      expect(() => AddTask(details).apply(initial, start), throwsArgumentError);
      expect(
        () => EditTask(1, details).apply(added, start),
        throwsArgumentError,
      );
    }
  });
}
