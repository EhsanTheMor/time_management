import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:time_manager/features/time_tracking/data/countdown_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

final class MobileCountdownNotifications implements CountdownNotifications {
  static const _id = 1;
  static const _settings = InitializationSettings(
    android: AndroidInitializationSettings('ic_timer_notification'),
    iOS: DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    ),
  );
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'task_countdowns',
      'Task timers',
      channelDescription: 'Alerts when a task timer finishes',
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.alarm,
    ),
    iOS: DarwinNotificationDetails(presentSound: true, presentBanner: true),
  );

  final _plugin = FlutterLocalNotificationsPlugin();
  late final _ready = _plugin.initialize(settings: _settings);
  bool _askedForExact = false;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();
  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  static CountdownNotifications? forDevice() {
    if (kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.iOS => MobileCountdownNotifications(),
      _ => null,
    };
  }

  @override
  Future<void> requestPermissions() async {
    await _ready;
    final android = _android;
    if (android == null) {
      await _ios?.requestPermissions(alert: true, sound: true);
      return;
    }
    if (await android.requestNotificationsPermission() != true) return;
    // Avoid repeatedly sending users who declined to Android's settings.
    if (!_askedForExact &&
        await android.canScheduleExactNotifications() != true) {
      _askedForExact = true;
      await android.requestExactAlarmsPermission();
    }
  }

  @override
  Future<CountdownAlert> schedule(String taskName, DateTime deadline) async {
    await _ready;
    final android = _android;
    final enabled = android == null
        ? (await _ios?.checkPermissions())?.isEnabled
        : await android.areNotificationsEnabled();
    if (enabled != true) return CountdownAlert.disabled;
    final exact =
        android == null ||
        await android.canScheduleExactNotifications() == true;
    await _plugin.zonedSchedule(
      id: _id,
      title: 'Timer finished',
      body: taskName,
      scheduledDate: tz.TZDateTime.from(deadline, tz.UTC),
      notificationDetails: _details,
      androidScheduleMode: exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return exact ? CountdownAlert.scheduled : CountdownAlert.delayed;
  }

  @override
  Future<void> cancel() async {
    await _ready;
    await _plugin.cancel(id: _id);
  }
}
