import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';

/// Tasks, sessions and the active timer are read and saved together so that a
/// timer switch never saves just one side of the change.
abstract interface class TaskRepository {
  /// Return an initial state on first launch. Throw if stored data is unreadable.
  Future<TrackingState> load();

  Future<void> save(TrackingState state);
}
