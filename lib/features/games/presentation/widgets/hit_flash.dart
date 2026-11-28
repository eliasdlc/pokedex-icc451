import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Tiembla y parpadea 450 ms al subir `hits`; con `reduceMotion` no hace nada.
class HitFlash extends StatefulWidget {
  const HitFlash({
    super.key,
    required this.hits,
    required this.child,
    this.reduceMotion = false,
  });

  /// Cada incremento dispara el efecto; el valor inicial no.
  final int hits;
  final bool reduceMotion;
  final Widget child;

  @override
  State<HitFlash> createState() => _HitFlashState();
}

class _HitFlashState extends State<HitFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  @override
  void didUpdateWidget(HitFlash old) {
    super.didUpdateWidget(old);
    if (widget.hits > old.hits && !widget.reduceMotion) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Solo este sprite se repinta durante el golpe.
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final t = _controller.value;
          if (!_controller.isAnimating) return child!;
          final dx = math.sin(t * math.pi * 6) * 8 * (1 - t);
          final visible = (t * 6).floor().isEven;
          return Transform.translate(
            offset: Offset(dx, 0),
            child: Opacity(opacity: visible ? 1 : 0.35, child: child),
          );
        },
      ),
    );
  }
}
