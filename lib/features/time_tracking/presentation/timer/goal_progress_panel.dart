import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/domain/task.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/tracking_reports.dart';

class GoalProgressPanel extends StatelessWidget {
  final List<GoalProgress> goals;

  const GoalProgressPanel({super.key, required this.goals});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 16, bottom: 8),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Time goals',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        for (final goal in goals) ...[
          const SizedBox(height: 14),
          _progress(goal),
        ],
      ],
    ),
  );

  Widget _progress(GoalProgress goal) {
    final label = switch (goal.period) {
      GoalPeriod.daily => 'Today',
      GoalPeriod.weekly => 'This week',
      GoalPeriod.monthly => 'This month',
    };
    final color = goal.reached ? const Color(0xFF147D70) : AppColors.violet;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Wrap(
              spacing: 5,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (goal.reached)
                  Icon(Icons.check_circle_rounded, size: 16, color: color),
              ],
            ),
            Text(
              '${goal.tracked.inMinutes} / ${goal.targetMinutes} min',
              style: TextStyle(
                color: color,
                fontFeatures: AppTheme.numbers,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: goal.fraction,
          minHeight: 6,
          borderRadius: BorderRadius.circular(4),
          color: color,
          backgroundColor: AppColors.lavender,
          semanticsLabel: goal.reached ? '$label goal reached' : '$label goal',
        ),
      ],
    );
  }
}
