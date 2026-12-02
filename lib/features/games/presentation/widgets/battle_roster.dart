import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../shared/l10n_x.dart';
import '../../../../shared/pixel_scale.dart';
import '../../../../shared/widgets/pokemon_image.dart';
import '../../../pokedex/domain/entities/pokemon_summary.dart';
import 'hp_bar.dart';

/// Un puesto del equipo. Sin [pokemon] es un rival que aún no salió: solo la Pokébola.
typedef RosterSlot = ({
  PokemonSummary? pokemon,
  int hp,
  int maxHp,
  bool active,
});

/// Un equipo entero en dos filas de tres, sobre el campo del combate acostado.
/// Con [enabled] los puestos que se pueden elegir se encienden y se tocan.
class BattleRoster extends StatelessWidget {
  const BattleRoster({
    super.key,
    required this.title,
    required this.slots,
    this.enabled,
    this.onTap,
  });

  final String title;
  final List<RosterSlot> slots;
  final bool Function(int index)? enabled;
  final ValueChanged<int>? onTap;

  static const _tile = 48.0;
  static const _gap = 6.0;
  static const width = _tile * 3 + _gap * 2;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(10, 2, 10, 3),
          decoration: BoxDecoration(
            color: t.sf.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(color: t.ln, width: 1.5),
          ),
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.labelMedium?.copyWith(color: t.ink),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (var i = 0; i < slots.length; i++)
              _Tile(
                slot: slots[i],
                choosable: enabled?.call(i) ?? false,
                picking: enabled != null,
                onTap: onTap == null ? null : () => onTap!(i),
              ),
          ],
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.slot,
    required this.choosable,
    required this.picking,
    required this.onTap,
  });

  final RosterSlot slot;
  final bool choosable;

  /// Se está eligiendo a alguien: lo que no se puede elegir se apaga.
  final bool picking;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final pokemon = slot.pokemon;
    final fainted = pokemon != null && slot.hp <= 0;
    final lit = choosable || (!picking && slot.active);
    final size = pixelSpriteSize(
      MediaQuery.devicePixelRatioOf(context),
      maxLogical: 48,
    );
    final tile = Container(
      width: BattleRoster._tile,
      height: 58,
      padding: const EdgeInsets.fromLTRB(5, 2, 5, 6),
      decoration: BoxDecoration(
        color: t.sf.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(Radii.block),
        border: Border.all(color: lit ? t.ac : t.ln, width: lit ? 2 : 1.5),
      ),
      child: Column(
        children: [
          Expanded(
            child: pokemon == null
                ? Icon(Icons.catching_pokemon, size: 22, color: t.mute)
                : Opacity(
                    opacity: fainted ? 0.35 : 1,
                    child: OverflowBox(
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
          ),
          if (pokemon != null) HpBar(ratio: slot.hp / slot.maxHp),
        ],
      ),
    );
    final label = pokemon == null
        ? l10n.battleRivalUnseen
        : l10n.gamesBattleHpSemantics(
            pokemon.localizedName(context.languageCode),
            (slot.hp / slot.maxHp * 100).round(),
          );
    return Semantics(
      button: picking,
      enabled: choosable,
      selected: slot.active,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: choosable ? onTap : null,
        child: Opacity(opacity: picking && !choosable ? 0.55 : 1, child: tile),
      ),
    );
  }
}
