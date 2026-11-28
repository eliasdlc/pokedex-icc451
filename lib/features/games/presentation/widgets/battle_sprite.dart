import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/media/media_cache.dart';
import '../../../../shared/widgets/pokemon_image.dart';
import '../../../pokedex/domain/entities/art_sources.dart';
import '../../../pokedex/domain/entities/pokemon_summary.dart';
import 'hit_flash.dart';

class BattleSprite extends ConsumerWidget {
  const BattleSprite({
    super.key,
    required this.pokemon,
    required this.back,
    required this.width,
    required this.height,
    this.hits = 0,
    this.fainted = false,
    this.reduceMotion = false,
  });

  final PokemonSummary pokemon;

  final bool back;
  final double width;
  final double height;
  final int hits;
  final bool fainted;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final art = ArtSources(
      pokemonId: pokemon.id,
      generationId: pokemon.generationId,
    );
    final url = back ? art.backSprite : art.urlFor(ArtMode.pixel);
    final File? file = url == null
        ? null
        : ref.watch(mediaFileProvider((url: url, kind: MediaKind.art))).value;

    final Widget image = file != null
        // Sin ticker activo, Image no pide cuadros nuevos: el GIF queda quieto.
        ? TickerMode(
            enabled: !reduceMotion,
            child: Image.file(
              file,
              width: width,
              height: height,
              fit: BoxFit.contain,
              alignment: Alignment.bottomCenter,
              filterQuality: FilterQuality.none,
              isAntiAlias: false,
              gaplessPlayback: true,
            ),
          )
        : SizedBox(
            width: width,
            height: height,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: PokemonImage(
                artworkFile: pokemon.artworkFile,
                spriteFile: pokemon.spriteFile,
                networkUrl: null,
                size: math.min(width, height),
              ),
            ),
          );

    return AnimatedOpacity(
      opacity: fainted ? 0.25 : 1,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 400),
      child: HitFlash(hits: hits, reduceMotion: reduceMotion, child: image),
    );
  }
}
