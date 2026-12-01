import 'package:flutter/material.dart';

/// Dibujo de pixeles en texto: cada carácter es un pixel y `palette` da su color; el punto es transparente.
class PixelArt extends StatelessWidget {
  const PixelArt({
    super.key,
    required this.rows,
    required this.palette,
    required this.unit,
  });

  final List<String> rows;
  final Map<String, Color> palette;

  final double unit;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(rows.first.length * unit, rows.length * unit),
      painter: _PixelArtPainter(rows, palette, unit),
    ),
  );
}

class _PixelArtPainter extends CustomPainter {
  const _PixelArtPainter(this.rows, this.palette, this.unit);
  final List<String> rows;
  final Map<String, Color> palette;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    for (final (y, row) in rows.indexed) {
      for (var x = 0; x < row.length; x++) {
        final color = palette[row[x]];
        if (color == null) continue;
        canvas.drawRect(
          Rect.fromLTWH(x * unit, y * unit, unit, unit),
          paint..color = color,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_PixelArtPainter old) =>
      old.rows != rows || old.palette != palette || old.unit != unit;
}

class SteppedBox extends StatelessWidget {
  const SteppedBox({super.key, required this.color, this.child});

  final Color color;
  final Widget? child;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _SteppedPainter(color), child: child);
}

class _SteppedPainter extends CustomPainter {
  const _SteppedPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Peldaños de 3 px que suman 6 por esquina.
    final path = Path()
      ..moveTo(6, 0)
      ..lineTo(w - 6, 0)
      ..lineTo(w - 6, 3)
      ..lineTo(w - 3, 3)
      ..lineTo(w - 3, 6)
      ..lineTo(w, 6)
      ..lineTo(w, h - 6)
      ..lineTo(w - 3, h - 6)
      ..lineTo(w - 3, h - 3)
      ..lineTo(w - 6, h - 3)
      ..lineTo(w - 6, h)
      ..lineTo(6, h)
      ..lineTo(6, h - 3)
      ..lineTo(3, h - 3)
      ..lineTo(3, h - 6)
      ..lineTo(0, h - 6)
      ..lineTo(0, 6)
      ..lineTo(3, 6)
      ..lineTo(3, 3)
      ..lineTo(6, 3)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..isAntiAlias = false,
    );
  }

  @override
  bool shouldRepaint(_SteppedPainter old) => old.color != color;
}
