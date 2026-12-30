import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:time_manager/app/time_manager_app.dart';
import 'package:time_manager/features/time_tracking/application/tracking_controller.dart';
import 'package:time_manager/features/time_tracking/data/preferences_tracking_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = PreferencesTrackingRepository(SharedPreferencesAsync());
  final controller = await TrackingController.load(repository);
  runApp(TimeManagerApp(controller: controller));
}
