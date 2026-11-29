import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'motion.dart';

/// Code-drawn timber joinery keeps illustrations crisp at any display density.
class TimberPanel extends StatelessWidget {
  const TimberPanel({super.key, this.door = false});
  final bool door;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _TimberPainter(door));
}

class _TimberPainter extends CustomPainter {
  const _TimberPainter(this.door);
  final bool door;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Paint()
      ..color = houseWood
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    final bounds = (Offset.zero & size).deflate(2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds, const Radius.circular(3)),
      Paint()..color = houseSand,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(bounds, const Radius.circular(3)),
      frame,
    );
    if (door) {
      final inset = bounds.deflate(8);
      canvas.drawRect(inset, Paint()..color = houseSurface);
      for (var i = 1; i < 4; i++) {
        final y = inset.top + inset.height * i / 4;
        canvas.drawLine(
          Offset(inset.left, y),
          Offset(inset.right, y),
          frame..strokeWidth = 2,
        );
      }
      canvas.drawLine(
        Offset(size.width / 2, inset.top),
        Offset(size.width / 2, inset.bottom),
        frame,
      );
      canvas.drawCircle(
        Offset(size.width - 13, size.height * .6),
        3,
        Paint()..color = houseInk,
      );
    } else {
      for (var i = 1; i < 9; i++) {
        final x = bounds.left + bounds.width * i / 9;
        canvas.drawLine(
          Offset(x, bounds.top + 7),
          Offset(x, bounds.bottom - 7),
          frame..strokeWidth = 2,
        );
      }
      canvas.drawLine(
        Offset(bounds.left, size.height * .25),
        Offset(bounds.right, size.height * .25),
        frame,
      );
      canvas.drawLine(
        Offset(bounds.left, size.height * .75),
        Offset(bounds.right, size.height * .75),
        frame,
      );
    }
  }

  @override
  bool shouldRepaint(_TimberPainter oldDelegate) => door != oldDelegate.door;
}

class LampDrawing extends StatelessWidget {
  const LampDrawing({super.key, required this.on});
  final bool on;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: on ? 1 : 0),
    duration: motionDuration(context, 600),
    curve: Curves.easeInOutCubic,
    builder: (context, value, _) => SizedBox(
      height: 130,
      width: double.infinity,
      child: CustomPaint(painter: _LampPainter(value)),
    ),
  );
}

class _LampPainter extends CustomPainter {
  const _LampPainter(this.light);
  final double light;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.drawOval(
      const Rect.fromLTWH(-24, 52, 48, 5),
      Paint()..color = houseWood.withValues(alpha: .12),
    );
    canvas.drawCircle(
      const Offset(0, -15),
      50,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xffdec38d).withValues(alpha: light * .65),
            const Color(0xffdec38d).withValues(alpha: 0),
          ],
        ).createShader(const Rect.fromLTWH(-50, -65, 100, 100)),
    );
    final stroke = Paint()
      ..color = houseWood
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(0, -3), const Offset(0, 49), stroke);
    canvas.drawLine(const Offset(-15, 50), const Offset(15, 50), stroke);
    canvas.drawLine(const Offset(0, -43), const Offset(0, -35), stroke);
    final shade = Path()
      ..moveTo(-26, -8)
      ..quadraticBezierTo(-23, -37, 0, -37)
      ..quadraticBezierTo(23, -37, 26, -8)
      ..close();
    canvas.drawPath(shade, Paint()..color = houseSand);
    canvas.drawPath(shade, stroke);
    canvas.drawLine(const Offset(-27, -8), const Offset(27, -8), stroke);
    canvas.drawCircle(
      const Offset(0, -1),
      6,
      Paint()..color = Color.lerp(houseWood, const Color(0xffc59345), light)!,
    );
  }

  @override
  bool shouldRepaint(_LampPainter oldDelegate) => light != oldDelegate.light;
}
