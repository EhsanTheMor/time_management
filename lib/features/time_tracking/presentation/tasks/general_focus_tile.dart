import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/formatting/duration_format.dart';
import 'package:time_manager/core/painting/spark.dart';
import 'package:time_manager/core/theme/app_theme.dart';

class GeneralFocusTile extends StatelessWidget {
  final String name;
  final Duration duration;
  final bool running;
  final VoidCallback onOpen;

  const GeneralFocusTile({
    super.key,
    required this.name,
    required this.duration,
    required this.running,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF292354), Color(0xFF443682), Color(0xFF7561C9)],
          ),
        ),
        child: CustomPaint(
          painter: const _Horizon(),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 26,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.timelapse_rounded,
                      size: 32,
                      color: AppColors.mint,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            running
                                ? 'Running  ·  ${formatDuration(duration)}'
                                : duration == Duration.zero
                                ? 'Open a quick timer'
                                : '${formatDuration(duration)} tracked',
                            style: TextStyle(
                              fontFeatures: AppTheme.numbers,
                              color: running
                                  ? AppColors.mint
                                  : const Color(0xFFE1DFFB),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const CircleAvatar(
                      radius: 21,
                      backgroundColor: AppColors.mint,
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 22,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Horizon extends CustomPainter {
  const _Horizon();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final sky = Paint();
    final random = math.Random(13);
    for (var n = 0; n < 42; n++) {
      final x = w * (.34 + .66 * random.nextDouble());
      canvas.drawCircle(
        Offset(x, h * random.nextDouble() * .87),
        .5 + random.nextDouble(),
        sky..color = const Color(0x6AEBE7FF),
      );
    }
    if (w > 425) {
      final moon = Offset(w * .73, h * .35);
      canvas.drawCircle(moon, 24, sky..color = const Color(0x18FFF2CA));
      canvas.drawCircle(moon, 16, sky..color = const Color(0xFFFFEDCC));
      drawSpark(canvas, Offset(w * .58, h * .27), 5, Colors.white);
      drawSpark(canvas, Offset(w * .84, h * .20), 4, Colors.white);
    }
    canvas.save();
    canvas.scale(w, h);
    canvas.drawPath(
      Path()
        ..moveTo(.23, 1)
        ..lineTo(.49, .69)
        ..lineTo(.56, .76)
        ..lineTo(.64, .46)
        ..lineTo(.74, .74)
        ..lineTo(.86, .37)
        ..lineTo(1, .81)
        ..lineTo(1, 1)
        ..close(),
      sky..color = const Color(0xFF7868C7),
    );
    canvas.drawPath(
      Path()
        ..moveTo(.34, 1)
        ..lineTo(.52, .83)
        ..lineTo(.59, .63)
        ..lineTo(.74, .87)
        ..lineTo(.79, .68)
        ..lineTo(.83, .72)
        ..lineTo(1, .26)
        ..lineTo(1, 1)
        ..close(),
      sky..color = const Color(0xFF493B8D),
    );
    canvas.drawPath(
      Path()
        ..moveTo(.22, 1)
        ..quadraticBezierTo(.5, .74, .66, .93)
        ..quadraticBezierTo(.79, 1, 1, .60)
        ..lineTo(1, 1)
        ..close(),
      sky..color = const Color(0xFF2A255A),
    );
    canvas.restore();
    for (var j = 0; j < 30; j++) {
      final x = w * (.77 + .24 * random.nextDouble());
      final base = h * (1.03 - (x / w - .77) * 1.12);
      final tree = (9 + 24 * random.nextDouble()) * (w < 440 ? 0.55 : 1.0);
      for (var k = 0; k < 3; k++) {
        final y = base - tree + tree * k * .23, half = tree * (.1 + k * .05);
        canvas.drawPath(
          Path()
            ..moveTo(x, y)
            ..lineTo(x - half, y + tree * .56)
            ..lineTo(x + half, y + tree * .56)
            ..close(),
          sky,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_Horizon oldDelegate) => false;
}
