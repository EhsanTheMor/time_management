import 'package:flutter/foundation.dart';
import 'package:time_manager/features/time_tracking/application/tracking_repository.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/domain/time_interval.dart';
import 'package:time_manager/features/time_tracking/domain/tracker.dart';

enum StorageStatus { ready, readFailed, writeFailed }

/// Commands publish immutable snapshots immediately. Only state transitions
/// trigger writes. Clock ticks notify a separate set of listeners.
final class TrackingController extends ChangeNotifier {
  TrackingController._(
    this._repository,
    this._clock,
    this._state,
    this._storage,
  ) : _now = ValueNotifier(_clock());

  static Future<TrackingController> load(
    TrackingRepository repository, {
    DateTime Function() clock = DateTime.now,
  }) async {
    try {
      final state = await repository.load();
      return TrackingController._(
        repository,
        clock,
        state,
        StorageStatus.ready,
      );
    } catch (_) {
      // Allow an in-memory session without overwriting the unreadable snapshot.
      return TrackingController._(
        repository,
        clock,
        Tracker(),
        StorageStatus.readFailed,
      );
    }
  }

  final TrackingRepository _repository;
  final DateTime Function() _clock;
  final ValueNotifier<DateTime> _now;

  Tracker _state;
  StorageStatus _storage;
  Future<void> _pending = Future.value();
  bool _disposed = false;

  Tracker get state => _state;
  StorageStatus get storage => _storage;
  ValueListenable<DateTime> get now => _now;
  Future<void> get pendingWrites => _pending;

  void refreshTime() {
    final next = _clock();
    if (_state.running || localDay(next) != localDay(_now.value)) {
      _now.value = next;
    }
  }

  void add(TaskDetails details, {bool selectNew = false}) =>
      _change((time) => _state.add(details, time, selectNew: selectNew));

  void edit(int id, TaskDetails details) =>
      _change((_) => _state.edit(id, details));

  void toggleCompletion(int id) =>
      _change((time) => _state.toggleCompletion(id, time));

  void archive(int id) => _change((time) => _state.archive(id, time));

  void unarchive(int id) => _change((_) => _state.unarchive(id));
  
  void toggleTimer(int id) => _change((time) => _state.toggleTimer(id, time));

  void _change(Tracker Function(DateTime) action) {
    final time = _clock();
    final next = action(time);
    if (identical(next, _state)) return;
    _state = next;
    if (_storage != StorageStatus.readFailed) {
      _pending = _pending.then((_) => _save(next));
    }
    _now.value = time;
    notifyListeners();
  }

  Future<void> _save(Tracker snapshot) async {
    var result = StorageStatus.ready;
    try {
      await _repository.save(snapshot);
    } catch (_) {
      result = StorageStatus.writeFailed;
    }
    if (!_disposed && result != _storage) {
      _storage = result;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _now.dispose();
    super.dispose();
  }
}
