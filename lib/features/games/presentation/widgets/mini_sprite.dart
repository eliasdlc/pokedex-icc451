import 'package:flutter/material.dart';

import '../../../../shared/pixel_scale.dart';
import '../../../../shared/widgets/pokemon_image.dart';
import '../../../pokedex/domain/entities/pokemon_summary.dart';

/// Sprite de lista a factor entero de píxeles, en una ranura cuadrada.
class MiniSprite extends StatelessWidget {
  const MiniSprite(this.pokemon, {super.key, this.dimmed = false});

  final PokemonSummary pokemon;

  /// Sin detalle descargado se atenúa para que se note que falta algo.
  final bool dimmed;

  static const slot = 56.0;

  /// Pasa de la ranura porque los 96 x 96 traen margen: el dibujo mide de 25 a 58 dp a 2x.
  static const _spriteMax = 72.0;

  @override
  Widget build(BuildContext context) {
    final size = pixelSpriteSize(
      MediaQuery.devicePixelRatioOf(context),
      maxLogical: _spriteMax,
    );
    return Opacity(
      opacity: dimmed ? 0.55 : 1,
      child: SizedBox.square(
        dimension: slot,
        child: OverflowBox(
          // Sin mínimo propio heredaría los 56 de la ranura, y a 2x el sprite mide 48.
          minWidth: 0,
          minHeight: 0,
          maxWidth: size,
          maxHeight: size,
          child: PokemonImage(
            artworkFile: pokemon.artworkFile,
            spriteFile: pokemon.spriteFile,
            networkUrl: null,
            size: size,
            preferSprite: true,
            pixelArt: true,
          ),
        ),
      ),
    );
  }
}
