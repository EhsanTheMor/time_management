import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/time_session.dart';

/// A single snapshot keeps task changes and timer transitions atomic.
/// The built-in general timer is always first. User tasks retain their IDs
/// when archived so history and undo refer to the same task.
final class Tracker {
  factory Tracker() =>
      Tracker.restore(items: [Task(id: 0, name: 'General focus')]);

  factory Tracker.restore({
    required List<Task> items,
    int selectedId = 0,
    DateTime? startedAt,
    Duration paused = Duration.zero,
  }) {
    if (items.isEmpty ||
        selectedId < 0 ||
        selectedId >= items.length ||
        !items.first.selectable ||
        !items[selectedId].selectable ||
        paused.isNegative) {
      throw const FormatException('Invalid timer state');
    }
    for (var i = 0; i < items.length; i++) {
      if (items[i].id != i) throw const FormatException('Invalid task ID');
    }
    return Tracker._(List.unmodifiable(items), selectedId, startedAt, paused);
  }

  const Tracker._(this.items, this.selectedId, this.startedAt, this.paused);

  final List<Task> items;
  final int selectedId;
  final DateTime? startedAt;
  final Duration paused;

  Task get current => items[selectedId];
  Iterable<Task> get tasks => items.skip(1).where((task) => !task.archived);
  bool get running => startedAt != null;
  bool get hasSession => running || paused > Duration.zero;

  Duration activeTime(DateTime now) {
    final start = startedAt;
    return start == null || now.isBefore(start)
        ? Duration.zero
        : now.difference(start);
  }

  Duration elapsed(DateTime now) => paused + activeTime(now);

  Tracker start(DateTime now) =>
      running ? this : Tracker._(items, selectedId, now, paused);

  Tracker pause(DateTime now) {
    final start = startedAt;
    if (start == null) return this;
    final session = TimeSession(start, now.isBefore(start) ? start : now);
    return Tracker._(
      _replacing(current.copyWith(session: session)),
      selectedId,
      null,
      elapsed(now),
    );
  }

  Tracker finish(DateTime now) =>
      Tracker._(pause(now).items, selectedId, null, Duration.zero);

  Tracker select(int id, DateTime now) {
    if (id == selectedId) return this;
    if (!items[id].selectable) throw StateError('Task is no longer active');
    return Tracker._(finish(now).items, id, null, Duration.zero);
  }

  Tracker toggleTimer(int id, DateTime now) {
    if (running && selectedId == id) return finish(now);
    final next = items[id].done ? toggleCompletion(id, now) : this;
    return next.select(id, now).start(now);
  }

  Tracker add(TaskDetails details, DateTime now, {bool selectNew = false}) {
    final task = Task(
      id: items.length,
      name: details.name,
      minutes: details.minutes,
    );
    final next = Tracker._(
      List.unmodifiable([...items, task]),
      selectedId,
      startedAt,
      paused,
    );
    return selectNew || (selectedId == 0 && !hasSession)
        ? next.select(task.id, now)
        : next;
  }

  Tracker edit(int id, TaskDetails details) =>
      _update(_userTask(id).copyWith(details: details));

  Tracker toggleCompletion(int id, DateTime now) {
    // Commit the running interval before copying the task's recorded time.
    final next = selectedId == id ? select(0, now) : this;
    final task = next._userTask(id);
    return next._update(task.copyWith(done: !task.done));
  }

  Tracker archive(int id, DateTime now) {
    final next = selectedId == id ? select(0, now) : this;
    return next._update(next._userTask(id).copyWith(archived: true));
  }

  Tracker unarchive(int id) => _update(_userTask(id).copyWith(archived: false));

  Task _userTask(int id) {
    if (id == 0) throw StateError('The general timer is permanent');
    return items[id];
  }

  List<Task> _replacing(Task task) =>
      List.unmodifiable(List<Task>.of(items)..[task.id] = task);

  Tracker _update(Task task) =>
      Tracker._(_replacing(task), selectedId, startedAt, paused);
}
