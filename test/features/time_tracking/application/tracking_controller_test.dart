import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:time_manager/features/time_tracking/application/tracking_controller.dart';

import '../support/memory_tracking_repository.dart';

void main() {
  late DateTime now;
  late MemoryTrackingRepository repository;
  late TrackingController controller;

  setUp(() async {
    now = DateTime(2026, 5, 14, 12);
    repository = MemoryTrackingRepository();
    controller = await TrackingController.load(repository, clock: () => now);
  });

  tearDown(() => controller.dispose());

  test('clock ticks update live listeners without writing or rebuilding task lists', () async {
    controller.toggleTimer(0);
    await controller.pendingWrites;
    var updates = 0;
    var ticks = 0;
    controller.addListener(() => updates++);
    controller.now.addListener(() => ticks++);
    now = now.add(const Duration(seconds: 45));
    controller.refreshTime();
    await controller.pendingWrites;
    expect(
      controller.state.elapsed(controller.now.value),
      const Duration(seconds: 45),
    );
    expect(updates, 0);
    expect(ticks, 1);
    expect(repository.writes, hasLength(1));
  });

  test('idle clock refreshes the header on a date change', () {
    final before = controller.now.value;
    now = now.add(const Duration(minutes: 10));
    controller.refreshTime();
    expect(controller.now.value, before);
    now = DateTime(2026, 5, 15);
    controller.refreshTime();
    expect(controller.now.value, now);
  });

  test('write queue preserves snapshots and never overlaps saves', () async {
    final wait = Completer<void>();
    repository.barrier = wait.future;
    controller.add((name: 'Draft', minutes: 10));
    controller.edit(1, (name: 'Revised', minutes: 15));
    controller.toggleCompletion(1);
    await Future<void>.delayed(Duration.zero);
    expect(repository.writes, hasLength(1));
    expect(repository.writes.first.current.name, 'Draft');
    expect(controller.state.tasks.single.done, isTrue);
    wait.complete();
    await controller.pendingWrites;
    expect(repository.writes.map((s) => s.tasks.single.name), [
      'Draft',
      'Revised',
      'Revised',
    ]);
    expect(repository.stored.tasks.single.done, isTrue);
  });

  test(
    'a read error enables a temporary session and prevents destructive saves',
    () async {
      final unreadable = MemoryTrackingRepository()..failRead = true;
      final temporary = await TrackingController.load(unreadable);
      addTearDown(temporary.dispose);
      temporary.add((name: 'Temporary', minutes: 0));
      await temporary.pendingWrites;
      expect(temporary.state.current.name, 'Temporary');
      expect(temporary.storage, StorageStatus.readFailed);
      expect(unreadable.writes, isEmpty);
    },
  );

  test(
    'a successful later save recovers all changes after a failed write',
    () async {
      repository.failWrite = true;
      controller.add((name: 'Study', minutes: 30));
      await controller.pendingWrites;
      expect(controller.storage, StorageStatus.writeFailed);
      repository.failWrite = false;
      controller.toggleTimer(1);
      await controller.pendingWrites;
      expect(controller.storage, StorageStatus.ready);
      expect(repository.stored.current.name, 'Study');
      expect(repository.stored.running, isTrue);
    },
  );
}
