import 'package:flutter/foundation.dart';
import 'package:time_manager/features/time_tracking/data/countdown_notifications.dart';
import 'package:time_manager/features/time_tracking/data/task_repository.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';
import 'package:time_manager/features/time_tracking/view_model/commands/timer_commands.dart';
import 'package:time_manager/features/time_tracking/view_model/commands/tracking_command.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/statistics.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/task_queries.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/time_interval.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/timer_status.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/tracking_reports.dart';

export 'package:time_manager/features/time_tracking/data/countdown_notifications.dart'
    show CountdownAlert;

enum StorageStatus { ready, readFailed, writeFailed }

/// Commands publish immutable snapshots immediately. Only state transitions
/// trigger writes. Clock ticks notify a separate set of listeners.
final class TrackingViewModel extends ChangeNotifier {
  final TaskRepository _repository;
  final CountdownNotifications? _notifications;
  final DateTime Function() _clock;
  final ValueNotifier<DateTime> _now;

  TrackingState _state;
  StorageStatus _storage;
  Future<void> _pending = Future.value();
  Future<void> _pendingAlerts = Future.value();
  CountdownAlert? _alert;
  int? _finishedTaskId;
  bool _disposed = false;

  TrackingReports? _reports;
  Statistics? _statistics;

  TrackingReports get reports => _reports ??= TrackingReports(_state);
  Statistics get statistics => _statistics ??= Statistics(reports);
  TimerStatus get timer => reports.timer;
  StorageStatus get storage => _storage;
  ValueListenable<DateTime> get now => _now;
  Future<void> get pendingWrites => _pending;
  Future<void> get pendingAlerts => _pendingAlerts;
  bool get supportsAlerts => _notifications != null;
  CountdownAlert? get alert => _alert;
  int? get finishedTaskId => _finishedTaskId;

  TrackingViewModel._(
    this._repository,
    this._notifications,
    this._clock,
    this._state,
    this._storage,
  ) : _now = ValueNotifier(_clock());

  static Future<TrackingViewModel> load(
    TaskRepository repository, {
    CountdownNotifications? notifications,
    DateTime Function() clock = DateTime.now,
  }) async {
    TrackingState state;
    try {
      state = await repository.load();
    } catch (_) {
      // Allow an in-memory session without overwriting the unreadable snapshot.
      return TrackingViewModel._(
        repository,
        notifications,
        clock,
        TrackingState.initial(),
        StorageStatus.readFailed,
      );
    }
    final model = TrackingViewModel._(
      repository,
      notifications,
      clock,
      state,
      StorageStatus.ready,
    );
    if (state.countdownEnd != null) {
      model.refreshTime();
      if (model._state.countdownEnd != null) {
        model._updateAlert(cancelPrevious: false);
      }
    }
    return model;
  }

  T query<T>(TrackingQuery<T> query) => query.read(_state);

  void refreshTime() {
    final next = _clock();
    final end = _state.countdownEnd;
    if (end != null && !next.isBefore(end)) {
      _apply(const FinishTimer(), next);
      return;
    }
    if (_state.startedAt != null || localDay(next) != localDay(_now.value)) {
      _now.value = next;
    }
  }

  void execute(TrackingCommand command) => _apply(command, _clock());

  void _apply(TrackingCommand command, DateTime time) {
    final previousEnd = _state.countdownEnd;
    final expired = previousEnd != null && !time.isBefore(previousEnd);
    var next = command.apply(_state, time);
    // A command can arrive after expiry but before the next clock tick.
    if (expired && next.countdownEnd == previousEnd) {
      next = const FinishTimer().apply(next, time);
    }
    if (identical(next, _state)) return;
    if (next.startedAt != null) {
      _finishedTaskId = null;
    } else if (expired) {
      _finishedTaskId = _state.selectedId;
    }
    final alertChanged =
        previousEnd != next.countdownEnd ||
        (next.countdownEnd != null &&
            (next.selectedId != _state.selectedId ||
                next.tasks[next.selectedId].name !=
                    _state.tasks[_state.selectedId].name));
    _state = next;
    _reports = null;
    _statistics = null;
    if (alertChanged) {
      // Never dismiss the notification when the countdown ends naturally.
      _updateAlert(cancelPrevious: previousEnd != null && !expired);
    }
    if (_storage != StorageStatus.readFailed) {
      _pending = _pending.then((_) => _save(next));
    }
    _now.value = time;
    notifyListeners();
  }

  /// Request access only when the user starts a countdown.
  Future<void> requestTimerAccess() async {
    try {
      await _notifications?.requestPermissions();
    } catch (_) {
      // Schedule with the access actually available, even if a prompt failed.
    }
  }

  void _updateAlert({required bool cancelPrevious}) {
    _alert = null;
    final notifications = _notifications;
    final deadline = _state.countdownEnd;
    if (notifications == null || (!cancelPrevious && deadline == null)) return;

    // Serialize replacement and cancellation independently of storage writes.
    _pendingAlerts = _pendingAlerts.then((_) async {
      CountdownAlert? result;
      try {
        if (cancelPrevious) await notifications.cancel();
        if (deadline == null ||
            _state.countdownEnd != deadline ||
            !deadline.isAfter(_clock())) {
          return;
        }
        result = await notifications.schedule(
          _state.tasks[_state.selectedId].name,
          deadline,
        );
      } catch (_) {
        result = CountdownAlert.failed;
      }
      if (!_disposed && _state.countdownEnd == deadline) {
        _alert = result;
        notifyListeners();
      }
    });
  }

  Future<void> _save(TrackingState snapshot) async {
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
