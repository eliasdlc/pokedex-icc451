import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../../core/media/media_cache.dart';
import '../../pokedex/domain/entities/art_sources.dart';

/// Sin archivo (sin red ni descarga previa) no pinta nada, nunca un error.
class StarterSprite extends ConsumerWidget {
  const StarterSprite({
    super.key,
    required this.pokemonId,
    required this.generationId,
    this.size = 58,
  });

  final int pokemonId;
  final int generationId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final art = ArtSources(pokemonId: pokemonId, generationId: generationId);
    final selection = art.select(null);
    final file = ref
        .watch(mediaFileProvider((url: selection.url, kind: MediaKind.art)))
        .value;
    if (file == null) return SizedBox.square(dimension: size);
    final reduceMotion =
        ref.watch(settingsProvider).value?.reduceMotion ?? false;
    // El pixel se amplía sin suavizar; con "Reducir movimiento" el GIF se queda en su primer cuadro.
    return RepaintBoundary(
      child: TickerMode(
        enabled: !reduceMotion && !MediaQuery.disableAnimationsOf(context),
        child: Image.file(
          file,
          width: size,
          height: size,
          fit: BoxFit.contain,
          filterQuality: selection.shown == ArtMode.pixel
              ? FilterQuality.none
              : FilterQuality.medium,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => SizedBox.square(dimension: size),
        ),
      ),
    );
  }
}
