import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/formatting/duration_format.dart';
import 'package:time_manager/core/theme/app_theme.dart';

class TimerDial extends StatelessWidget {
  final Duration elapsed;
  final bool running;
  final double diameter;
  final bool stopped;
  final int? countdownMinutes;
  final bool finished;

  const TimerDial({
    super.key,
    required this.elapsed,
    required this.running,
    required this.diameter,
    required this.stopped,
    this.countdownMinutes,
    this.finished = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: diameter,
      height: diameter,
      child: FittedBox(
        child: CustomPaint(
          painter: _Dial(
            countdownMinutes == null
                ? (elapsed.inSeconds % 60) / 60
                : elapsed.inSeconds / (countdownMinutes! * 60),
          ),
          child: SizedBox.square(
            dimension: 276,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: 30,
                  right: 30,
                  top: 101,
                  height: 65,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatDuration(elapsed),
                      style: const TextStyle(
                        fontSize: 49,
                        letterSpacing: -1.5,
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontFeatures: AppTheme.numbers,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 172,
                  child: Text(
                    finished
                        ? 'FINISHED'
                        : countdownMinutes != null
                        ? 'TIME LEFT'
                        : running
                        ? 'FOCUSING'
                        : stopped
                        ? 'STOPPED'
                        : 'READY',
                    style: const TextStyle(
                      color: AppColors.mint,
                      letterSpacing: 2.6,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dial extends CustomPainter {
  final double fraction;

  const _Dial(this.fraction);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    canvas.translate(center.dx, center.dy);
    final stroke = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(
      Offset.zero,
      135,
      stroke
        ..color = const Color(0x557E78CB)
        ..strokeWidth = 4,
    );
    for (var i = 0; i < 60; i++) {
      final major = i % 5 == 0;
      stroke
        ..strokeWidth = major ? 2.6 : 1.5
        ..color = major ? const Color(0xFFBDB3FC) : const Color(0x888C82DB);
      canvas.drawLine(
        const Offset(0, -124),
        Offset(0, major ? -112 : -118),
        stroke,
      );
      canvas.rotate(math.pi / 30);
    }
    final angle = fraction * math.pi * 2;
    canvas.drawArc(
      const Rect.fromLTWH(-135, -135, 270, 270),
      -math.pi / 2,
      angle,
      false,
      stroke
        ..color = AppColors.mint
        ..strokeWidth = 4,
    );
    canvas.rotate(angle);
    canvas.drawCircle(
      const Offset(0, -135),
      11,
      Paint()..color = const Color(0x3388E7CA),
    );
    canvas.drawCircle(
      const Offset(0, -135),
      6,
      Paint()..color = AppColors.mint,
    );
  }

  @override
  bool shouldRepaint(_Dial oldDelegate) => fraction != oldDelegate.fraction;
}
