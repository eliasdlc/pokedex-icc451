import 'package:flutter/material.dart';

/// Plataforma dibujada, no imagen; colores fijos, iguales en claro y oscuro.
class GrassPlatform extends StatelessWidget {
  const GrassPlatform({super.key, required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(width, height),
      painter: const _GrassPainter(),
    ),
  );
}

class _GrassPainter extends CustomPainter {
  const _GrassPainter();

  static const _rim = Color(0xFF5E9A3A);
  static const _top = Color(0xFF8CC356);
  static const _light = Color(0xFFA6D872);

  @override
  void paint(Canvas canvas, Size size) {
    final thickness = size.height * 0.16;
    final top = Rect.fromLTWH(0, 0, size.width, size.height - thickness);
    canvas.drawOval(top.shift(Offset(0, thickness)), Paint()..color = _rim);
    canvas.drawOval(top, Paint()..color = _top);
    canvas.drawOval(top.deflate(size.height * 0.2), Paint()..color = _light);
  }

  @override
  bool shouldRepaint(_GrassPainter old) => false;
}
