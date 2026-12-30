import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/application/tracking_controller.dart';
import 'package:time_manager/features/time_tracking/domain/tracking_reports.dart';
import 'package:time_manager/features/time_tracking/presentation/dashboard/dashboard_header.dart';
import 'package:time_manager/features/time_tracking/presentation/statistics/statistics_sheet.dart';
import 'package:time_manager/features/time_tracking/presentation/tasks/task_board.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.controller});
  final TrackingController controller;

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => StatisticsSheet.show(context, controller),
      backgroundColor: AppColors.violet,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: const StadiumBorder(),
      icon: const Icon(Icons.bar_chart_rounded, size: 26),
      label: const Text(
        'Statistics',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final warning = switch (controller.storage) {
            StorageStatus.ready => null,
            StorageStatus.readFailed => 'Local storage unavailable. Changes will only last for this visit.',
            StorageStatus.writeFailed =>
              'Changes could not be saved. Check your device storage.',
          };
          return Column(
            children: [
              ValueListenableBuilder(
                valueListenable: controller.now,
                builder: (context, now, _) =>
                    DashboardHeader(today: controller.state.today(now)),
              ),
              if (warning != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    warning,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 844),
                    child: TaskBoard(controller: controller),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
