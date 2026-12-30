import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';

abstract interface class TrackingQuery<T> {
  T read(TrackingState state);
}

final class ListTasks implements TrackingQuery<List<Task>> {
  final bool? done;

  const ListTasks({this.done});

  @override
  List<Task> read(TrackingState state) => List.unmodifiable(
    state.tasks
        .skip(1)
        .where((task) => !task.archived && (done == null || task.done == done)),
  );
}

final class GetTask implements TrackingQuery<Task> {
  final int id;

  const GetTask(this.id);

  @override
  Task read(TrackingState state) => state.tasks[id];
}

final class LastSessionDuration implements TrackingQuery<Duration?> {
  final int id;

  const LastSessionDuration(this.id);

  @override
  Duration? read(TrackingState state) {
    final session = state.tasks[id].sessions.lastOrNull;
    return session?.end.difference(session.start);
  }
}
