import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:time_manager/features/time_tracking/data/preferences_tracking_repository.dart';
import 'package:time_manager/features/time_tracking/domain/tracker.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_reports.dart';

class _Preferences extends Fake implements SharedPreferencesAsync {
  final values = <String, String>{};
  @override
  Future<String?> getString(String key) async => values[key];
  @override
  Future<void> setString(String key, String value) async => values[key] = value;
}

void main() {
  late _Preferences prefs;
  late PreferencesTrackingRepository repository;
  setUp(() {
    prefs = _Preferences();
    repository = PreferencesTrackingRepository(prefs);
  });

  test('empty storage initializes the general timer without writing', () async {
    final state = await repository.load();
    expect(state.current.name, 'General focus');
    expect(state.tasks, isEmpty);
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
      expect(loaded.tasks.single.name, 'Reading');
      expect(loaded.current.minutes, 25);
      expect(loaded.paused, const Duration(milliseconds: 120500));
      expect(
        loaded.today(DateTime(2026, 5, 13)),
        const Duration(milliseconds: 4532),
      );
      await repository.save(loaded);
      expect(prefs.values.keys, ['time_manager.v1']);
      expect(jsonDecode(prefs.values.values.single), jsonDecode(original));
    },
  );

  test('running and paused timers survive a restart', () async {
    final start = DateTime(2026, 5, 14, 12);
    final state = Tracker()
        .add((name: 'Reading', minutes: 25), start)
        .start(start);
    await repository.save(state);
    final reopened = await repository.load();
    expect(reopened.current.name, 'Reading');
    final later = start.add(const Duration(minutes: 12));
    expect(reopened.elapsed(later), const Duration(minutes: 12));
    await repository.save(reopened.pause(later));
    final paused = await repository.load();
    expect(paused.running, isFalse);
    expect(
      paused.elapsed(later.add(const Duration(hours: 1))),
      const Duration(minutes: 12),
    );
    expect(paused.today(later), const Duration(minutes: 12));
  });

  test(
    'session times and separate intervals survive storage and restart',
    () async {
      final start = DateTime(2026, 5, 31, 23, 58, 25, 670);
      final end = start.add(const Duration(minutes: 5));
      final state = Tracker()
          .start(start)
          .finish(end)
          .start(end)
          .finish(end.add(const Duration(seconds: 12)));
      await repository.save(state);
      final reopened = await repository.load();
      expect(reopened.current.sessions, hasLength(2));
      expect(reopened.current.sessions.first.start, start);
      expect(reopened.current.sessions.first.end, end);
      expect(
        reopened.current.sessions.last.duration,
        const Duration(seconds: 12),
      );
      expect(reopened.current.total, const Duration(minutes: 5, seconds: 12));
      expect(reopened.current.legacyDaily, isEmpty);
    },
  );

  test('invalid timer selection fails without replacing storage', () async {
    const bad = '{"items":[], "selected":5, "paused":0, "started":null}';
    prefs.values['time_manager.v1'] = bad;
    await expectLater(repository.load(), throwsFormatException);
    expect(prefs.values.values.single, bad);
  });
}
