import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:time_manager/features/time_tracking/data/preferences_task_repository.dart';
import 'package:time_manager/features/time_tracking/domain/session.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';

class _Preferences extends Fake implements SharedPreferencesAsync {
  final values = <String, String>{};

  @override
  Future<String?> getString(String key) async => values[key];

  @override
  Future<void> setString(String key, String value) async => values[key] = value;
}

void main() {
  late _Preferences prefs;
  late PreferencesTaskRepository repository;
  setUp(() {
    prefs = _Preferences();
    repository = PreferencesTaskRepository(prefs);
  });

  test('empty storage initializes the general timer without writing', () async {
    final state = await repository.load();
    expect(state.tasks.single.name, 'General focus');
    expect(state.selectedId, 0);
    expect(prefs.values, isEmpty);
  });

  test(
    'original v1 data reads and writes with identical fields and units',
    () async {
      const original = '''{
      "items":[
        {"name":"General focus","minutes":0,"done":false,"archived":false,"daily":{}},
        {"name":"Reading","minutes":25,"done":false,"archived":false,"daily":{"2026-05-14":120500}},
        {"name":"Walk","minutes":15,"done":true,"archived":true,"daily":{"2026-05-13":4532}}
      ],
      "selected":1, "started":null, "paused":120500
    }''';
      prefs.values['time_manager.v1'] = original;
      final loaded = await repository.load();
      expect(loaded.tasks[1].name, 'Reading');
      expect(loaded.tasks[1].goals, isEmpty);
      expect(loaded.tasks[loaded.selectedId].minutes, 25);
      expect(loaded.paused, const Duration(milliseconds: 120500));
      expect(
        loaded.tasks[2].legacyDaily[DateTime(2026, 5, 13)],
        const Duration(milliseconds: 4532),
      );
      await repository.save(loaded);
      expect(prefs.values.keys, ['time_manager.v1']);
      expect(jsonDecode(prefs.values.values.single), jsonDecode(original));
    },
  );

  test(
    'optional goals survive storage and can be cleared independently',
    () async {
      const goals = {
        GoalPeriod.daily: 20,
        GoalPeriod.weekly: 100,
        GoalPeriod.monthly: 450,
      };
      final task = Task(id: 1, name: 'Reading', goals: goals);
      await repository.save(
        TrackingState(tasks: [...TrackingState.initial().tasks, task]),
      );
      final loaded = await repository.load();
      expect(loaded.tasks[1].goals, goals);
      expect(loaded.tasks[1].goals.clear, throwsUnsupportedError);

      const weekly = {GoalPeriod.weekly: 90};
      await repository.save(
        TrackingState(
          tasks: [
            loaded.tasks.first,
            loaded.tasks[1].copyWith(goals: weekly),
          ],
        ),
      );
      expect((await repository.load()).tasks[1].goals, weekly);
    },
  );

  test('countdown deadline and task-specific presets round trip', () async {
    final start = DateTime(2026, 5, 31, 23, 30, 0, 125);
    final end = start.add(const Duration(minutes: 40));
    await repository.save(
      TrackingState(
        tasks: [
          ...TrackingState.initial().tasks,
          Task(id: 1, name: 'Read', minutes: 300, timerMinutes: 40),
          Task(id: 2, name: 'Write', timerMinutes: 15),
        ],
        selectedId: 1,
        startedAt: start,
        countdownEnd: end,
      ),
    );
    final state = await repository.load();
    expect(state.startedAt, start);
    expect(state.countdownEnd, end);
    expect(state.tasks.map((task) => task.timerMinutes), [null, 40, 15]);
    expect(state.tasks[1].minutes, 300);
    final json = jsonDecode(prefs.values.values.single) as Map<String, dynamic>;
    json['countdownEnd'] = start.millisecondsSinceEpoch;
    prefs.values['time_manager.v1'] = jsonEncode(json);
    await expectLater(repository.load(), throwsFormatException);
  });

  test('running and paused timers survive a restart', () async {
    final start = DateTime(2026, 5, 14, 12);
    final state = TrackingState(
      tasks: [
        ...TrackingState.initial().tasks,
        Task(id: 1, name: 'Reading', minutes: 25),
      ],
      selectedId: 1,
      startedAt: start,
    );
    await repository.save(state);
    final reopened = await repository.load();
    expect(reopened.tasks[reopened.selectedId].name, 'Reading');
    expect(reopened.startedAt, start);
    final later = start.add(const Duration(minutes: 12));
    await repository.save(
      TrackingState(
        tasks: [
          reopened.tasks.first,
          reopened.tasks[1].copyWith(sessions: [Session(start, later)]),
        ],
        selectedId: 1,
        paused: later.difference(start),
      ),
    );
    final paused = await repository.load();
    expect(paused.startedAt, isNull);
    expect(paused.paused, const Duration(minutes: 12));
    expect(paused.tasks[1].sessions.single.end, later);
  });

  test(
    'session times and separate intervals survive storage and restart',
    () async {
      final start = DateTime(2026, 5, 31, 23, 58, 25, 670);
      final end = start.add(const Duration(minutes: 5));
      final state = TrackingState(
        tasks: [
          Task(
            id: 0,
            name: 'General focus',
            sessions: [
              Session(start, end),
              Session(end, end.add(const Duration(seconds: 12))),
            ],
          ),
        ],
      );
      await repository.save(state);
      final reopened = await repository.load();
      final task = reopened.tasks.single;
      expect(task.sessions, hasLength(2));
      expect(task.sessions.first.start, start);
      expect(task.sessions.first.end, end);
      expect(task.sessions.last.start, end);
      expect(task.sessions.last.end, end.add(const Duration(seconds: 12)));
      expect(task.legacyDaily, isEmpty);
    },
  );

  test('invalid timer selection fails without replacing storage', () async {
    const bad = '{"items":[], "selected":5, "paused":0, "started":null}';
    prefs.values['time_manager.v1'] = bad;
    await expectLater(repository.load(), throwsFormatException);
    expect(prefs.values.values.single, bad);
  });

  test(
    'invalid stored tasks and sessions fail without replacing storage',
    () async {
      for (final invalid in [
        {'name': ' '},
        {'minutes': -1},
        {
          'goals': {'daily': 0},
        },
        {
          'goals': {'weekly': '60'},
        },
        {
          'goals': {'monthly': 100000},
        },
        {'done': true},
        {'archived': true},
        {
          'daily': {'2026-02-14': -1},
        },
        {
          'sessions': [
            {'start': 200, 'end': 100},
          ],
        },
      ]) {
        final original = jsonEncode({
          'items': [
            {
              'name': 'General focus',
              'minutes': 0,
              'done': false,
              'archived': false,
              'daily': <String, int>{},
              ...invalid,
            },
          ],
          'selected': 0,
          'started': null,
          'paused': 0,
        });
        prefs.values['time_manager.v1'] = original;
        await expectLater(repository.load(), throwsFormatException);
        expect(prefs.values.values.single, original);
      }
    },
  );
}
