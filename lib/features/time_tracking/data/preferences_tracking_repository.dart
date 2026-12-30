import 'package:shared_preferences/shared_preferences.dart';
import 'package:time_manager/features/time_tracking/application/tracking_repository.dart';
import 'package:time_manager/features/time_tracking/data/tracking_codec.dart';
import 'package:time_manager/features/time_tracking/domain/tracker.dart';

final class PreferencesTrackingRepository implements TrackingRepository {
  PreferencesTrackingRepository(this._preferences);

  static const _key = 'time_manager.v1';
  final SharedPreferencesAsync _preferences;

  @override
  Future<Tracker> load() async {
    final value = await _preferences.getString(_key);
    return value == null ? Tracker() : TrackingCodec.decode(value);
  }

  @override
  Future<void> save(Tracker snapshot) =>
      _preferences.setString(_key, TrackingCodec.encode(snapshot));
}
