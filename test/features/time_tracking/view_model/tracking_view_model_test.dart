import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/view_model/commands/task_commands.dart';
import 'package:time_manager/features/time_tracking/view_model/commands/timer_commands.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/task_queries.dart';
import 'package:time_manager/features/time_tracking/view_model/tracking_view_model.dart';

import '../support/memory_task_repository.dart';

void main() {
  late DateTime now;
  late MemoryTaskRepository repository;
  late TrackingViewModel viewModel;

  setUp(() async {
    now = DateTime(2026, 5, 14, 12);
    repository = MemoryTaskRepository();
    viewModel = await TrackingViewModel.load(repository, clock: () => now);
  });

  tearDown(() => viewModel.dispose());

  test(
    'queries filter tasks without saving changes or notifying listeners',
    () async {
      viewModel.execute(const AddTask(TaskDetails(name: 'Open', minutes: 10)));
      viewModel.execute(const AddTask(TaskDetails(name: 'Done', minutes: 20)));
      viewModel.execute(
        const AddTask(TaskDetails(name: 'Removed', minutes: 30)),
      );
      viewModel.execute(const ToggleCompletion(2));
      viewModel.execute(const DeleteTask(3));
      await viewModel.pendingWrites;
      final writes = repository.writes.length;
      var updates = 0;
      viewModel.addListener(() => updates++);

      final all = viewModel.query(const ListTasks());
      expect(all.map((task) => task.name), ['Open', 'Done']);
      expect(viewModel.query(const ListTasks(done: false)).single.id, 1);
      expect(viewModel.query(const ListTasks(done: true)).single.id, 2);
      expect(viewModel.query(const GetTask(0)).name, 'General focus');
      expect(viewModel.query(const LastSessionDuration(1)), isNull);
      expect(all.clear, throwsUnsupportedError);
      await viewModel.pendingWrites;
      expect(repository.writes, hasLength(writes));
      expect(updates, 0);
    },
  );

  test(
    'deleting a running task saves one change and keeps its history on restart',
    () async {
      viewModel.execute(const AddTask(TaskDetails(name: 'Study', minutes: 30)));
      viewModel.execute(const ToggleTimer(1));
      expect(viewModel.statistics.records, isEmpty);
      now = now.add(const Duration(minutes: 8));
      viewModel.execute(const DeleteTask(1));
      await viewModel.pendingWrites;
      expect(repository.writes, hasLength(3));
      expect(
        viewModel.statistics.records.single.duration,
        const Duration(minutes: 8),
      );

      final reopened = await TrackingViewModel.load(
        repository,
        clock: () => now,
      );
      addTearDown(reopened.dispose);
      expect(reopened.query(const ListTasks()), isEmpty);
      expect(reopened.timer.running, isFalse);
      expect(reopened.reports.today(now), const Duration(minutes: 8));
      reopened.execute(const RestoreTask(1));
      expect(reopened.query(const ListTasks()).single.name, 'Study');
      expect(
        reopened.statistics.records.single.duration,
        const Duration(minutes: 8),
      );
      await reopened.pendingWrites;
    },
  );

  test('clock ticks update live listeners without writing or rebuilding task lists', () async {
    viewModel.execute(const ToggleTimer(0));
    await viewModel.pendingWrites;
    var updates = 0;
    var ticks = 0;
    viewModel.addListener(() => updates++);
    viewModel.now.addListener(() => ticks++);
    now = now.add(const Duration(seconds: 45));
    viewModel.refreshTime();
    await viewModel.pendingWrites;
    expect(
      viewModel.timer.elapsed(viewModel.now.value),
      const Duration(seconds: 45),
    );
    expect(updates, 0);
    expect(ticks, 1);
    expect(repository.writes, hasLength(1));
  });

  test('idle clock refreshes the header on a date change', () {
    final before = viewModel.now.value;
    now = now.add(const Duration(minutes: 10));
    viewModel.refreshTime();
    expect(viewModel.now.value, before);
    now = DateTime(2026, 5, 15);
    viewModel.refreshTime();
    expect(viewModel.now.value, now);
  });

  test('write queue preserves snapshots and never overlaps saves', () async {
    final wait = Completer<void>();
    repository.barrier = wait.future;
    viewModel.execute(const AddTask(TaskDetails(name: 'Draft', minutes: 10)));
    viewModel.execute(
      const EditTask(1, TaskDetails(name: 'Revised', minutes: 15)),
    );
    viewModel.execute(const ToggleCompletion(1));
    await Future<void>.delayed(Duration.zero);
    expect(repository.writes, hasLength(1));
    expect(repository.writes.first.tasks[1].name, 'Draft');
    expect(viewModel.query(const ListTasks()).single.done, isTrue);
    wait.complete();
    await viewModel.pendingWrites;
    expect(repository.writes.map((s) => s.tasks[1].name), [
      'Draft',
      'Revised',
      'Revised',
    ]);
    expect(repository.stored.tasks[1].done, isTrue);
  });

  test(
    'a read error enables a temporary session and prevents destructive saves',
    () async {
      final unreadable = MemoryTaskRepository()..failRead = true;
      final temporary = await TrackingViewModel.load(unreadable);
      addTearDown(temporary.dispose);
      temporary.execute(const AddTask(TaskDetails(name: 'Temporary')));
      await temporary.pendingWrites;
      expect(temporary.timer.current.name, 'Temporary');
      expect(temporary.storage, StorageStatus.readFailed);
      expect(unreadable.writes, isEmpty);
    },
  );

  test(
    'a successful later save recovers all changes after a failed write',
    () async {
      repository.failWrite = true;
      viewModel.execute(const AddTask(TaskDetails(name: 'Study', minutes: 30)));
      await viewModel.pendingWrites;
      expect(viewModel.storage, StorageStatus.writeFailed);
      repository.failWrite = false;
      viewModel.execute(const ToggleTimer(1));
      await viewModel.pendingWrites;
      expect(viewModel.storage, StorageStatus.ready);
      expect(repository.stored.tasks[1].name, 'Study');
      expect(repository.stored.startedAt, now);
    },
  );
}
