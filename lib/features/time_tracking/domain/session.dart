/// One uninterrupted interval, even when it crosses midnight.
final class Session {
  final DateTime start;
  final DateTime end;

  const Session(this.start, this.end);
}
