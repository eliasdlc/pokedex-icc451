import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Caja de toda la imagen: se usa mientras no se ha medido la real.
const wholeImage = Rect.fromLTWH(0, 0, 1, 1);

/// Caja no transparente en fracciones de un cuadrado de lado `max(width, height)`,
/// porque el arte se dibuja centrado en un cuadrado con `BoxFit.contain`.
Rect? opaqueBounds(Uint8List rgba, int width, int height, {int minAlpha = 16}) {
  var left = width, top = height, right = -1, bottom = -1;
  for (var y = 0; y < height; y++) {
    final row = y * width * 4;
    for (var x = 0; x < width; x++) {
      if (rgba[row + x * 4 + 3] < minAlpha) continue;
      if (x < left) left = x;
      if (x > right) right = x;
      if (y < top) top = y;
      if (y > bottom) bottom = y;
    }
  }
  if (right < 0) return null;
  final side = math.max(width, height).toDouble();
  final dx = (side - width) / 2, dy = (side - height) / 2;
  return Rect.fromLTRB(
    (left + dx) / side,
    (top + dy) / side,
    (right + 1 + dx) / side,
    (bottom + 1 + dy) / side,
  );
}

/// Mide el arte guardado; si no se puede leer, cuenta la imagen entera.
final visibleBoxProvider = FutureProvider.family<Rect, String>((
  ref,
  path,
) async {
  try {
    final codec = await ui.instantiateImageCodec(
      await File(path).readAsBytes(),
    );
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final box = data == null
        ? null
        : opaqueBounds(data.buffer.asUint8List(), image.width, image.height);
    image.dispose();
    codec.dispose();
    return box ?? wholeImage;
  } on Object {
    return wholeImage;
  }
});

/// Dónde va cada imagen cuadrada para que su parte visible mida lo que mide en metros.
class SizeLayout {
  const SizeLayout({
    required this.pixelsPerMeter,
    required this.trainer,
    required this.pokemon,
  });

  final double pixelsPerMeter;

  /// Rectángulos de las imágenes completas, transparencia incluida.
  final Rect trainer;
  final Rect pokemon;
}

/// Una sola escala para los dos: el más alto llena `maxHeight` y, si los dos
/// juntos no caben a lo ancho, se reduce todo por igual.
SizeLayout layoutSizes({
  required double trainerMeters,
  required Rect trainerBox,
  required double pokemonMeters,
  required Rect pokemonBox,
  required double maxHeight,
  required double width,
  required double ground,
  double gap = 24,
}) {
  double widthInMeters(double meters, Rect box) =>
      meters * box.width / box.height;
  final byHeight = maxHeight / math.max(trainerMeters, pokemonMeters);
  final byWidth =
      (width - gap) /
      (widthInMeters(trainerMeters, trainerBox) +
          widthInMeters(pokemonMeters, pokemonBox));
  final ppm = math.min(byHeight, byWidth);

  Rect place(double meters, Rect box, double visibleLeft) {
    final side = meters * ppm / box.height;
    return Rect.fromLTWH(
      visibleLeft - box.left * side,
      ground - box.bottom * side,
      side,
      side,
    );
  }

  final trainerWidth = widthInMeters(trainerMeters, trainerBox) * ppm;
  final pokemonWidth = widthInMeters(pokemonMeters, pokemonBox) * ppm;
  final start = (width - trainerWidth - gap - pokemonWidth) / 2;
  return SizeLayout(
    pixelsPerMeter: ppm,
    trainer: place(trainerMeters, trainerBox, start),
    pokemon: place(pokemonMeters, pokemonBox, start + trainerWidth + gap),
  );
}
