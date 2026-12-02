import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../shared/pixel_scale.dart';
import '../../../../shared/widgets/pokemon_image.dart';
import '../../../pokedex/domain/entities/pokemon_summary.dart';

/// Sprite de píxeles a factor entero, sin suavizar, dentro de una caja que lo deja sobresalir.
class _CardSprite extends StatelessWidget {
  const _CardSprite({
    required this.pokemon,
    required this.maxLogical,
    this.silhouette = false,
    this.flip = false,
  });

  final PokemonSummary pokemon;
  final double maxLogical;
  final bool silhouette;
  final bool flip;

  @override
  Widget build(BuildContext context) {
    final size = pixelSpriteSize(
      MediaQuery.devicePixelRatioOf(context),
      maxLogical: maxLogical,
    );
    final image = PokemonImage(
      artworkFile: pokemon.artworkFile,
      spriteFile: pokemon.spriteFile,
      networkUrl: null,
      size: size,
      preferSprite: true,
      pixelArt: true,
      silhouette: silhouette,
    );
    return SizedBox.square(
      dimension: size,
      child: flip ? Transform.flip(flipX: true, child: image) : image,
    );
  }
}

/// Silueta de un Pokémon guardado y un "?": la trivia en una imagen.
class TriviaCardArt extends StatelessWidget {
  const TriviaCardArt({super.key, required this.pokemon});

  final PokemonSummary? pokemon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.sf2,
        borderRadius: BorderRadius.circular(Radii.surface),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (pokemon case final p?)
            _CardSprite(pokemon: p, maxLogical: 112, silhouette: true)
          else
            Text('?', style: context.gameTextLarge.copyWith(fontSize: 64)),
          if (pokemon != null)
            Positioned(
              top: 6,
              right: 10,
              child: Text(
                '?',
                style: context.gameTextLarge.copyWith(
                  fontSize: 36,
                  color: t.acTexto,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dos Pokémon guardados frente a frente sobre el campo de las batallas.
class BattleCardArt extends StatelessWidget {
  const BattleCardArt({super.key, required this.left, required this.right});

  final PokemonSummary? left;
  final PokemonSummary? right;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.surface),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/battle/bg-meadow.png',
            fit: BoxFit.cover,
            alignment: Alignment.bottomCenter,
            filterQuality: FilterQuality.none,
            isAntiAlias: false,
            excludeFromSemantics: true,
          ),
          Positioned(
            left: -8,
            bottom: -4,
            child: left == null
                ? const SizedBox.shrink()
                : _CardSprite(pokemon: left!, maxLogical: 76, flip: true),
          ),
          Positioned(
            right: -8,
            top: -2,
            child: right == null
                ? const SizedBox.shrink()
                : _CardSprite(pokemon: right!, maxLogical: 76),
          ),
          if (left == null || right == null)
            Center(
              child: Text(
                left == null && right == null ? 'VS' : '?',
                style: context.gameTextLarge.copyWith(
                  fontSize: 32,
                  color: Colors.white,
                  shadows: const [Shadow(offset: Offset(2, 2))],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
