import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/application/tracking_controller.dart';
import 'package:time_manager/features/time_tracking/presentation/dashboard/dashboard_page.dart';

class TimeManagerApp extends StatefulWidget {
  /// Takes ownership of [controller] for the lifetime of the application.
  const TimeManagerApp({super.key, required this.controller});

  final TrackingController controller;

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

  void _refresh() => widget.controller.refreshTime();

  @override
  void didUpdateWidget(TimeManagerApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.dispose();
    }
  }

  @override
  void dispose() {
    _ticker.cancel();
    _lifecycle.dispose();
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Time Manager',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    home: DashboardPage(controller: widget.controller),
  );
}
