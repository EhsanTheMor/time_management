# Time Manager

Open a task or General focus and press **Start**. Press **Stop** to save the session.
Browsing another task, going back or restarting the app keeps the timer running.
Starting another timer logs the current interval first. Starting a completed task
reopens it. Removing a task preserves its records.

Open **Statistics** from the floating button at the bottom of the task list or
the chart icon on the timer screen. The drawer shows Monday–Sunday weeks and
calendar months. Tap a bar for a day’s total or use the arrows to change periods.
The list below the charts always shows all records, newest first.

## Local development

Use a Flutter SDK with Dart 3.14.4 or a compatible later 3.x release.

```sh
flutter pub get
flutter run -d web-server --web-port=8080
```

Open the URL printed by Flutter. Reuse the same browser profile, hostname and port to
see previously saved web sessions. For other targets, check `flutter devices` and use
`flutter run -d <device-id>`.

## Where code lives

```text
lib/
  main.dart                     Connect the storage adapter and controller
  app/                          MaterialApp, lifecycle and timer refreshes
  core/                         Shared theme, duration format and painting
  features/time_tracking/
    domain/                     Tasks, session transitions and daily reports
    application/                Controller, storage status and repository interface
    data/                       SharedPreferences adapter and v1 codec
    presentation/
      dashboard/                Home page, daily total and statistics button
      tasks/                    Task list, editor and general focus shortcut
      timer/                    Task timer page, Start and Stop controls, dial and artwork
      statistics/               Bottom sheet, interactive charts and record list
test/features/time_tracking/    Tests by layer and in-memory repository
```

### How a timer change works

1. A widget calls a command on `TrackingController` with the task ID.
2. The controller reads the injected clock and applies the command to `Tracker`.
   The domain returns a new immutable snapshot. For example, switching tasks
   records the old interval before changing the active task.
3. The controller publishes the snapshot and queues a write through `TrackingRepository`.
   Only one write runs at a time. A later successful save includes any earlier failed edits.
4. During a session, the summary, timer and active row subscribe to the clock
   separately. Ticks update the display without saving or rebuilding the whole list.

### Adding a capability

- Keep rules that must change together in one domain operation. Add tests for it
  under `test/features/time_tracking/domain`. Domain code uses plain Dart.
- Bind user actions in the controller and keep rendering, navigation and dialogs
  in presentation. Use the injected clock to test time-dependent commands.
- To change persistence, implement `TrackingRepository` and inject it in `main.dart`.
  Keep storage keys, serialized data and plugin imports out of widgets.
- Give an independent feature its own directory under `lib/features/`. Add layers
  as needed. Keep reusable, feature-independent code in `core/`.

### Storage compatibility

The existing `time_manager.v1` record holds an ordered task list, the selected index,
the start timestamp and paused duration. Task zero is the general timer. The v1
codec derives IDs from list positions, so sort the displayed tasks separately.
Archive tasks to preserve IDs and history. Changing stored order or removing rows
requires a migration. The storage test includes an original-format example.

Existing `daily` values remain as historical totals with no invented timestamps.
New intervals go into each task’s optional `sessions` list as start and end
timestamps in milliseconds. Each session appears once in the record list. The
charts split intervals at local midnight and combine them with older totals.
A failed load switches to an in-memory session to protect the original record.
Data stays on this device or browser profile.

## Checks

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --no-web-resources-cdn
```
