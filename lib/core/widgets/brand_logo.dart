import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_language.dart';
import '../theme/app_colors.dart';

/// The IndooChat Business logo, drawn so it stays sharp at every size:
/// white chat ring and saffron dot on a teal → midnight rounded tile.
/// The app icons (tool/make_icons.swift) and Android's splash_logo.xml use the same geometry.
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: tr('IndooChat Business logo'),
    image: true,
    child: CustomPaint(size: Size.square(size), painter: const _LogoPainter()),
  );
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(s * 0.21)),
      Paint()
        ..shader = const LinearGradient(
          colors: [AppColors.emeraldTeal, AppColors.mutedTeal, AppColors.midnightBlue],
          stops: [0, 0.45, 1],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );

    final c = Offset(s / 2, s / 2);
    final r = s * 0.2825;
    double rad(double deg) => deg * math.pi / 180;
    // Ring from the lower end cap, clockwise to the tail, out to its tip, and on to the upper cap.
    final ring = Path()
      ..addArc(Rect.fromCircle(center: c, radius: r), rad(-17), rad(135.8))
      ..lineTo(c.dx - s * 0.278, c.dy + s * 0.2825)
      ..lineTo(c.dx + r * math.cos(rad(148.8)), c.dy + r * math.sin(rad(148.8)))
      ..arcTo(Rect.fromCircle(center: c, radius: r), rad(148.8), rad(140.9), false);
    canvas.drawPath(
      ring,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.0755
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(c + Offset(s * 0.2096, -s * 0.2), s * 0.058, Paint()..color = AppColors.saffronGold);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => false;
}
