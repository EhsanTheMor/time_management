String _two(int n) => n.toString().padLeft(2, '0');

/// Clock format with unbounded hours for multi-day sessions.
String formatDuration(Duration d) =>
    '${_two(d.inHours)}:${_two(d.inMinutes % 60)}:${_two(d.inSeconds % 60)}';

String formatRecordDuration(Duration duration) =>
    duration > Duration.zero && duration < const Duration(seconds: 1)
    ? '<1s'
    : formatDuration(duration);

String formatTime(DateTime time) =>
    '${_two(time.hour)}:${_two(time.minute)}:${_two(time.second)}';
