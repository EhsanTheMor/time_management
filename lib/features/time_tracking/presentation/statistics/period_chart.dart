import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/formatting/duration_format.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/presentation/statistics/daily_bars.dart';
import 'package:time_manager/features/time_tracking/view_model/queries/statistics.dart';

class PeriodChart extends StatefulWidget {
  final Statistics data;
  final Period period;
  final DateTime now;

  const PeriodChart({
    super.key,
    required this.data,
    required this.period,
    required this.now,
  });

  @override
  State<PeriodChart> createState() => _PeriodChartState();
}

class _PeriodChartState extends State<PeriodChart>
    with AutomaticKeepAliveClientMixin {
  int _offset = 0;
  DateTime? _selected;

  @override
  bool get wantKeepAlive => true;

  void _move(int delta) => setState(() {
    _offset += delta;
    _selected = null;
  });

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final dates = MaterialLocalizations.of(context);
    final week = widget.period == Period.week;
    final title = week ? 'week' : 'month';
    final report = widget.data.report(
      widget.period,
      widget.now,
      offset: _offset,
    );
    final first = report.days.first.day;
    final last = report.days.last.day;
    final chosen = report.days
        .where((entry) => entry.day == _selected)
        .firstOrNull;
    final range = switch (widget.period) {
      Period.month => dates.formatMonthYear(first),
      Period.week when first.year != last.year =>
        '${dates.formatShortDate(first)} – ${dates.formatShortDate(last)}',
      Period.week =>
        '${dates.formatShortMonthDay(first)} – ${dates.formatShortDate(last)}',
    };
    final accent = week ? AppColors.violet : const Color(0xFF147D70);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: week ? const Color(0xFFF4F2FF) : const Color(0xFFEBF9F6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _offset == 0
                      ? 'This $title'
                      : week
                      ? 'Weekly'
                      : 'Monthly',
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              _arrow(
                'Previous $title',
                Icons.chevron_left_rounded,
                () => _move(-1),
              ),
              _arrow(
                'Next $title',
                Icons.chevron_right_rounded,
                _offset == 0 ? null : () => _move(1),
              ),
            ],
          ),
          Text(
            formatRecordDuration(report.total),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.numbers,
              letterSpacing: -.5,
            ),
          ),
          Text(
            chosen == null
                ? range
                : '${dates.formatMediumDate(chosen.day)}  ·  ${formatRecordDuration(chosen.time)}',
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 14),
          DailyBars(
            report: report,
            weekly: week,
            accent: accent,
            selected: _selected,
            onDay: (day) =>
                setState(() => _selected = day == _selected ? null : day),
          ),
        ],
      ),
    );
  }

  Widget _arrow(String tooltip, IconData icon, VoidCallback? action) =>
      IconButton(
        tooltip: tooltip,
        onPressed: action,
        constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 22),
      );
}
