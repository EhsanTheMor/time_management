# Arvand

Open a task or General focus and press **Start**. Press **Stop** to save the session.
Browsing another task, going back or restarting the app keeps the timer running.
Starting another timer logs the current interval first. Starting a completed task
reopens it. Removing a task preserves its records.

For a countdown, tap **Start timer**. The first time, enter whole minutes and
tap **Save & start**. Later taps start the saved duration immediately. Use the
gear at the bottom right to change a task’s duration without starting it.
Both modes show a single **Stop** button while running. Stopping early or switching tasks saves
only elapsed time. A completed countdown saves the requested duration, even if
the app resumes or reopens much later.

On Android and iOS, allow notifications when you start the countdown to receive
a lock-screen alert. Android may also ask for alarms and reminders access.
Without it the alert can arrive late. A powered-off phone cannot alert until
it is back on. The app uses the saved deadline to record the session either way.

When creating or editing a task, enter an optional total estimate and any daily,
weekly or monthly goals in minutes. Clear a field to remove that target.
The timer shows live progress for today, the Monday–Sunday week and the calendar
month. Reaching a goal leaves the timer running.

Open **Statistics** from the floating button at the bottom of the task list or
the chart icon on the timer screen. The drawer shows Monday–Sunday weeks and
calendar months. Tap a bar for a day’s total or use the arrows to change periods.
The list below the charts always shows all records, newest first.

## Local development

Use a Flutter SDK with Dart 3.14.4 or a compatible later 3.x release.
Android builds require Android SDK Platform 37 or later.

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
  main.dart                     Inject TaskRepository into TrackingViewModel
  app/                          MaterialApp, lifecycle and timer refreshes
  core/                         Shared theme, duration format and painting
  features/time_tracking/
    domain/                     Immutable Task, Session and TrackingState models
    view_model/
      tracking_view_model.dart  Execute commands, answer queries and notify widgets
      commands/                 Add, edit, complete, delete, restore and time tasks
      queries/                  List tasks, read timers and calculate statistics
    data/                       Task storage, v1 codec and local notification adapter
    presentation/
      dashboard/                Home page, daily total and statistics button
      tasks/                    Task list, editor and general focus shortcut
      timer/                    Timer page, controls, dial and artwork
      statistics/               Bottom sheet, interactive charts and record list
test/features/time_tracking/    Tests by layer and in-memory repository
```

### Commands and queries

Widgets send commands and read results through `TrackingViewModel`.

```dart
viewModel.execute(const AddTask(TaskDetails(
  name: 'Read',
  goals: {GoalPeriod.daily: 25, GoalPeriod.weekly: 125},
)));
final tasks = viewModel.query(const ListTasks(done: false));
viewModel.execute(DeleteTask(tasks.last.id));
```

A command produces a new `TrackingState`. The view model publishes it immediately
and queues one save. Switching timers saves the previous session and the new start
time together. A later successful save includes any earlier failed edits.

Queries read the current state without saving or notifying listeners. The clock
updates live durations separately so the task list stays still between edits.

### Changing storage

Implement `TaskRepository.load` and `save` in `data/` and inject the implementation
in `main.dart`. The app currently uses `PreferencesTaskRepository`. A SQLite or
remote implementation can use the same interface.

### Storage compatibility

The existing `time_manager.v1` record holds an ordered task list, the selected index,
the start timestamp and paused duration. Task zero is the general timer. The v1
codec derives IDs from list positions, so sort the displayed tasks separately.
Optional `timerMinutes` values store each task’s preset. The optional
`countdownEnd` timestamp marks a running countdown in milliseconds since epoch.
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
