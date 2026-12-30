import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:time_manager/app/time_manager_app.dart';
import 'package:time_manager/features/time_tracking/application/tracking_controller.dart';
import 'package:time_manager/features/time_tracking/presentation/statistics/record_row.dart';
import 'package:time_manager/features/time_tracking/presentation/timer/timer_dial.dart';

import '../support/memory_tracking_repository.dart';

void main() {
  late DateTime now;
  late MemoryTrackingRepository repository;
  late TrackingController controller;

  Future<void> launch(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    now = DateTime(2026, 5, 14, 12);
    repository = MemoryTrackingRepository();
    controller = await TrackingController.load(repository, clock: () => now);
    await tester.pumpWidget(TimeManagerApp(controller: controller));
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('phone opens a task, starts, stops and saves a record', (
    tester,
  ) async {
    await launch(tester, const Size(360, 800));
    expect(find.byType(TimerDial), findsNothing);
    await tap(tester, find.text('Add task'));
    await tap(tester, find.text('Create task'));
    expect(find.text('Enter a task name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Read');
    await tester.enterText(find.byType(TextFormField).last, '30');
    await tap(tester, find.text('Create task'));
    expect(find.text('00:00:00 / 30 min'), findsOneWidget);
    await tap(tester, find.text('Read'));
    expect(find.byType(TimerDial), findsOneWidget);
    expect(controller.state.running, isFalse);
    await tap(tester, find.text('Start'));
    now = now.add(const Duration(minutes: 7));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:07:00'), findsOneWidget);
    await tap(tester, find.text('Stop'));
    expect(controller.state.running, isFalse);
    expect(
      repository.stored.tasks.single.sessions.single.duration,
      const Duration(minutes: 7),
    );
    expect(find.text('STOPPED'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('00:07:00 / 30 min'), findsOneWidget);
    await tap(tester, find.byType(Checkbox));
    expect(repository.stored.tasks.single.done, isTrue);
    expect(find.text('Completed (1)'), findsOneWidget);
    await tap(tester, find.byTooltip('Options for Read'));
    await tap(tester, find.text('Remove task'));
    expect(controller.state.tasks, isEmpty);
    await tap(tester, find.text('Undo'));
    expect(controller.state.tasks.single.name, 'Read');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('browsing timers leaves a session running until another starts', (
    tester,
  ) async {
    await launch(tester, const Size(1280, 800));
    controller.add((name: 'First', minutes: 0));
    controller.add((name: 'Second', minutes: 0));
    await tester.pumpAndSettle();
    await tap(tester, find.text('First'));
    await tap(tester, find.text('Start'));
    now = now.add(const Duration(minutes: 10));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Second'));
    expect(controller.state.current.name, 'First');
    expect(controller.state.running, isTrue);
    await tap(tester, find.text('Start'));
    expect(controller.state.current.name, 'Second');
    expect(controller.state.items[1].total, const Duration(minutes: 10));
    now = now.add(const Duration(minutes: 2));
    await tap(tester, find.text('Stop'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, find.byTooltip('Options for Second'));
    await tap(tester, find.text('Edit task'));
    await tester.enterText(find.byType(TextFormField).first, 'Updated');
    await tap(tester, find.text('Save changes'));
    expect(controller.state.current.total, const Duration(minutes: 2));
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
      expect(repository.stored.items.first.total, const Duration(seconds: 7));
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
