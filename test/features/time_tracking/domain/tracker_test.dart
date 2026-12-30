import 'package:flutter_test/flutter_test.dart';
import 'package:time_manager/features/time_tracking/domain/tracker.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_reports.dart';

void main() {
  final start = DateTime(2026, 5, 14, 12);
  const reading = (name: 'Reading', minutes: 25);

  test('pause, resume and finish only count active time', () {
    final paused = Tracker()
        .start(start)
        .pause(start.add(const Duration(seconds: 15)));
    expect(
      paused.elapsed(start.add(const Duration(minutes: 1))),
      const Duration(seconds: 15),
    );
    final finished = paused
        .start(start.add(const Duration(minutes: 2)))
        .finish(start.add(const Duration(minutes: 2, seconds: 5)));
    expect(finished.today(start), const Duration(seconds: 20));
    expect(finished.elapsed(start), Duration.zero);
    expect(finished.running, isFalse);
  });

  test('switching and completing a task commit each interval exactly once', () {
    final middle = start.add(const Duration(minutes: 4));
    final end = middle.add(const Duration(minutes: 25));
    final state = Tracker()
        .add((name: 'Email', minutes: 0), start)
        .add(reading, start)
        .start(start)
        .toggleTimer(2, middle)
        .toggleCompletion(2, end);
    expect(state.items[1].total, const Duration(minutes: 4));
    expect(state.items[2].total, const Duration(minutes: 25));
    expect(state.running, isFalse);
    expect(state.items[2].done, isTrue);
    expect(state.selectedId, 0);
    final archived = state.archive(1, end);
    expect(archived.tasks.single.id, 2);
    expect(archived.today(end), const Duration(minutes: 29));
    expect(
      archived.history(end).single.entries[archived.items[1]],
      const Duration(minutes: 4),
    );
    expect(archived.unarchive(1).tasks.first.total, const Duration(minutes: 4));
  });

  test('archiving a running task preserves its time and leaves earlier snapshots intact', () {
    final active = Tracker().add(reading, start).start(start);
    final end = start.add(const Duration(seconds: 45));
    final archived = active.archive(1, end);
    expect(active.running, isTrue);
    expect(active.current.daily, isEmpty);
    expect(archived.running, isFalse);
    expect(archived.tasks, isEmpty);
    expect(archived.history(end).single.total, const Duration(seconds: 45));
    expect(() => archived.select(1, end), throwsStateError);
    expect(() => active.items.clear(), throwsUnsupportedError);
    expect(() => active.current.daily.clear(), throwsUnsupportedError);
  });

  test(
    'an added task only interrupts active work when explicitly selected',
    () {
      final active = Tracker().start(start).add(reading, start);
      expect(active.selectedId, 0);
      final selected = active.add(
        reading,
        start.add(const Duration(seconds: 20)),
        selectNew: true,
      );
      expect(selected.selectedId, 2);
      expect(selected.running, isFalse);
      expect(selected.items.first.total, const Duration(seconds: 20));
    },
  );

  test(
    'the general timer and completed tasks cannot be used as open tasks',
    () {
      final completed = Tracker()
          .add(reading, start)
          .toggleCompletion(1, start);
      expect(() => completed.select(1, start), throwsStateError);
      expect(() => completed.archive(0, start), throwsStateError);
      expect(() => completed.edit(0, reading), throwsStateError);
    },
  );
}
