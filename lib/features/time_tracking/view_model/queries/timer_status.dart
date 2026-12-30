import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';

final class TimerStatus {
  final Task current;
  final DateTime? startedAt;
  final DateTime? countdownEnd;
  final Duration paused;

  bool get running => startedAt != null;

  TimerStatus(TrackingState state)
    : current = state.tasks[state.selectedId],
      startedAt = state.startedAt,
      countdownEnd = state.countdownEnd,
      paused = state.paused;

  bool isRunning(int id) => running && current.id == id;

  DateTime activeUntil(DateTime now) {
    final end = countdownEnd;
    return end != null && now.isAfter(end) ? end : now;
  }

  Duration remaining(DateTime now) {
    final end = countdownEnd;
    final start = startedAt;
    if (end == null || start == null || !now.isBefore(end)) {
      return Duration.zero;
    }
    final time = end.difference(now.isBefore(start) ? start : now);
    // Keep the last second visible until the deadline.
    return Duration(
      seconds: (time.inMicroseconds / Duration.microsecondsPerSecond).ceil(),
    );
  }

  Duration activeTime(DateTime now) {
    final start = startedAt;
    return start == null || now.isBefore(start)
        ? Duration.zero
        : activeUntil(now).difference(start);
  }

  Duration elapsed(DateTime now) => paused + activeTime(now);
}
