/// One uninterrupted interval, even if it crosses one or more midnights.
final class TimeSession {
  TimeSession(this.start, this.end) {
    if (end.isBefore(start)) {
      throw const FormatException('End time cannot precede the start time');
    }
  }

  final DateTime start;
  final DateTime end;

  Duration get duration => end.difference(start);
}
