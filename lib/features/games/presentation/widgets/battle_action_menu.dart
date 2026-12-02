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
  });

  /// null deja la tecla apagada mientras se cuenta el turno.
  final VoidCallback? onFight;

  /// null deja la tecla apagada: no queda nada útil en la mochila.
  final VoidCallback? onBag;
  final VoidCallback? onSwitch;

  final VoidCallback? onRun;

  /// Solo el combate rápido deja escapar.
  final bool showRun;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final keys = [
      PokedexKey(label: l10n.battleMenuFight, onPressed: onFight),
      PokedexKey(
        label: l10n.battleMenuBag,
        kind: PokedexKeyKind.outline,
        onPressed: onBag,
      ),
      PokedexKey(
        label: l10n.battleMenuSwitch,
        kind: PokedexKeyKind.outline,
        onPressed: onSwitch,
      ),
      if (showRun)
        PokedexKey(
          label: l10n.battleMenuRun,
          kind: PokedexKeyKind.outline,
          onPressed: onRun,
        ),
    ];
    return Column(
      children: [
        for (var i = 0; i < keys.length; i += 2)
          Padding(
            padding: EdgeInsets.only(bottom: i + 2 < keys.length ? 12 : 0),
            child: Row(
              children: [
                Expanded(child: keys[i]),
                if (i + 1 < keys.length) ...[
                  const SizedBox(width: 12),
                  Expanded(child: keys[i + 1]),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
