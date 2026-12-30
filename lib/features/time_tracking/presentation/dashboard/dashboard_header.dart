import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/formatting/duration_format.dart';
import 'package:time_manager/core/theme/app_theme.dart';

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key, required this.today});
  final Duration today;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: AppColors.line)),
    ),
    alignment: Alignment.center,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 844),
      child: LayoutBuilder(
        builder: (context, box) {
          final narrow = box.maxWidth < 550;
          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: narrow ? 16 : 28,
              vertical: narrow ? 14 : 18,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.violet,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.av_timer_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'Time Manager',
                    style: TextStyle(
                      fontSize: narrow ? 18 : 21,
                      letterSpacing: -.6,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!narrow) ...[
                        const Icon(
                          Icons.schedule_rounded,
                          size: 20,
                          color: AppColors.violet,
                        ),
                        const SizedBox(width: 7),
                      ],
                      Flexible(
                        child: Wrap(
                          alignment: WrapAlignment.end,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: [
                            const Text(
                              'Today',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.muted,
                              ),
                            ),
                            Text(
                              formatDuration(today),
                              style: const TextStyle(
                                fontSize: 16,
                                fontFeatures: AppTheme.numbers,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
