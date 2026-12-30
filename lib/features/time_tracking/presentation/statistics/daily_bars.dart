import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/formatting/duration_format.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/statistics.dart';

class DailyBars extends StatelessWidget {
  final PeriodReport report;
  final bool weekly;
  final Color accent;
  final DateTime? selected;
  final ValueChanged<DateTime> onDay;

  const DailyBars({
    super.key,
    required this.report,
    required this.weekly,
    required this.accent,
    required this.selected,
    required this.onDay,
  });

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    final days = report.days;
    final peak = math.max(1, report.peak.inMicroseconds);
    return Column(
      children: [
        SizedBox(
          height: 66,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final entry in days)
                Expanded(
                  child: Tooltip(
                    message:
                        '${dates.formatMediumDate(entry.day)}  ·  ${formatRecordDuration(entry.time)}',
                    child: InkWell(
                      onTap: () => onDay(entry.day),
                      child: Container(
                        height: 66,
                        alignment: Alignment.bottomCenter,
                        decoration: BoxDecoration(
                          color: selected == entry.day
                              ? accent.withValues(alpha: .12)
                              : null,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: FractionallySizedBox(
                          widthFactor: weekly ? .56 : .68,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 32),
                            height: entry.time == Duration.zero
                                ? 3
                                : math.max(
                                    5.0,
                                    66 * entry.time.inMicroseconds / peak,
                                  ),
                            decoration: BoxDecoration(
                              color: entry.time == Duration.zero
                                  ? accent.withValues(alpha: .19)
                                  : selected == null || selected == entry.day
                                  ? accent
                                  : accent.withValues(alpha: .48),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        DefaultTextStyle(
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          child: SizedBox(
            height: 18,
            child: weekly
                ? Row(
                    children: [
                      for (final day in days)
                        Expanded(
                          child: Center(
                            child: Text(
                              dates.narrowWeekdays[day.day.weekday % 7],
                            ),
                          ),
                        ),
                    ],
                  )
                : LayoutBuilder(
                    builder: (context, box) => Stack(
                      children: [
                        for (final day in const [1, 7, 14, 21, 28])
                          Positioned(
                            left: ((day - .5) * box.maxWidth / days.length - 10)
                                .clamp(0.0, math.max(0.0, box.maxWidth - 20)),
                            width: 20,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('$day'),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}
