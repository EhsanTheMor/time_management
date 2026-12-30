import 'package:time_manager/features/time_tracking/domain/session.dart';

enum GoalPeriod { daily, weekly, monthly }

final class TaskDetails {
  final String name;
  final int minutes;
  final Map<GoalPeriod, int> goals;

  const TaskDetails({
    required this.name,
    this.minutes = 0,
    this.goals = const {},
  });
}

final class Task {
  static const maxMinutes = 99999;

  final int id;
  final String name;
  final int minutes;
  final int? timerMinutes;

  /// Target minutes per calendar period. Omitted periods have no goal.
  final Map<GoalPeriod, int> goals;
  final bool done;
  final bool archived;

  /// Older records only have a day and total.
  final Map<DateTime, Duration> legacyDaily;
  final List<Session> sessions;

  Task({
    required this.id,
    required this.name,
    this.minutes = 0,
    this.timerMinutes,
    Map<GoalPeriod, int> goals = const {},
    this.done = false,
    this.archived = false,
    Map<DateTime, Duration> legacyDaily = const {},
    List<Session> sessions = const [],
  }) : goals = Map.unmodifiable(goals),
       legacyDaily = Map.unmodifiable(legacyDaily),
       sessions = List.unmodifiable(sessions);

  Task copyWith({
    String? name,
    int? minutes,
    int? timerMinutes,
    Map<GoalPeriod, int>? goals,
    bool? done,
    bool? archived,
    List<Session>? sessions,
  }) => Task(
    id: id,
    name: name ?? this.name,
    minutes: minutes ?? this.minutes,
    timerMinutes: timerMinutes ?? this.timerMinutes,
    goals: goals ?? this.goals,
    done: done ?? this.done,
    archived: archived ?? this.archived,
    legacyDaily: legacyDaily,
    sessions: sessions ?? this.sessions,
  );
}
