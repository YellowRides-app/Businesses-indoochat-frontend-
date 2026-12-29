import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Translation: a letter in a box and a letter in a circle, with two arrows from one to the other.
/// Takes its size and colour from the button or menu around it, like an [Icon].
class TranslateIcon extends StatelessWidget {
  const TranslateIcon({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    return CustomPaint(size: Size.square(theme.size ?? 24), painter: _TranslatePainter(theme.color ?? Colors.black));
  }
}

class _TranslatePainter extends CustomPainter {
  const _TranslatePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24); // drawn on a 24 x 24 grid
    Paint pen(double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final line = pen(1.7);
    final letter = pen(1.4);

    canvas.drawRRect(RRect.fromLTRBR(1.6, 1.6, 12.4, 12.4, const Radius.circular(3.2)), line);
    canvas.drawPath(
      Path()
        ..moveTo(4.5, 5.2)
        ..lineTo(9.5, 5.2)
        ..moveTo(8.6, 5.4)
        ..quadraticBezierTo(7.6, 8.4, 4.6, 9.6)
        ..moveTo(5.5, 6.9)
        ..quadraticBezierTo(7, 9, 9.4, 9.6),
      letter,
    );

    canvas.drawCircle(const Offset(17, 17), 5.4, line);
    canvas.drawPath(
      Path()
        ..moveTo(14.9, 19.3)
        ..lineTo(17, 14.4)
        ..lineTo(19.1, 19.3)
        ..moveTo(15.7, 17.8)
        ..lineTo(18.3, 17.8),
      letter,
    );

    canvas.drawArc(Rect.fromCircle(center: const Offset(15.4, 8.6), radius: 6.6), -math.pi / 2, math.pi / 2, false, line);
    canvas.drawPath(
      Path()
        ..moveTo(17.2, 0.9)
        ..lineTo(15.4, 2)
        ..lineTo(16.6, 3.8),
      line,
    );
    canvas.drawArc(Rect.fromCircle(center: const Offset(8.6, 15.4), radius: 6.6), math.pi / 2, math.pi / 2, false, line);
    canvas.drawPath(
      Path()
        ..moveTo(6.8, 23.1)
        ..lineTo(8.6, 22)
        ..lineTo(7.4, 20.2),
      line,
    );
  }

  @override
  bool shouldRepaint(_TranslatePainter old) => old.color != color;
}
