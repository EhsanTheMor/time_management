import 'package:time_manager/features/time_tracking/domain/session.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';
import 'package:time_manager/features/time_tracking/view_model/commands/tracking_command.dart';

final class SetTimerMinutes implements TrackingCommand {
  final int id;
  final int minutes;

  const SetTimerMinutes(this.id, this.minutes);

  @override
  TrackingState apply(TrackingState state, DateTime now) {
    _validateTimer(state, id, minutes);
    if (state.selectedId == id && state.countdownEnd != null) {
      throw StateError('Stop the countdown before changing its duration');
    }
    final task = state.tasks[id];
    if (task.timerMinutes == minutes) return state;
    final tasks = state.tasks.toList()
      ..[id] = task.copyWith(timerMinutes: minutes);
    return TrackingState(
      tasks: tasks,
      selectedId: state.selectedId,
      startedAt: state.startedAt,
      countdownEnd: state.countdownEnd,
      paused: state.paused,
    );
  }
}

void _validateTimer(TrackingState state, int id, int minutes) {
  if (minutes < 1 || minutes > Task.maxMinutes) {
    throw RangeError.range(minutes, 1, Task.maxMinutes, 'minutes');
  }
  if (state.tasks[id].archived) throw StateError('Task is no longer active');
}

final class StartCountdown implements TrackingCommand {
  final int id;
  final int minutes;

  const StartCountdown(this.id, this.minutes);

  @override
  TrackingState apply(TrackingState state, DateTime now) {
    _validateTimer(state, id, minutes);
    final tasks = const PauseTimer().apply(state, now).tasks.toList();
    tasks[id] = tasks[id].copyWith(done: false, timerMinutes: minutes);
    return TrackingState(
      tasks: tasks,
      selectedId: id,
      startedAt: now,
      countdownEnd: now.add(Duration(minutes: minutes)),
    );
  }
}

final class StartTimer implements TrackingCommand {
  const StartTimer();

  @override
  TrackingState apply(TrackingState state, DateTime now) {
    if (state.startedAt != null) return state;
    return TrackingState(
      tasks: state.tasks,
      selectedId: state.selectedId,
      startedAt: now,
      paused: state.paused,
    );
  }
}

final class PauseTimer implements TrackingCommand {
  const PauseTimer();

  @override
  TrackingState apply(TrackingState state, DateTime now) {
    final start = state.startedAt;
    if (start == null) return state;
    final deadline = state.countdownEnd;
    final stop = deadline != null && now.isAfter(deadline) ? deadline : now;
    final end = stop.isBefore(start) ? start : stop;
    final tasks = state.tasks.toList();
    final task = tasks[state.selectedId];
    tasks[task.id] = task.copyWith(
      sessions: [...task.sessions, Session(start, end)],
    );
    return TrackingState(
      tasks: tasks,
      selectedId: task.id,
      paused: state.paused + end.difference(start),
    );
  }
}

final class FinishTimer implements TrackingCommand {
  const FinishTimer();

  @override
  TrackingState apply(TrackingState state, DateTime now) {
    final stopped = const PauseTimer().apply(state, now);
    return TrackingState(tasks: stopped.tasks, selectedId: state.selectedId);
  }
}

final class SelectTask implements TrackingCommand {
  final int id;

  const SelectTask(this.id);

  @override
  TrackingState apply(TrackingState state, DateTime now) {
    if (id == state.selectedId) return state;
    final task = state.tasks[id];
    if (task.done || task.archived) {
      throw StateError('Task is no longer active');
    }
    final stopped = const PauseTimer().apply(state, now);
    return TrackingState(tasks: stopped.tasks, selectedId: id);
  }
}

final class ToggleTimer implements TrackingCommand {
  final int id;

  const ToggleTimer(this.id);

  @override
  TrackingState apply(TrackingState state, DateTime now) {
    if (state.startedAt != null && state.selectedId == id) {
      return const FinishTimer().apply(state, now);
    }

    final task = state.tasks[id];
    if (task.archived) throw StateError('Task is no longer active');
    if (task.done) {
      // Reopen the target and save the previous session in the same write.
      final stopped = const PauseTimer().apply(state, now);
      final tasks = stopped.tasks.toList()..[id] = task.copyWith(done: false);
      return TrackingState(tasks: tasks, selectedId: id, startedAt: now);
    }
    final selected = SelectTask(id).apply(state, now);
    return const StartTimer().apply(selected, now);
  }
}
