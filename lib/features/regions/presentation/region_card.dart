import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/l10n_x.dart';
import '../domain/region_info.dart';
import 'starter_sprite.dart';

/// Fondo oscuro fijo: sus colores no cambian en modo oscuro.
class RegionCard extends StatelessWidget {
  const RegionCard({
    super.key,
    required this.region,
    required this.saved,
    this.onTap,
  });

  final RegionInfo region;

  final int saved;

  /// Null en la cabecera de la pantalla de región, que no se toca.
  final VoidCallback? onTap;

  static const height = 92.0;
  static const _background = Color(0xFF26324A);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final percent = region.savedPercent(saved);
    final generation = l10n.perfilRegionGeneration(region.generationId);
    return Semantics(
      button: onTap != null,
      label: '${region.name}, ${l10n.perfilRegionProgress(saved, region.size)}',
      excludeSemantics: true,
      child: Material(
        color: _background,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: height,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0x99000000), Color(0x1A000000)],
                        stops: [0, 0.7],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  top: 22,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        region.name,
                        style: context.text.titleLarge?.copyWith(
                          color: t.on,
                          height: 1.2,
                        ),
                      ),
                      Text(
                        '${generation.toUpperCase()}  $percent %',
                        style: context.text.labelMedium?.copyWith(
                          color: t.on,
                          letterSpacing: 0.96,
                        ),
                      ),
                    ],
                  ),
                ),
                // En el panel angosto de la región acostada los iniciales
                // pisarían el nombre; el mapa de arriba ya la identifica.
                LayoutBuilder(
                  builder: (context, box) => box.maxWidth < 340
                      ? const SizedBox.shrink()
                      : Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 18, right: 21),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final id in region.starterIds)
                                  StarterSprite(
                                    pokemonId: id,
                                    generationId: region.generationId,
                                  ),
                              ],
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
