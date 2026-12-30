import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/formatting/duration_format.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/presentation/timer/night_sky_painter.dart';
import 'package:time_manager/features/time_tracking/presentation/timer/timer_dial.dart';

class TimerPanel extends StatelessWidget {
  final String name, notice;
  final int minutes;
  final int? timerMinutes;
  final Duration elapsed, tracked;
  final bool running, stopped, countdown, finished;
  final VoidCallback? onToggle, onStartTimer;

  const TimerPanel({
    super.key,
    required this.name,
    required this.minutes,
    required this.timerMinutes,
    required this.countdown,
    required this.finished,
    required this.elapsed,
    required this.tracked,
    required this.running,
    required this.stopped,
    required this.onToggle,
    required this.onStartTimer,
    required this.notice,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final height = MediaQuery.sizeOf(context).height;
      final compact = height < 660;
      final diameter = (height * (compact ? .35 : .45))
          .clamp(180.0, 388.0)
          .clamp(0.0, (box.maxWidth - 44).clamp(0.0, double.infinity));
      final gap = compact ? 10.0 : 22.0;
      return Column(
        children: [
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF201D49),
                  Color(0xFF383078),
                  Color(0xFF7360C7),
                ],
              ),
            ),
            child: CustomPaint(
              painter: const NightSkyPainter(),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: gap + 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 25,
                        letterSpacing: -.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${formatDuration(tracked)} tracked${minutes > 0 ? '  ·  $minutes min planned' : ''}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFFE1DFFB),
                        fontFeatures: AppTheme.numbers,
                      ),
                    ),
                    SizedBox(height: gap),
                    Center(
                      child: TimerDial(
                        elapsed: elapsed,
                        running: running,
                        stopped: stopped,
                        countdownMinutes: countdown ? timerMinutes : null,
                        finished: finished,
                        diameter: diameter,
                      ),
                    ),
                    SizedBox(height: gap + 10),
                    Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: running ? 258 : 400,
                        ),
                        child: _controls(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (notice.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                notice,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted),
              ),
            ),
        ],
      );
    },
  );

  Widget _controls() {
    final style = FilledButton.styleFrom(
      minimumSize: const Size(0, 60),
      padding: const EdgeInsets.all(8),
      foregroundColor: const Color(0xFF192543),
      backgroundColor: running ? const Color(0xFFFFADA5) : AppColors.mint,
      shape: const StadiumBorder(),
      textStyle: TextStyle(
        fontSize: running ? 20 : 16,
        fontWeight: FontWeight.w700,
      ),
    );
    if (running) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: onToggle,
          style: style,
          icon: const Icon(Icons.stop_rounded, size: 30),
          label: const Text('Stop'),
        ),
      );
    }
    return Row(
      children: [
        Expanded(
          flex: 6,
          child: OutlinedButton.icon(
            onPressed: onStartTimer,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 60),
              padding: const EdgeInsets.all(8),
              foregroundColor: Colors.white,
              side: const BorderSide(color: Color(0xBBFFFFFF)),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            icon: const Icon(Icons.timer_outlined, size: 21),
            label: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Start timer', textAlign: TextAlign.center),
                if (timerMinutes != null)
                  Text(
                    '$timerMinutes min',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 5,
          child: FilledButton.icon(
            onPressed: onToggle,
            style: style,
            icon: const Icon(Icons.play_arrow_rounded, size: 25),
            label: const Text('Start'),
          ),
        ),
      ],
    );
  }
}
