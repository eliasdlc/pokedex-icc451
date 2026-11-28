import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../shared/l10n_x.dart';
import '../../../../shared/widgets/game_window.dart';
import 'hp_bar.dart';

class BattleHpBox extends StatelessWidget {
  const BattleHpBox({
    super.key,
    required this.name,
    required this.level,
    required this.hp,
    required this.maxHp,
    this.showNumbers = false,
    this.reduceMotion = false,
  });

  final String name;
  final int level;
  final int hp;
  final int maxHp;
  final bool showNumbers;
  final bool reduceMotion;

  static const width = 170.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final percent = (hp / maxHp * 100).round();
    return Semantics(
      container: true,
      label: l10n.gamesBattleHpSemantics(name, percent),
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        child: GameWindow(
          radius: 12,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: hp.toDouble()),
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 600),
            curve: Curves.easeOut,
            builder: (context, shown, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.gameText.copyWith(fontSize: 17),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      l10n.gamesBattleLevel(level),
                      style: context.gameText.copyWith(
                        fontSize: 14,
                        color: t.mute,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                HpBar(ratio: shown / maxHp),
                if (showNumbers) ...[
                  const SizedBox(height: 6),
                  Text(
                    l10n.gamesBattleHp(shown.round(), maxHp),
                    style: context.gameText.copyWith(
                      fontSize: 14,
                      color: t.body,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
