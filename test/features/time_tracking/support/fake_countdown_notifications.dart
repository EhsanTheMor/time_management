import 'package:time_manager/features/time_tracking/data/countdown_notifications.dart';

class FakeCountdownNotifications implements CountdownNotifications {
  int requests = 0;
  int cancellations = 0;
  final scheduled = <({String name, DateTime end})>[];
  CountdownAlert status = CountdownAlert.scheduled;
  bool fail = false;

  @override
  Future<void> requestPermissions() async {
    requests++;
  }

  @override
  Future<CountdownAlert> schedule(String taskName, DateTime deadline) async {
    if (fail) throw StateError('Unavailable');
    scheduled.add((name: taskName, end: deadline));
    return status;
  }

  @override
  Future<void> cancel() async {
    cancellations++;
  }
}
