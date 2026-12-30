import 'dart:convert';

import 'package:time_manager/features/time_tracking/domain/session.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';

/// Compatibility boundary for time_manager.v1. IDs are the original list
/// positions. Durations and absolute timestamps are both stored in milliseconds.
abstract final class TrackingCodec {
  static String encode(TrackingState state) => jsonEncode({
    'items': [
      for (final task in state.tasks)
        {
          'name': task.name,
          'minutes': task.minutes,
          if (task.timerMinutes != null) 'timerMinutes': task.timerMinutes,
          if (task.goals.isNotEmpty)
            'goals': {
              for (final goal in task.goals.entries) goal.key.name: goal.value,
            },
          'done': task.done,
          'archived': task.archived,
          'daily': {
            for (final entry in task.legacyDaily.entries)
              _key(entry.key): entry.value.inMilliseconds,
          },
          if (task.sessions.isNotEmpty)
            'sessions': [
              for (final session in task.sessions)
                {
                  'start': session.start.millisecondsSinceEpoch,
                  'end': session.end.millisecondsSinceEpoch,
                },
            ],
        },
    ],
    'selected': state.selectedId,
    'started': state.startedAt?.millisecondsSinceEpoch,
    if (state.countdownEnd != null)
      'countdownEnd': state.countdownEnd!.millisecondsSinceEpoch,
    'paused': state.paused.inMilliseconds,
  });

  static TrackingState decode(String value) {
    final data = jsonDecode(value) as Map<String, dynamic>;
    final items = data['items'] as List<dynamic>;
    final started = data['started'] as int?;
    final end = data['countdownEnd'] as int?;
    final tasks = [
      for (final (id, item) in items.indexed)
        _task(id, item as Map<String, dynamic>),
    ];
    final selected = data['selected'] as int;
    final paused = Duration(milliseconds: data['paused'] as int);
    if (selected < 0 ||
        selected >= tasks.length ||
        tasks.first.done ||
        tasks.first.archived ||
        tasks[selected].done ||
        tasks[selected].archived ||
        paused.isNegative) {
      throw const FormatException('Invalid timer state');
    }
    if (end != null) {
      final minutes = tasks[selected].timerMinutes;
      if (started == null ||
          minutes == null ||
          end - started != Duration(minutes: minutes).inMilliseconds) {
        throw const FormatException('Invalid countdown');
      }
    }
    return TrackingState(
      tasks: tasks,
      selectedId: selected,
      countdownEnd: end == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(end),
      startedAt: started == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(started),
      paused: paused,
    );
  }

  static Task _task(int id, Map<String, dynamic> data) {
    final name = data['name'] as String;
    final minutes = data['minutes'] as int;
    final timerMinutes = data['timerMinutes'] as int?;
    final daily = data['daily'] as Map<String, dynamic>;
    final records = data['sessions'] as List<dynamic>? ?? const <dynamic>[];
    if (name.trim().isEmpty ||
        minutes < 0 ||
        minutes > Task.maxMinutes ||
        (timerMinutes != null &&
            (timerMinutes < 1 || timerMinutes > Task.maxMinutes)) ||
        daily.values.any((value) => (value as int) < 0)) {
      throw const FormatException('Invalid task data');
    }
    return Task(
      id: id,
      name: name,
      minutes: minutes,
      timerMinutes: timerMinutes,
      goals: _goals(data['goals']),
      done: data['done'] as bool,
      archived: data['archived'] as bool,
      sessions: [
        for (final record in records.cast<Map<String, dynamic>>())
          _session(record),
      ],
      legacyDaily: {
        for (final entry in daily.entries)
          _parseDay(entry.key): Duration(milliseconds: entry.value as int),
      },
    );
  }

  static Map<GoalPeriod, int> _goals(Object? data) {
    if (data == null) return const {};
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid task goals');
    }
    final goals = <GoalPeriod, int>{};
    for (final period in GoalPeriod.values) {
      if (!data.containsKey(period.name)) continue;
      final minutes = data[period.name];
      if (minutes is! int || minutes < 1 || minutes > Task.maxMinutes) {
        throw const FormatException('Invalid goal minutes');
      }
      goals[period] = minutes;
    }
    return goals;
  }

  static Session _session(Map<String, dynamic> record) {
    final start = DateTime.fromMillisecondsSinceEpoch(record['start'] as int);
    final end = DateTime.fromMillisecondsSinceEpoch(record['end'] as int);
    if (end.isBefore(start)) {
      throw const FormatException('End time cannot precede the start time');
    }
    return Session(start, end);
  }

  static String _key(DateTime day) => day.toIso8601String().split('T').first;

  static DateTime _parseDay(String value) {
    final day = DateTime.parse(value);
    if (_key(day) != value) throw const FormatException('Invalid calendar day');
    return day;
  }
}
