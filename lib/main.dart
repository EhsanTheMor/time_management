import 'package:flutter/widgets.dart';
import 'package:time_manager/app/time_manager_app.dart';
import 'package:time_manager/features/time_tracking/data/mobile_countdown_notifications.dart';
import 'package:time_manager/features/time_tracking/data/preferences_task_repository.dart';
import 'package:time_manager/features/time_tracking/view_model/tracking_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = PreferencesTaskRepository();
  final viewModel = await TrackingViewModel.load(
    repository,
    notifications: MobileCountdownNotifications.forDevice(),
  );
  runApp(TimeManagerApp(viewModel: viewModel));
}
