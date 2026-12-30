import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/formatting/duration_format.dart';
import 'package:time_manager/core/theme/app_theme.dart';
import 'package:time_manager/features/time_tracking/presentation/timer/night_sky_painter.dart';
import 'package:time_manager/features/time_tracking/presentation/timer/timer_dial.dart';

class TimerPanel extends StatelessWidget {
  const TimerPanel({
    super.key,
    required this.name,
    required this.minutes,
    required this.elapsed,
    required this.tracked,
    required this.running,
    required this.stopped,
    required this.onToggle,
    required this.notice,
  });
  final String name, notice;
  final int minutes;
  final Duration elapsed, tracked;
  final bool running, stopped;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final height = MediaQuery.sizeOf(context).height;
      final diameter = (height * .51)
          .clamp(215.0, 388.0)
          .clamp(0.0, (box.maxWidth - 44).clamp(0.0, double.infinity));
      final gap = height < 660 ? 16.0 : 30.0;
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
                        diameter: diameter,
                      ),
                    ),
                    SizedBox(height: gap + 10),
                    Center(
                      child: SizedBox(
                        width: 258,
                        child: FilledButton.icon(
                          onPressed: onToggle,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(120, 60),
                            foregroundColor: const Color(0xFF192543),
                            backgroundColor: running
                                ? const Color(0xFFFFADA5)
                                : AppColors.mint,
                            shape: const StadiumBorder(),
                            textStyle: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: Icon(
                            running
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded,
                            size: 30,
                          ),
                          label: Text(running ? 'Stop' : 'Start'),
                        ),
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
}
