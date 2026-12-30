import 'package:shared_preferences/shared_preferences.dart';
import 'package:time_manager/features/time_tracking/data/task_repository.dart';
import 'package:time_manager/features/time_tracking/data/tracking_codec.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_state.dart';

final class PreferencesTaskRepository implements TaskRepository {
  static const _key = 'time_manager.v1';
  final SharedPreferencesAsync _preferences;

  PreferencesTaskRepository([SharedPreferencesAsync? preferences])
    : _preferences = preferences ?? SharedPreferencesAsync();

  @override
  Future<TrackingState> load() async {
    final value = await _preferences.getString(_key);
    return value == null
        ? TrackingState.initial()
        : TrackingCodec.decode(value);
  }

  @override
  Future<void> save(TrackingState state) =>
      _preferences.setString(_key, TrackingCodec.encode(state));
}
