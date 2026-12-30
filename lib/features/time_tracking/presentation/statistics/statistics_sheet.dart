import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/presentation/statistics/period_chart.dart';
import 'package:time_manager/features/time_tracking/presentation/statistics/record_row.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/statistics.dart';
import 'package:time_manager/features/time_tracking/view_model/tracking_view_model.dart';

class StatisticsSheet extends StatelessWidget {
  final TrackingViewModel viewModel;

  const StatisticsSheet({super.key, required this.viewModel});

  static Future<void> show(BuildContext context, TrackingViewModel viewModel) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        constraints: const BoxConstraints(maxWidth: 900),
        backgroundColor: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (_) => StatisticsSheet(viewModel: viewModel),
      );

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .9,
      minChildSize: .36,
      maxChildSize: .98,
      builder: (context, scrollController) => SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD4D1E2),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 6, 10, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Statistics', style: AppTheme.heading),
                  ),
                  IconButton(
                    tooltip: 'Close statistics',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: viewModel,
                builder: (context, _) {
                  final data = viewModel.statistics;
                  return ValueListenableBuilder(
                    valueListenable: viewModel.now,
                    builder: (context, now, _) {
                      final live = data.current(now);
                      final count =
                          data.records.length + (live == null ? 0 : 1);
                      return ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                        itemCount: count + 2,
                        itemBuilder: (context, index) {
                          if (index == 0) return _charts(data, now);
                          if (index == 1) return _recordsHeading(count);
                          final row = index - 2;
                          final record = live != null && row == 0
                              ? live
                              : data.records[row - (live == null ? 0 : 1)];
                          return RecordRow(record: record);
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _charts(Statistics data, DateTime now) => LayoutBuilder(
    builder: (context, box) {
      final weekly = PeriodChart(data: data, period: Period.week, now: now);
      final monthly = PeriodChart(data: data, period: Period.month, now: now);
      if (box.maxWidth < 640 ||
          MediaQuery.textScalerOf(context).scale(16) > 20) {
        return Column(children: [weekly, const SizedBox(height: 12), monthly]);
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: weekly),
          const SizedBox(width: 16),
          Expanded(child: monthly),
        ],
      );
    },
  );

  Widget _recordsHeading(int count) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 24, 4, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'All records',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.4,
                ),
              ),
            ),
            Text(
              '$count',
              style: const TextStyle(color: AppColors.muted, fontSize: 15),
            ),
          ],
        ),
        if (count == 0)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'Start a task timer to see your records here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted),
            ),
          ),
      ],
    ),
  );
}
