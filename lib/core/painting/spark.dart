import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

void drawSpark(Canvas canvas, Offset p, double r, Color color) {
  canvas.save();
  canvas.translate(p.dx, p.dy);
  final path = Path()..moveTo(0, -r);
  for (var i = 0; i < 4; i++) {
    final angle = i * math.pi / 2;
    path.quadraticBezierTo(
      .16 * r * (math.cos(angle) + math.sin(angle)),
      .16 * r * (math.sin(angle) - math.cos(angle)),
      r * math.cos(angle),
      r * math.sin(angle),
    );
  }
  canvas.drawPath(path, Paint()..color = color);
  canvas.restore();
}
