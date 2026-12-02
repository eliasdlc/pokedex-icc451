import 'package:flutter/material.dart';

import '../../../../shared/l10n_x.dart';
import '../../../../shared/widgets/pokedex_key.dart';

/// Luchar, Mochila, Pokémon y, solo en el combate rápido, Huir.
class BattleActionMenu extends StatelessWidget {
  const BattleActionMenu({
    super.key,
    required this.onFight,
    required this.onBag,
    required this.onSwitch,
    required this.onRun,
    required this.showRun,
    this.compact = false,
  });

  /// Acostado: la rejilla de dos por dos de los juegos, con teclas de 44 más su canto.
  final bool compact;

  /// null deja la tecla apagada mientras se cuenta el turno.
  final VoidCallback? onFight;

  /// null deja la tecla apagada: no queda nada útil en la mochila.
  final VoidCallback? onBag;
  final VoidCallback? onSwitch;

  final VoidCallback? onRun;

  /// Solo el combate rápido deja escapar.
  final bool showRun;

  /// Alto de cada tecla acostada: dos filas y su aire caben en la banda de 104.
  static const compactHeight = 44.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final height = compact ? compactHeight : 52.0;
    final gap = compact ? 8.0 : 12.0;
    final keys = [
      PokedexKey(
        label: l10n.battleMenuFight,
        onPressed: onFight,
        height: height,
      ),
      PokedexKey(
        label: l10n.battleMenuBag,
        kind: PokedexKeyKind.outline,
        onPressed: onBag,
        height: height,
      ),
      PokedexKey(
        label: l10n.battleMenuSwitch,
        kind: PokedexKeyKind.outline,
        onPressed: onSwitch,
        height: height,
      ),
      if (showRun)
        PokedexKey(
          label: l10n.battleMenuRun,
          kind: PokedexKeyKind.outline,
          onPressed: onRun,
          height: height,
        ),
    ];
    return Column(
      children: [
        for (var i = 0; i < keys.length; i += 2)
          Padding(
            padding: EdgeInsets.only(bottom: i + 2 < keys.length ? gap : 0),
            child: Row(
              children: [
                Expanded(child: keys[i]),
                if (i + 1 < keys.length) ...[
                  SizedBox(width: gap),
                  Expanded(child: keys[i + 1]),
                ] else if (compact) ...[
                  // Acostado, sin Huir la celda queda vacía, como en los juegos.
                  SizedBox(width: gap),
                  const Expanded(child: SizedBox()),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
