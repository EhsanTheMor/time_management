import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';
import 'package:time_manager/features/time_tracking/view_model/commands/timer_commands.dart';
import 'package:time_manager/features/time_tracking/view_model/commands/tracking_command.dart';

final class AddTask implements TrackingCommand {
  final TaskDetails details;
  final bool selectNew;

  const AddTask(this.details, {this.selectNew = false});

  @override
  TrackingState apply(TrackingState state, DateTime now) {
    _validate(details);
    final task = Task(
      id: state.tasks.length,
      name: details.name,
      minutes: details.minutes,
      goals: details.goals,
    );
    final next = TrackingState(
      tasks: [...state.tasks, task],
      selectedId: state.selectedId,
      startedAt: state.startedAt,
      countdownEnd: state.countdownEnd,
      paused: state.paused,
    );
    final idle = state.startedAt == null && state.paused == Duration.zero;
    return selectNew || (state.selectedId == 0 && idle)
        ? SelectTask(task.id).apply(next, now)
        : next;
  }
}

final class EditTask implements TrackingCommand {
  final int id;
  final TaskDetails details;

  const EditTask(this.id, this.details);

  @override
  TrackingState apply(TrackingState state, DateTime now) {
    _validate(details);
    return _update(
      state,
      id,
      (task) => task.copyWith(
        name: details.name,
        minutes: details.minutes,
        goals: details.goals,
      ),
    );
  }
}

final class ToggleCompletion implements TrackingCommand {
  final int id;

  const ToggleCompletion(this.id);

  @override
  TrackingState apply(TrackingState state, DateTime now) => _update(
    _deselect(state, id, now),
    id,
    (task) => task.copyWith(done: !task.done),
  );
}

/// Archive the task so its sessions and ID survive deletion and undo.
final class DeleteTask implements TrackingCommand {
  final int id;

  const DeleteTask(this.id);

  @override
  TrackingState apply(TrackingState state, DateTime now) => _update(
    _deselect(state, id, now),
    id,
    (task) => task.copyWith(archived: true),
  );
}

final class RestoreTask implements TrackingCommand {
  final int id;

  const RestoreTask(this.id);

  @override
  TrackingState apply(TrackingState state, DateTime now) =>
      _update(state, id, (task) => task.copyWith(archived: false));
}

void _validate(TaskDetails details) {
  if (details.name.trim().isEmpty ||
      details.minutes < 0 ||
      details.minutes > Task.maxMinutes ||
      details.goals.values.any(
        (minutes) => minutes < 1 || minutes > Task.maxMinutes,
      )) {
    throw ArgumentError('Invalid task name, estimate or goal');
  }
}

// Commit the running session before copying the task to change its status.
TrackingState _deselect(TrackingState state, int id, DateTime now) =>
    id == state.selectedId ? const SelectTask(0).apply(state, now) : state;

TrackingState _update(TrackingState state, int id, Task Function(Task) edit) {
  if (id == 0) throw StateError('The general timer is permanent');
  final tasks = state.tasks.toList();
  tasks[id] = edit(tasks[id]);
  return TrackingState(
    tasks: tasks,
    selectedId: state.selectedId,
    startedAt: state.startedAt,
    countdownEnd: state.countdownEnd,
    paused: state.paused,
  );
}
