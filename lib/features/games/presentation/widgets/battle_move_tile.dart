import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/shell_tokens.dart';
import '../../../../app/theme/type_palette.dart';
import '../../../../shared/l10n_x.dart';
import '../../../../shared/widgets/pokedex_key.dart';
import '../../../../shared/widgets/type_chip.dart';
import '../../domain/battle_engine.dart';

/// Tecla de ataque del color de su tipo. Texto oscuro sobre tipos claros y blanco
/// sobre oscuros; el tipo va en la marca de agua y en la lectura, no solo en el color.
class BattleMoveTile extends StatelessWidget {
  const BattleMoveTile({
    super.key,
    required this.move,
    required this.ppLeft,
    required this.immune,
    required this.enabled,
    required this.onTap,
    this.compact = false,
  });

  /// Alto de la tecla sin su canto.
  static const height = 64.0;

  /// Acostada: dos filas de ataques caben bajo el campo con el diálogo al lado.
  static const compactHeight = 44.0;

  final bool compact;

  final BattleMove move;
  final int ppLeft;

  /// El rival no recibe daño de este tipo: la tecla se atenúa pero se puede usar.
  final bool immune;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shell = context.shell;
    final l10n = context.l10n;
    final slug = move.type.slug;
    final typeName = move.type.localizedName(context.languageCode);
    final fill = immune ? t.sf2 : typeColor(slug);
    final ink = immune ? t.mute : inkOn(fill);
    final tag = immune
        ? l10n.gamesBattleImmune
        : l10n.gamesBattlePower(move.power);
    final style = TextStyle(fontFamily: 'Tiny5', color: ink, height: 1.2);
    return PokedexKey.custom(
      fill: fill,
      outline: immune ? t.ln2 : shell.trazo,
      height: compact ? compactHeight : height,
      semanticLabel: immune
          ? l10n.gamesBattleMoveImmuneSemantics(move.name, typeName)
          : l10n.gamesBattleMoveSemantics(move.name, typeName, move.power),
      onPressed: enabled ? onTap : null,
      child: SizedBox.expand(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              right: -12,
              top: -8,
              child: TypeIcon(
                slug: slug,
                size: compact ? 48 : 64,
                color: ink.withValues(alpha: 0.2),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(vertical: compact ? 2 : 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    move.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style.copyWith(fontSize: compact ? 15 : 18),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.gamesBattlePp(ppLeft, move.pp),
                          maxLines: 1,
                          style: style.copyWith(fontSize: compact ? 11 : 13),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: immune ? t.mute : shell.trazo,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Padding(
                          padding: compact
                              ? const EdgeInsets.fromLTRB(5, 0, 5, 1)
                              : const EdgeInsets.fromLTRB(6, 1, 6, 2),
                          child: Text(
                            tag,
                            style: style.copyWith(
                              fontSize: compact ? 10 : 12,
                              color: immune ? t.sf : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
