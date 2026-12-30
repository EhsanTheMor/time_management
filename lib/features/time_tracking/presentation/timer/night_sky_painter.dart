import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/painting/spark.dart';

class NightSkyPainter extends CustomPainter {
  const NightSkyPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 400, size.height / 464);
    final brush = Paint();
    final random = math.Random(20);
    for (var i = 0; i < 82; i++) {
      final x = random.nextDouble() * 400;
      final y = random.nextDouble() * 390;
      if ((Offset(x, y) - const Offset(200, 210)).distance < 150) continue;
      canvas.drawCircle(
        Offset(x, y),
        random.nextDouble() * 1.3 + .5,
        brush
          ..color = i.isEven
              ? const Color(0x77C4BFFF)
              : const Color(0x66FFFFFF),
      );
    }
    for (final point in const [
      Offset(52, 103),
      Offset(349, 70),
      Offset(365, 259),
      Offset(68, 296),
    ]) {
      drawSpark(canvas, point, 5, const Color(0xFFCAC5FF));
    }
    canvas.drawPath(
      Path()
        ..moveTo(0, 272)
        ..lineTo(72, 315)
        ..lineTo(103, 307)
        ..lineTo(203, 385)
        ..lineTo(296, 316)
        ..lineTo(322, 324)
        ..lineTo(400, 270)
        ..lineTo(400, 464)
        ..lineTo(0, 464)
        ..close(),
      brush..color = const Color(0xFF6253AE),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 298)
        ..quadraticBezierTo(65, 360, 120, 366)
        ..quadraticBezierTo(245, 407, 400, 315)
        ..lineTo(400, 464)
        ..lineTo(0, 464)
        ..close(),
      brush..color = const Color(0xFF453888),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, 350)
        ..cubicTo(110, 374, 184, 464, 400, 343)
        ..lineTo(400, 464)
        ..lineTo(0, 464)
        ..close(),
      brush..color = const Color(0xFF292456),
    );
    for (final x in [0, 14, 27, 40, 50, 359, 372, 389, 399]) {
      final y = 395 - (x - 200).abs() * .14;
      final h = random.nextDouble() * 40 + 34;
      for (var i = 0; i < 4; i++) {
        final w = h * (.1 + i * .04);
        final top = y - h + i * h * .21;
        canvas.drawPath(
          Path()
            ..moveTo(x.toDouble(), top)
            ..lineTo(x - w, top + h * .48)
            ..lineTo(x + w, top + h * .48)
            ..close(),
          brush,
        );
      }
    }
  }

  @override
  bool shouldRepaint(NightSkyPainter oldDelegate) => false;
}
