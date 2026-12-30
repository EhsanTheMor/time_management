import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/presentation/dashboard/dashboard_page.dart';
import 'package:time_manager/features/time_tracking/view_model/tracking_view_model.dart';

class TimeManagerApp extends StatefulWidget {
  final TrackingViewModel viewModel;

  /// Takes ownership of [viewModel] for the lifetime of the application.
  const TimeManagerApp({super.key, required this.viewModel});

  @override
  State<TimeManagerApp> createState() => _TimeManagerAppState();
}

class _TimeManagerAppState extends State<TimeManagerApp> {
  late final AppLifecycleListener _lifecycle;
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _refresh());
  }

  void _refresh() => widget.viewModel.refreshTime();

  @override
  void didUpdateWidget(TimeManagerApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      oldWidget.viewModel.dispose();
    }
  }

  @override
  void dispose() {
    _ticker.cancel();
    _lifecycle.dispose();
    widget.viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Time Manager',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    home: DashboardPage(viewModel: widget.viewModel),
  );
}
