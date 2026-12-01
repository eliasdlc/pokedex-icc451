import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../shared/l10n_x.dart';
import '../../games/domain/achievements.dart';
import '../../games/presentation/games_providers.dart';

class AchievementTile extends StatelessWidget {
  const AchievementTile({super.key, required this.progress});

  final AchievementProgress progress;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final done = progress.unlocked;
    final stateColor = done ? t.success : t.mute;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: t.sf,
        borderRadius: BorderRadius.circular(Radii.surface),
        border: Border.all(color: t.ln, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  achievementName(l10n, progress.achievement),
                  style: context.text.labelLarge,
                ),
              ),
              Text(
                done ? l10n.perfilAchDone : l10n.perfilAchPending,
                style: context.text.labelMedium?.copyWith(color: stateColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _description(l10n, progress.achievement),
            style: context.text.labelSmall,
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: done ? 1 : 0,
              minHeight: 6,
              backgroundColor: t.sf2,
              color: t.success,
            ),
          ),
        ],
      ),
    );
  }
}

String _description(AppLocalizations l10n, Achievement a) => switch (a) {
  Achievement.firstCorrect => l10n.perfilAchDesc_firstCorrect,
  Achievement.streak5 => l10n.perfilAchDesc_streak5,
  Achievement.perfectRound => l10n.perfilAchDesc_perfectRound,
  Achievement.score1000 => l10n.perfilAchDesc_score1000,
  Achievement.firstBattleWin => l10n.perfilAchDesc_firstBattleWin,
  Achievement.fiveBattleWins => l10n.perfilAchDesc_fiveBattleWins,
  Achievement.collector10 => l10n.perfilAchDesc_collector10,
  Achievement.typeMaster => l10n.perfilAchDesc_typeMaster,
};
