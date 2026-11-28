import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../shared/l10n_x.dart';
import '../../../../shared/pixel_scale.dart';
import '../../../../shared/widgets/pokemon_image.dart';
import '../../../../shared/widgets/type_chip.dart';
import '../../../pokedex/domain/entities/pokemon_summary.dart';

/// Solo lista Pokémon con detalle guardado: con él se combate sin red.
class BattlePicker extends StatelessWidget {
  const BattlePicker({super.key, required this.pool, required this.onPick});

  final List<PokemonSummary> pool;
  final ValueChanged<PokemonSummary> onPick;

  static const rowHeight = 64.0;

  static const _slot = 56.0;

  /// Pasa de la ranura porque los 96 x 96 traen margen: el dibujo mide de 25 a 58 dp a 2x.
  static const _spriteMax = 72.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = context.languageCode;
    final t = context.tokens;
    // Factor entero de píxeles físicos: el sprite se ve nítido.
    final spriteSize = pixelSpriteSize(
      MediaQuery.devicePixelRatioOf(context),
      maxLogical: _spriteMax,
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Gaps.screen,
        Gaps.section,
        Gaps.screen,
        Gaps.section,
      ),
      children: [
        Semantics(
          header: true,
          child: Text(l10n.battleChoose, style: context.text.headlineMedium),
        ),
        const SizedBox(height: 4),
        Text(l10n.battleChooseHint, style: context.text.bodyMedium),
        const SizedBox(height: Gaps.sibling),
        for (final p in pool)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: t.sf,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Radii.block),
                side: BorderSide(color: t.ln),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(Radii.block),
                onTap: () => onPick(p),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: _slot,
                        child: OverflowBox(
                          // Sin mínimo propio heredaría los 56 de la ranura, y a 2x el sprite mide 48.
                          minWidth: 0,
                          minHeight: 0,
                          maxWidth: spriteSize,
                          maxHeight: spriteSize,
                          child: PokemonImage(
                            artworkFile: p.artworkFile,
                            spriteFile: p.spriteFile,
                            networkUrl: null,
                            size: spriteSize,
                            preferSprite: true,
                            pixelArt: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          p.localizedName(lang),
                          // Dos líneas caben en la fila de 64; más, no.
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleMedium,
                        ),
                      ),
                      for (final type in p.types)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: TypeChip(type, compact: true),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
