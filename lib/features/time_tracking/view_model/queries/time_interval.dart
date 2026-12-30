DateTime localDay(DateTime time) => DateTime(time.year, time.month, time.day);

DateTime startOfWeek(DateTime time, {int offset = 0}) => DateTime(
  time.year,
  time.month,
  time.day - time.weekday + DateTime.monday + 7 * offset,
);

/// Splits an interval at local midnights. A calendar day can span 23 or 25 hours.
Map<DateTime, Duration> splitByDay(DateTime start, DateTime end) {
  final result = <DateTime, Duration>{};
  var cursor = start;
  while (cursor.isBefore(end)) {
    final midnight = DateTime(cursor.year, cursor.month, cursor.day + 1);
    final until = midnight.isBefore(end) ? midnight : end;
    result[localDay(cursor)] = until.difference(cursor);
    cursor = until;
  }
  return result;
}
