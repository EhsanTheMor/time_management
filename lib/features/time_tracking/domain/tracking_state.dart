import 'package:time_manager/features/time_tracking/domain/task.dart';

/// A snapshot of the ordered tasks and their shared timer.
final class TrackingState {
  final List<Task> tasks;
  final int selectedId;
  final DateTime? startedAt;
  final DateTime? countdownEnd;
  final Duration paused;

  TrackingState({
    required Iterable<Task> tasks,
    this.selectedId = 0,
    this.startedAt,
    this.countdownEnd,
    this.paused = Duration.zero,
  }) : tasks = List.unmodifiable(tasks);

  TrackingState.initial() : this(tasks: [Task(id: 0, name: 'General focus')]);
}
