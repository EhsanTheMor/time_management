import 'package:flutter_test/flutter_test.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/view_model/commands/task_commands.dart';
import 'package:time_manager/features/time_tracking/view_model/commands/timer_commands.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/statistics.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/task_queries.dart';
import 'package:time_manager/features/time_tracking/view_model/tracking_view_model.dart';

import '../support/fake_countdown_notifications.dart';
import '../support/memory_task_repository.dart';

void main() {
  final start = DateTime(2026, 5, 31, 23, 50, 0, 250);
  late DateTime now;
  late MemoryTaskRepository repository;
  late FakeCountdownNotifications alerts;
  late TrackingViewModel model;

  Future<TrackingViewModel> open() async {
    final result = await TrackingViewModel.load(
      repository,
      clock: () => now,
      notifications: alerts,
    );
    addTearDown(result.dispose);
    return result;
  }

  setUp(() async {
    now = start;
    repository = MemoryTaskRepository();
    alerts = FakeCountdownNotifications();
    model = await open();
    model.execute(
      const AddTask(
        TaskDetails(name: 'Read', minutes: 80, goals: {GoalPeriod.daily: 30}),
      ),
    );
    model.execute(const AddTask(TaskDetails(name: 'Write')));
  });

  test(
    'a delayed tick caps all reports and commits exactly one session',
    () async {
      model.execute(const StartCountdown(1, 40));
      final end = start.add(const Duration(minutes: 40));
      await model.pendingAlerts;
      expect(alerts.scheduled.single, (name: 'Read', end: end));
      expect(model.timer.remaining(start), const Duration(minutes: 40));
      now = end.subtract(const Duration(milliseconds: 50));
      model.refreshTime();
      expect(model.timer.remaining(now), const Duration(seconds: 1));
      now = end.add(const Duration(hours: 4));
      expect(model.reports.taskTime(1, now), const Duration(minutes: 40));
      final today = end.difference(DateTime(2026, 6));
      expect(model.reports.today(now), today);
      expect(model.reports.goalProgress(1, now).single.tracked, today);
      expect(model.statistics.report(Period.month, now).total, today);
      expect(model.reports.history(now).first.total, today);
      model.refreshTime();
      model.refreshTime();
      await model.pendingWrites;
      await model.pendingAlerts;
      expect(model.timer.running, isFalse);
      expect(model.finishedTaskId, 1);
      expect(
        model.statistics.records.single.duration,
        const Duration(minutes: 40),
      );
      expect(repository.stored.tasks[1].sessions.single.end, end);
      expect(repository.stored.tasks[1].minutes, 80);
      expect(repository.stored.countdownEnd, isNull);
      expect(alerts.cancellations, 0);
    },
  );

  test(
    'reopening before and after the deadline restores and settles once',
    () async {
      model.execute(const StartCountdown(1, 40));
      await model.pendingWrites;
      await model.pendingAlerts;
      now = start.add(const Duration(minutes: 5));
      final running = await open();
      await running.pendingAlerts;
      expect(running.timer.remaining(now), const Duration(minutes: 35));
      expect(alerts.scheduled.last.end, start.add(const Duration(minutes: 40)));
      expect(alerts.requests, 0);
      now = start.add(const Duration(days: 3));
      final finished = await open();
      await finished.pendingWrites;
      expect(finished.timer.running, isFalse);
      final another = await open();
      expect(
        another.statistics.records.single.duration,
        const Duration(minutes: 40),
      );
      expect(another.query(const GetTask(1)).timerMinutes, 40);
      expect(another.query(const GetTask(2)).timerMinutes, isNull);
      expect(alerts.scheduled, hasLength(2));
    },
  );

  test(
    'switching, stopping and returning to manual mode keep separate presets',
    () async {
      model.execute(const StartCountdown(1, 40));
      await model.pendingAlerts;
      now = start.add(const Duration(minutes: 10));
      model.execute(const StartCountdown(2, 30));
      await model.pendingAlerts;
      expect(alerts.cancellations, 1);
      expect(alerts.scheduled.last.name, 'Write');
      expect(
        model.query(const LastSessionDuration(1)),
        const Duration(minutes: 10),
      );
      now = now.add(const Duration(minutes: 3));
      model.execute(const ToggleTimer(2));
      await model.pendingAlerts;
      expect(alerts.cancellations, 2);
      expect(
        model.query(const LastSessionDuration(2)),
        const Duration(minutes: 3),
      );
      model.execute(const ToggleTimer(1));
      now = now.add(const Duration(minutes: 50));
      model.refreshTime();
      expect(model.timer.activeTime(now), const Duration(minutes: 50));
      expect(model.timer.countdownEnd, isNull);
      expect(model.query(const GetTask(1)).timerMinutes, 40);
      expect(model.query(const GetTask(2)).timerMinutes, 30);
      expect(alerts.scheduled, hasLength(2));
    },
  );

  test(
    'editing and adding tasks preserve the deadline, deleting cancels it',
    () async {
      model.execute(const ToggleCompletion(1));
      model.execute(const StartCountdown(1, 5));
      await model.pendingAlerts;
      expect(model.timer.current.done, isFalse);
      model.execute(const EditTask(1, TaskDetails(name: 'Study')));
      model.execute(const AddTask(TaskDetails(name: 'Third')));
      await model.pendingAlerts;
      expect(alerts.scheduled.last.name, 'Study');
      expect(model.timer.countdownEnd, start.add(const Duration(minutes: 5)));
      now = now.add(const Duration(minutes: 2));
      model.execute(const DeleteTask(1));
      await model.pendingAlerts;
      expect(alerts.cancellations, 2);
      expect(model.timer.running, isFalse);
      expect(
        model.statistics.records.single.duration,
        const Duration(minutes: 2),
      );
      expect(model.query(const GetTask(1)).timerMinutes, 5);
    },
  );

  test(
    'an overdue command and failed alert cannot extend the session',
    () async {
      alerts.fail = true;
      model.execute(const StartCountdown(1, 2));
      await model.pendingAlerts;
      expect(model.alert, CountdownAlert.failed);
      now = start.add(const Duration(minutes: 5));
      model.execute(const EditTask(2, TaskDetails(name: 'Updated')));
      expect(model.timer.running, isFalse);
      expect(model.query(const GetTask(2)).name, 'Updated');
      expect(
        model.statistics.records.single.duration,
        const Duration(minutes: 2),
      );
    },
  );

  test(
    'settings preserve another running countdown and survive restart',
    () async {
      model.execute(const StartCountdown(1, 40));
      await model.pendingAlerts;
      now = now.add(const Duration(minutes: 5));
      model.execute(const SetTimerMinutes(2, 15));
      await model.pendingWrites;
      await model.pendingAlerts;
      expect(model.timer.remaining(now), const Duration(minutes: 35));
      expect(model.timer.isRunning(1), isTrue);
      expect(alerts.scheduled, hasLength(1));
      expect(alerts.cancellations, 0);
      expect(
        () => model.execute(const SetTimerMinutes(1, 10)),
        throwsStateError,
      );
      final reopened = await open();
      expect(reopened.query(const GetTask(1)).timerMinutes, 40);
      expect(reopened.query(const GetTask(2)).timerMinutes, 15);
      expect(reopened.timer.remaining(now), const Duration(minutes: 35));
    },
  );

  test('invalid minutes leave the existing stopwatch intact', () {
    model.execute(const ToggleTimer(1));
    for (final minutes in [0, -1, Task.maxMinutes + 1]) {
      expect(
        () => model.execute(SetTimerMinutes(2, minutes)),
        throwsRangeError,
      );
      expect(() => model.execute(StartCountdown(2, minutes)), throwsRangeError);
    }
    expect(model.timer.isRunning(1), isTrue);
    expect(model.query(const GetTask(2)).timerMinutes, isNull);
  });
}
