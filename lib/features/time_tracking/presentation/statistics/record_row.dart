import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/formatting/duration_format.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/statistics.dart';

class RecordRow extends StatelessWidget {
  final TimeRecord record;

  const RecordRow({super.key, required this.record});

  String _description(MaterialLocalizations dates) {
    final start = record.date;
    final date = dates.formatShortDate(start);
    if (record.isDailyTotal) return '$date  ·  Daily total';
    if (record.running) return '$date  ·  ${formatTime(start)} – Running';
    final end = record.end!;
    final endDate = DateUtils.isSameDay(start, end)
        ? ''
        : '${dates.formatShortDate(end)} ';
    return '$date  ·  ${formatTime(start)} – $endDate${formatTime(end)}';
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 4),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.line)),
    ),
    child: Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: record.running
              ? const Color(0xFFDDF7F0)
              : AppColors.lavender,
          child: Icon(
            record.running
                ? Icons.play_arrow_rounded
                : record.isDailyTotal
                ? Icons.calendar_today_outlined
                : Icons.schedule_rounded,
            color: record.running ? const Color(0xFF136E63) : AppColors.violet,
            size: 19,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                record.task.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _description(MaterialLocalizations.of(context)),
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          formatRecordDuration(record.duration),
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            fontFeatures: AppTheme.numbers,
          ),
        ),
      ],
    ),
  );
}
