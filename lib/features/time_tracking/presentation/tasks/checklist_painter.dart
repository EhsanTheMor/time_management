import 'package:material_ui/material_ui.dart';
import 'package:time_manager/core/painting/spark.dart';
import 'package:time_manager/core/theme/app_theme.dart';

class ChecklistPainter extends CustomPainter {
  const ChecklistPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void box(
      double x,
      double y,
      double w,
      double h,
      double radius,
      Color color,
    ) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          Radius.circular(radius),
        ),
        paint
          ..color = color
          ..style = PaintingStyle.fill,
      );
    }

    void check(double x, double y, double scale, Color color) {
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..relativeLineTo(4 * scale, 4 * scale)
          ..relativeLineTo(8 * scale, -9 * scale),
        paint
          ..color = color
          ..strokeWidth = 2.4 * scale
          ..style = PaintingStyle.stroke,
      );
    }

    canvas.drawOval(
      const Rect.fromLTWH(14, 20, 154, 108),
      paint..color = const Color(0xFFF2F0FF),
    );
    drawSpark(canvas, const Offset(27, 30), 10, const Color(0xFF8B72FE));
    drawSpark(canvas, const Offset(151, 47), 7, AppColors.violet);
    drawSpark(canvas, const Offset(30, 100), 6, const Color(0xFF50C6A6));
    canvas.save();
    canvas.translate(81, 65);
    canvas.rotate(-.18);
    box(-39, -49, 78, 100, 10, const Color(0xFFBDAFFA));
    canvas.rotate(.29);
    canvas.translate(7, -3);
    box(-40, -49, 80, 102, 10, const Color(0xFF7862DB));
    box(-37, -46, 74, 94, 8, Colors.white);
    box(-17, -54, 34, 14, 5, AppColors.violet);
    for (var i = 0; i < 3; i++) {
      final y = -22.0 + 22 * i;
      box(-25, y - 6, 13, 13, 4, AppColors.lavender);
      if (i < 2) check(-24, y, .8, AppColors.violet);
      box(-5, y - 3, i == 2 ? 19 : 30, 6, 3, const Color(0xFFC2B8F4));
    }
    canvas.restore();
    canvas.drawCircle(const Offset(125, 100), 25, paint..color = Colors.white);
    canvas.drawCircle(
      const Offset(125, 100),
      21,
      paint..color = AppColors.mint,
    );
    check(115, 100, 1.65, const Color(0xFF195850));
  }

  @override
  bool shouldRepaint(ChecklistPainter oldDelegate) => false;
}
