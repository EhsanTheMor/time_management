import 'package:time_manager/features/time_tracking/domain/time_interval.dart';
import 'package:time_manager/features/time_tracking/domain/time_session.dart';

/// Fields the user can supply when creating or editing a task.
typedef TaskDetails = ({String name, int minutes});

/// Tasks are immutable. Editing one creates a new value with the same ID.
final class Task {
  Task({
    required this.id,
    required this.name,
    this.minutes = 0,
    this.done = false,
    this.archived = false,
    Map<DateTime, Duration> legacyDaily = const {},
    List<TimeSession> sessions = const [],
  }) : legacyDaily = Map.unmodifiable(legacyDaily),
       sessions = List.unmodifiable(sessions) {
    if (name.trim().isEmpty || minutes < 0 || minutes > maxMinutes) {
      throw ArgumentError('Invalid task name or estimate');
    }
    if (legacyDaily.values.any((time) => time.isNegative)) {
      throw ArgumentError('Tracked time cannot be negative');
    }
  }

  static const maxMinutes = 99999;

  final int id;
  final String name;
  final int minutes;
  final bool done;
  final bool archived;

  /// Older records only have a day and total. Keep them separate from sessions.
  final Map<DateTime, Duration> legacyDaily;
  final List<TimeSession> sessions;
  late final Map<DateTime, Duration> daily = _dailyTotals();

  Map<DateTime, Duration> _dailyTotals() {
    final days = {...legacyDaily};
    for (final session in sessions) {
      splitByDay(session.start, session.end).forEach((day, time) {
        days[day] = (days[day] ?? Duration.zero) + time;
      });
    }
    return Map.unmodifiable(days);
  }

  late final Duration total = daily.values.fold(Duration.zero, (a, b) => a + b);

  bool get selectable => !done && !archived;

  Task copyWith({
    TaskDetails? details,
    bool? done,
    bool? archived,
    TimeSession? session,
  }) => Task(
    id: id,
    name: details?.name ?? name,
    minutes: details?.minutes ?? minutes,
    done: done ?? this.done,
    archived: archived ?? this.archived,
    legacyDaily: legacyDaily,
    sessions: session == null ? sessions : [...sessions, session],
  );
}
