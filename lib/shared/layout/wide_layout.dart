import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/theme/app_tokens.dart';

/// Cuándo la Pokédex se acuesta. Se decide por el ancho y no por la plataforma:
/// un teléfono acostado y una tableta derecha caen del mismo lado.
abstract final class WideLayout {
  static const breakpoint = 700.0;

  /// Ancho máximo cómodo para leer una columna de texto o de filas.
  static const readable = 640.0;

  /// Columna derecha de la trivia: la pregunta y sus respuestas.
  static const actionColumn = 380.0;

  static bool of(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= breakpoint;

  static bool fits(BoxConstraints box) => box.maxWidth >= breakpoint;

  /// Margen lateral que centra una columna de [max] dentro de [width], fuera de la cámara.
  static double side(BuildContext context, {double max = readable}) {
    final pad = MediaQuery.paddingOf(context);
    final width = MediaQuery.sizeOf(context).width;
    return math.max(
      Gaps.screen + math.max(pad.left, pad.right),
      (width - max) / 2,
    );
  }

  /// En horizontal las secciones van en la cabecera: abajo no hay barra que esquivar.
  static double navClearance(BuildContext context) => of(context)
      ? Gaps.section + MediaQuery.paddingOf(context).bottom
      : Gaps.navClearance;

  /// Margen izquierdo de pantalla: acostado, sin barra lateral, esquiva la cámara.
  static double start(BuildContext context) =>
      Gaps.screen + MediaQuery.paddingOf(context).left;

  /// Margen derecho de pantalla, por si la cámara queda de ese lado.
  static double end(BuildContext context) =>
      Gaps.screen + MediaQuery.paddingOf(context).right;

  /// Relleno de una pantalla acostada: la cámara a un lado y el borde abajo.
  static EdgeInsets inset(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return EdgeInsets.fromLTRB(
      Gaps.screen + pad.left,
      Gaps.sibling,
      Gaps.screen + pad.right,
      Gaps.sibling + pad.bottom,
    );
  }
}

/// Dos paneles lado a lado con una línea fina entre ellos, como las dos pantallas
/// de una Pokédex abierta. [startWidth] es el ancho del panel izquierdo.
class TwoPane extends StatelessWidget {
  const TwoPane({
    super.key,
    required this.start,
    required this.end,
    required this.startWidth,
  });

  final Widget start;
  final Widget end;
  final double startWidth;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: startWidth, child: start),
        ColoredBox(color: context.tokens.ln, child: const SizedBox(width: 1)),
        Expanded(child: end),
      ],
    );
  }
}
