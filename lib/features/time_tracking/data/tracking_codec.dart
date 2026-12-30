import 'dart:convert';

import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/time_interval.dart';
import 'package:time_manager/features/time_tracking/domain/time_session.dart';
import 'package:time_manager/features/time_tracking/domain/tracker.dart';

/// Compatibility boundary for time_manager.v1. IDs are the original list
/// positions. Durations and absolute timestamps are both stored in milliseconds.
abstract final class TrackingCodec {
  static String encode(Tracker tracker) => jsonEncode({
    'items': [
      for (final task in tracker.items)
        {
          'name': task.name,
          'minutes': task.minutes,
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
    'selected': tracker.selectedId,
    'started': tracker.startedAt?.millisecondsSinceEpoch,
    'paused': tracker.paused.inMilliseconds,
  });

  static Tracker decode(String value) {
    final data = jsonDecode(value) as Map<String, dynamic>;
    final items = data['items'] as List<dynamic>;
    final started = data['started'] as int?;
    return Tracker.restore(
      items: [
        for (final (id, item) in items.indexed)
          _task(id, item as Map<String, dynamic>),
      ],
      selectedId: data['selected'] as int,
      startedAt: started == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(started),
      paused: Duration(milliseconds: data['paused'] as int),
    );
  }

  static Task _task(int id, Map<String, dynamic> data) {
    final daily = data['daily'] as Map<String, dynamic>;
    return Task(
      id: id,
      name: data['name'] as String,
      minutes: data['minutes'] as int,
      done: data['done'] as bool,
      archived: data['archived'] as bool,
      sessions: [
        for (final record
            in (data['sessions'] as List<dynamic>? ?? const <dynamic>[])
                .cast<Map<String, dynamic>>())
          TimeSession(
            DateTime.fromMillisecondsSinceEpoch(record['start'] as int),
            DateTime.fromMillisecondsSinceEpoch(record['end'] as int),
          ),
      ],
      legacyDaily: {
        for (final entry in daily.entries)
          _parseDay(entry.key): Duration(milliseconds: entry.value as int),
      },
    );
  }

  static String _key(DateTime day) => day.toIso8601String().split('T').first;

  static DateTime _parseDay(String value) {
    final day = localDay(DateTime.parse(value));
    if (_key(day) != value) throw const FormatException('Invalid calendar day');
    return day;
  }
}
