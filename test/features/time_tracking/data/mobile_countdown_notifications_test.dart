import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:time_manager/features/time_tracking/data/countdown_notifications.dart';
import 'package:time_manager/features/time_tracking/data/mobile_countdown_notifications.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dexterous.com/flutter/local_notifications');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  final deadline = DateTime.utc(2099, 5, 6, 12, 40);
  late bool enabled;
  late bool exact;

  setUp(() {
    enabled = true;
    exact = false;
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'checkPermissions' => {'isEnabled': enabled},
        'requestNotificationsPermission' ||
        'areNotificationsEnabled' => enabled,
        'canScheduleExactNotifications' ||
        'requestExactAlarmsPermission' => exact,
        'initialize' || 'requestPermissions' => true,
        'zonedSchedule' || 'cancel' => null,
        _ => throw StateError('Unexpected method ${call.method}'),
      };
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  Map<Object?, Object?> arguments(String method) =>
      calls.singleWhere((call) => call.method == method).arguments
          as Map<Object?, Object?>;

  for (final allow in [true, false]) {
    test('Android scheduling with exact alarm access set to $allow', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      final alerts = MobileCountdownNotifications.forDevice()!;
      expect(calls, isEmpty);
      await alerts.requestPermissions();
      expect(
        calls.map((call) => call.method),
        containsAllInOrder([
          'requestNotificationsPermission',
          'requestExactAlarmsPermission',
        ]),
      );
      exact = allow;
      final status = await alerts.schedule('Study', deadline);
      expect(status, allow ? CountdownAlert.scheduled : CountdownAlert.delayed);
      final request = arguments('zonedSchedule');
      expect(request['timeZoneName'], 'Etc/UTC');
      expect(request['scheduledDateTime'], '2099-05-06T12:40:00');
      expect(request['body'], 'Study');
      final options = request['platformSpecifics'] as Map<Object?, Object?>;
      expect(
        options['scheduleMode'],
        allow ? 'exactAllowWhileIdle' : 'inexactAllowWhileIdle',
      );
      await alerts.cancel();
      expect(arguments('cancel')['id'], request['id']);
    });
  }

  test(
    'Android notification denial skips alarm settings and scheduling',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      enabled = false;
      final alerts = MobileCountdownNotifications.forDevice()!;
      await alerts.requestPermissions();
      expect(await alerts.schedule('Read', deadline), CountdownAlert.disabled);
      expect(
        calls.map((call) => call.method),
        isNot(contains('requestExactAlarmsPermission')),
      );
      expect(
        calls.map((call) => call.method),
        isNot(contains('zonedSchedule')),
      );
    },
  );

  test('iOS restores without a prompt and requests alerts and sound on user action', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    IOSFlutterLocalNotificationsPlugin.registerWith();
    final alerts = MobileCountdownNotifications.forDevice()!;
    expect(await alerts.schedule('Study', deadline), CountdownAlert.scheduled);
    expect(
      calls.map((call) => call.method),
      isNot(contains('requestPermissions')),
    );
    expect(arguments('initialize')['requestAlertPermission'], false);
    expect(
      arguments('zonedSchedule')['scheduledDateTime'],
      '2099-05-06T12:40:00',
    );
    await alerts.requestPermissions();
    expect(arguments('requestPermissions')['alert'], true);
    expect(arguments('requestPermissions')['sound'], true);
    await alerts.cancel();
    expect(calls.last.method, 'cancel');
  });
}
