import 'package:flutter/material.dart';

class GhostMark extends StatelessWidget {
  const GhostMark({super.key, this.size = 34, this.color = const Color(0xFFC4A5FF)});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _GhostPainter(color),
  );
}

class _GhostPainter extends CustomPainter {
  _GhostPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * .5, size.height * .08)
      ..cubicTo(size.width * .22, size.height * .08, size.width * .12, size.height * .31, size.width * .12, size.height * .55)
      ..lineTo(size.width * .12, size.height * .88)
      ..quadraticBezierTo(size.width * .12, size.height * .96, size.width * .22, size.height * .90)
      ..lineTo(size.width * .34, size.height * .82)
      ..quadraticBezierTo(size.width * .5, size.height * .98, size.width * .66, size.height * .82)
      ..lineTo(size.width * .78, size.height * .90)
      ..quadraticBezierTo(size.width * .88, size.height * .96, size.width * .88, size.height * .86)
      ..lineTo(size.width * .88, size.height * .55)
      ..cubicTo(size.width * .88, size.height * .31, size.width * .78, size.height * .08, size.width * .5, size.height * .08)
      ..close();
    canvas.drawShadow(path, Colors.black.withValues(alpha: .35), 5, true);
    canvas.drawPath(path, Paint()..color = color);
    final eyes = Paint()..color = const Color(0xFF211832);
    canvas.drawOval(Rect.fromCenter(center: Offset(size.width * .39, size.height * .48), width: size.width * .07, height: size.height * .11), eyes);
    canvas.drawOval(Rect.fromCenter(center: Offset(size.width * .61, size.height * .48), width: size.width * .07, height: size.height * .11), eyes);
  }

  @override
  bool shouldRepaint(covariant _GhostPainter oldDelegate) => oldDelegate.color != color;
}
