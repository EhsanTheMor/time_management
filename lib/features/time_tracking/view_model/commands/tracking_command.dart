import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';

/// Each command produces one snapshot, even when it also stops a timer.
abstract interface class TrackingCommand {
  TrackingState apply(TrackingState state, DateTime now);
}
