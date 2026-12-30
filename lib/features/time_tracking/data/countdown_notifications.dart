enum CountdownAlert { scheduled, delayed, disabled, failed }

/// The app can run only one timer, so there is only one pending alert.
abstract interface class CountdownNotifications {
  Future<void> requestPermissions();

  Future<CountdownAlert> schedule(String taskName, DateTime deadline);

  Future<void> cancel();
}
