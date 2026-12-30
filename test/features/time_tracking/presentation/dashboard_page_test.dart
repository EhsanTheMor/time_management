import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:time_manager/app/time_manager_app.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/presentation/statistics/record_row.dart';
import 'package:time_manager/features/time_tracking/presentation/timer/timer_dial.dart';
import 'package:time_manager/features/time_tracking/view_model/commands/task_commands.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/task_queries.dart';
import 'package:time_manager/features/time_tracking/view_model/tracking_view_model.dart';

import '../support/fake_countdown_notifications.dart';
import '../support/memory_task_repository.dart';

void main() {
  late DateTime now;
  late MemoryTaskRepository repository;
  late TrackingViewModel viewModel;

  Future<void> launch(
    WidgetTester tester,
    Size size, {
    FakeCountdownNotifications? alerts,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    now = DateTime(2026, 5, 14, 12);
    repository = MemoryTaskRepository();
    viewModel = await TrackingViewModel.load(
      repository,
      clock: () => now,
      notifications: alerts,
    );
    await tester.pumpWidget(TimeManagerApp(viewModel: viewModel));
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  void expectOnlyStop() {
    expect(find.text('Stop'), findsOneWidget);
    expect(find.text('Start timer'), findsNothing);
    expect(find.text('Start'), findsNothing);
    expect(find.byTooltip('Timer settings'), findsNothing);
  }

  testWidgets(
    'a timer requests access on start and finishes with alerts denied',
    (tester) async {
      final alerts = FakeCountdownNotifications()
        ..status = CountdownAlert.disabled;
      await launch(tester, const Size(320, 568), alerts: alerts);
      viewModel.execute(const AddTask(TaskDetails(name: 'Study')));
      await tester.pumpAndSettle();
      await tap(tester, find.text('Study'));
      await tap(tester, find.text('Start timer'));
      expect(find.text('Timer settings'), findsOneWidget);
      expect(viewModel.timer.running, isFalse);
      await tester.enterText(find.byType(TextFormField), '0');
      await tap(tester, find.text('Save & start'));
      expect(find.text('Enter 1 to 99999 minutes'), findsOneWidget);
      expect(alerts.requests, 0);
      await tester.enterText(find.byType(TextFormField), '40');
      await tap(tester, find.text('Save & start'));
      expectOnlyStop();
      expect(alerts.requests, 1);
      expect(find.textContaining('Notifications are off'), findsOneWidget);
      expect(find.text('TIME LEFT'), findsOneWidget);
      expect(find.text('00:40:00'), findsOneWidget);
      now = now.add(const Duration(minutes: 7));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('00:33:00'), findsOneWidget);
      now = now.add(const Duration(minutes: 50));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('FINISHED'), findsOneWidget);
      expect(find.text('00:00:00'), findsOneWidget);
      expect(
        viewModel.statistics.records.single.duration,
        const Duration(minutes: 40),
      );
      expect(find.text('40 min'), findsOneWidget);
      await tap(tester, find.byTooltip('Timer settings'));
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        '40',
      );
      await tester.enterText(find.byType(TextFormField), '15');
      await tap(tester, find.text('Save'));
      expect(find.text('15 min'), findsOneWidget);
      expect(find.text('40 min timer finished.'), findsOneWidget);
      await tap(tester, find.text('Start'));
      expectOnlyStop();
      expect(find.text('FOCUSING'), findsOneWidget);
      expect(alerts.requests, 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('settings save without starting and both modes share Stop', (
    tester,
  ) async {
    final alerts = FakeCountdownNotifications();
    await launch(tester, const Size(320, 568), alerts: alerts);
    await tap(tester, find.text('General focus'));

    final countdown = find.text('Start timer');
    final manual = find.text('Start');
    final settings = find.byTooltip('Timer settings');
    final left = tester.getRect(
      find.widgetWithText(OutlinedButton, 'Start timer'),
    );
    final right = tester.getRect(find.widgetWithText(FilledButton, 'Start'));
    expect(left.right, lessThan(right.left));
    expect(left.center.dy, right.center.dy);
    final gear = tester.getRect(settings);
    expect(gear.center.dx, greaterThan(240));
    expect(gear.center.dy, greaterThan(480));
    expect(gear.overlaps(right), isFalse);
    await tap(tester, countdown);
    await tap(tester, find.text('Cancel'));
    expect(viewModel.timer.running, isFalse);
    expect(repository.writes, isEmpty);

    await tap(tester, settings);
    await tester.enterText(find.byType(TextFormField), '25');
    await tap(tester, find.text('Save'));
    expect(viewModel.timer.running, isFalse);
    expect(repository.stored.tasks.first.timerMinutes, 25);
    expect(alerts.requests, 0);
    expect(alerts.scheduled, isEmpty);
    expect(find.text('25 min'), findsOneWidget);

    await tap(tester, countdown);
    expectOnlyStop();
    expect(find.text('00:25:00'), findsOneWidget);
    expect(alerts.requests, 1);
    now = now.add(const Duration(minutes: 2));
    await tap(tester, find.text('Stop'));
    expect(alerts.cancellations, 1);
    expect(find.text('25 min'), findsOneWidget);
    expect(
      viewModel.statistics.records.single.duration,
      const Duration(minutes: 2),
    );

    await tap(tester, manual);
    expectOnlyStop();
    expect(viewModel.timer.countdownEnd, isNull);
    now = now.add(const Duration(minutes: 3));
    await tap(tester, find.text('Stop'));
    await tap(tester, settings);
    await tester.enterText(find.byType(TextFormField), '15');
    await tap(tester, find.text('Save'));
    expect(find.text('15 min'), findsOneWidget);
    expect(alerts.requests, 1);
    await tap(tester, countdown);
    expectOnlyStop();
    expect(find.text('00:15:00'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('create, track, edit and clear optional goals on a small phone', (
    tester,
  ) async {
    await launch(tester, const Size(320, 568));

    Finder field(String label) => find.widgetWithText(TextFormField, label);
    Future<void> fill(String label, String value) async {
      await tester.ensureVisible(field(label));
      await tester.enterText(field(label), value);
      await tester.pumpAndSettle();
    }

    await tap(tester, find.text('Add task'));
    await fill('Task name', 'Study');
    await fill('Daily goal', '0');
    await tap(tester, find.text('Create task'));
    expect(find.text('Enter 1 to 99999 minutes'), findsOneWidget);
    expect(repository.writes, isEmpty);

    await fill('Daily goal', '10');
    await fill('Weekly goal', '60');
    await fill('Monthly goal', '240');
    await tap(tester, find.text('Create task'));
    expect(repository.stored.tasks[1].minutes, 0);
    expect(find.text('10 min/day'), findsOneWidget);
    expect(find.text('60 min/week'), findsOneWidget);
    expect(find.text('240 min/month'), findsOneWidget);

    await tap(tester, find.text('Study'));
    await tap(tester, find.text('Start'));
    now = now.add(const Duration(minutes: 12));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('12 / 10 min'), findsOneWidget);
    expect(find.text('12 / 60 min'), findsOneWidget);
    expect(find.text('12 / 240 min'), findsOneWidget);
    await tap(tester, find.text('Stop'));
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tap(tester, find.byTooltip('Options for Study'));
    await tap(tester, find.text('Edit task'));
    expect(find.text('10'), findsOneWidget);
    expect(find.text('60'), findsOneWidget);
    expect(find.text('240'), findsOneWidget);
    await fill('Daily goal', '');
    await fill('Weekly goal', '90');
    await tap(tester, find.text('Save changes'));
    expect(repository.stored.tasks[1].goals, {
      GoalPeriod.weekly: 90,
      GoalPeriod.monthly: 240,
    });
    expect(find.text('10 min/day'), findsNothing);
    expect(find.text('90 min/week'), findsOneWidget);
    await tap(tester, find.text('Study'));
    expect(find.text('12 / 90 min'), findsOneWidget);
    expect(find.text('Today'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('phone opens a task, starts, stops and saves a record', (
    tester,
  ) async {
    await launch(tester, const Size(360, 800));
    expect(find.byType(TimerDial), findsNothing);
    await tap(tester, find.text('Add task'));
    await tap(tester, find.text('Create task'));
    expect(find.text('Enter a task name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Read');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Total estimate (optional)'),
      '30',
    );
    await tap(tester, find.text('Create task'));
    expect(find.text('00:00:00 / 30 min'), findsOneWidget);
    await tap(tester, find.text('Read'));
    expect(find.byType(TimerDial), findsOneWidget);
    expect(viewModel.timer.running, isFalse);
    await tap(tester, find.text('Start'));
    now = now.add(const Duration(minutes: 7));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:07:00'), findsOneWidget);
    await tap(tester, find.text('Stop'));
    expect(viewModel.timer.running, isFalse);
    expect(
      const LastSessionDuration(1).read(repository.stored),
      const Duration(minutes: 7),
    );
    expect(find.text('STOPPED'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('00:07:00 / 30 min'), findsOneWidget);
    await tap(tester, find.byType(Checkbox));
    expect(repository.stored.tasks[1].done, isTrue);
    expect(find.text('Completed (1)'), findsOneWidget);
    await tap(tester, find.byTooltip('Options for Read'));
    await tap(tester, find.text('Remove task'));
    expect(viewModel.query(const ListTasks()), isEmpty);
    await tap(tester, find.text('Undo'));
    expect(viewModel.query(const ListTasks()).single.name, 'Read');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('browsing timers leaves a session running until another starts', (
    tester,
  ) async {
    await launch(tester, const Size(1280, 800));
    viewModel.execute(const AddTask(TaskDetails(name: 'First')));
    viewModel.execute(const AddTask(TaskDetails(name: 'Second')));
    await tester.pumpAndSettle();
    await tap(tester, find.text('First'));
    await tap(tester, find.text('Start'));
    now = now.add(const Duration(minutes: 10));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Second'));
    expect(viewModel.timer.current.name, 'First');
    expect(viewModel.timer.running, isTrue);
    await tap(tester, find.text('Start'));
    expect(viewModel.timer.current.name, 'Second');
    expect(viewModel.reports.taskTime(1, now), const Duration(minutes: 10));
    now = now.add(const Duration(minutes: 2));
    await tap(tester, find.text('Stop'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Options for Second'));
    await tap(tester, find.text('Edit task'));
    await tester.enterText(find.byType(TextFormField).first, 'Updated');
    await tap(tester, find.text('Save changes'));
    expect(
      viewModel.reports.taskTime(viewModel.timer.current.id, now),
      const Duration(minutes: 2),
    );
    await tap(tester, find.byType(FloatingActionButton));
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('All records'), findsOneWidget);
    expect(find.byType(RecordRow), findsNWidgets(2));
    expect(
      tester.widget<RecordRow>(find.byType(RecordRow).first).record.task.name,
      'Updated',
    );
    expect(find.textContaining('12:10:00 – 12:12:00'), findsOneWidget);
    await tap(tester, find.byTooltip('Previous month'));
    expect(find.text('April 2026'), findsOneWidget);
    await tap(tester, find.byTooltip('Next month'));
    expect(find.text('May 2026'), findsOneWidget);
    await tap(tester, find.byTooltip('Close statistics'));
    expect(find.byType(RecordRow), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'narrow screen supports general focus and a scrollable statistics drawer',
    (tester) async {
      await launch(tester, const Size(320, 568));
      await tap(tester, find.text('General focus'));
      await tap(tester, find.text('Start'));
      now = now.add(const Duration(seconds: 7));
      await tester.pump(const Duration(seconds: 1));
      await tap(tester, find.byTooltip('Statistics'));
      await tester.dragUntilVisible(
        find.byType(RecordRow),
        find.byType(ListView),
        const Offset(0, -180),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('– Running'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tap(tester, find.byTooltip('Close statistics'));
      await tap(tester, find.text('Stop'));
      expect(
        const LastSessionDuration(0).read(repository.stored),
        const Duration(seconds: 7),
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
