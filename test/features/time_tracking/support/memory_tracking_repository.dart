import 'package:time_manager/features/time_tracking/application/tracking_repository.dart';
import 'package:time_manager/features/time_tracking/domain/tracker.dart';

class MemoryTrackingRepository implements TrackingRepository {
  MemoryTrackingRepository([Tracker? initial]) : stored = initial ?? Tracker();

  Tracker stored;
  final writes = <Tracker>[];
  bool failRead = false;
  bool failWrite = false;
  Future<void>? barrier;

  @override
  Future<Tracker> load() async {
    if (failRead) throw const FormatException('Unreadable data');
    return stored;
  }

  @override
  Future<void> save(Tracker snapshot) async {
    writes.add(snapshot);
    if (failWrite) throw StateError('Storage unavailable');
    await barrier;
    stored = snapshot;
  }
}
