import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../shared/l10n_x.dart';
import '../../domain/battle_engine.dart';
import 'hp_bar.dart';
import 'mini_sprite.dart';

/// Tu equipo en combate: quién está en campo, cuánta vida le queda y a quién se puede elegir.
class BattleTeamList extends StatelessWidget {
  const BattleTeamList({
    super.key,
    required this.team,
    required this.active,
    required this.hpOf,
    required this.enabled,
    required this.onTap,
  });

  final List<Battler> team;
  final int active;
  final int Function(Battler) hpOf;
  final bool Function(int index) enabled;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final lang = context.languageCode;
    return Column(
      children: [
        for (var i = 0; i < team.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Opacity(
              opacity: enabled(i) ? 1 : 0.6,
              child: Material(
                color: t.sf,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(Radii.block),
                  side: BorderSide(color: i == active ? t.ac : t.ln),
                ),
                child: Semantics(
                  button: true,
                  enabled: enabled(i),
                  label: _semantics(context, i),
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(Radii.block),
                    onTap: enabled(i) ? () => onTap(i) : null,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 64),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            MiniSprite(team[i].detail.summary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          team[i].detail.summary.localizedName(
                                            lang,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: context.text.titleMedium,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        l10n.gamesBattleLevel(team[i].level),
                                        style: context.text.bodyMedium,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  HpBar(ratio: hpOf(team[i]) / team[i].maxHp),
                                  const SizedBox(height: 2),
                                  Text(
                                    _status(context, i),
                                    style: context.text.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _status(BuildContext context, int i) {
    final l10n = context.l10n;
    final hp = hpOf(team[i]);
    if (hp <= 0) return l10n.battleSwitchFainted;
    final points = l10n.gamesBattleHp(hp, team[i].maxHp);
    return i == active ? '${l10n.battleSwitchActive}, $points' : points;
  }

  String _semantics(BuildContext context, int i) =>
      '${team[i].detail.summary.localizedName(context.languageCode)}, '
      '${_status(context, i)}';
}
