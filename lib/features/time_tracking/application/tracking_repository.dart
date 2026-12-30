import 'package:time_manager/features/time_tracking/domain/tracker.dart';

/// The first launch returns a fresh tracker. A failed read must throw so that
/// a later write cannot replace unreadable user data with an empty tracker.
abstract interface class TrackingRepository {
  Future<Tracker> load();
  Future<void> save(Tracker snapshot);
}
