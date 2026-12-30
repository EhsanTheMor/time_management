import 'package:time_manager/features/time_tracking/data/task_repository.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';

class MemoryTaskRepository implements TaskRepository {
  TrackingState stored;
  final writes = <TrackingState>[];
  bool failRead = false;
  bool failWrite = false;
  Future<void>? barrier;

  MemoryTaskRepository([TrackingState? initial])
    : stored = initial ?? TrackingState.initial();

  @override
  Future<TrackingState> load() async {
    if (failRead) throw const FormatException('Unreadable data');
    return stored;
  }

  @override
  Future<void> save(TrackingState snapshot) async {
    writes.add(snapshot);
    if (failWrite) throw StateError('Storage unavailable');
    await barrier;
    stored = snapshot;
  }
}
