import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../../app/home_tab.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/audio/sound_effects.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../shared/l10n_x.dart';
import '../../../shared/layout/wide_layout.dart';
import '../../../shared/widgets/pokedex_header.dart';
import '../../../shared/widgets/pokeball_navbar.dart' show NavTab;
import '../../pokedex/presentation/favorites/favorites_screen.dart';
import '../domain/achievements.dart';
import '../domain/trivia_engine.dart';
import 'battle_screen.dart';
import 'games_providers.dart';
import 'trivia_screen.dart';
import 'widgets/game_card.dart';
import 'widgets/game_card_art.dart';
import 'widgets/pokedex_progress.dart';

class PlayScreen extends ConsumerWidget {
  const PlayScreen({super.key, this.onOpenCatalog});

  final VoidCallback? onOpenCatalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final battles = ref.watch(battleStatsProvider).value;
    final indicator = ref.watch(indicatorProvider);
    final total = indicator.remoteTotal;
    final showcase =
        ref.watch(playShowcaseProvider).value ?? PlayShowcase.empty;
    final picks = showcase.picks;
    final best = ref.watch(rankingProvider).value?.firstOrNull?.score;
    final reduceMotion = shouldReduceMotion(context, ref);
    // Los Pokémon de las tarjetas cambian cada vez que se entra a la pestaña.
    ref.listen(homeTabProvider, (_, tab) {
      if (tab == NavTab.play.index) ref.invalidate(playShowcaseProvider);
    });
    // Fuera de build (ref.listen): build debe ser puro.
    ref.listen(favoritesProvider, (_, next) {
      if ((next.value?.length ?? 0) >= 10) {
        unawaited(
          ref
              .read(gamificationRepositoryProvider)
              .unlock(Achievement.collector10),
        );
      }
    });

    final trivia = GameCard(
      typeSlug: 'water',
      title: l10n.gamesTriviaCardTitle,
      body: l10n.gamesTriviaCardBody,
      art: TriviaCardArt(pokemon: picks.firstOrNull),
      records: [
        GameRecord(
          Icons.emoji_events_outlined,
          best == null ? l10n.playRecordNone : l10n.playRecordBest(best),
        ),
      ],
      needNote: _need(l10n, TriviaEngine.minimumPool - showcase.saved),
      reduceMotion: reduceMotion,
      onTap: () {
        playSfx(ref, Sfx.tap);
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const TriviaScreen()),
        );
      },
    );
    final battle = GameCard(
      typeSlug: 'dark',
      title: l10n.gamesBattleCardTitle,
      body: l10n.battleCardBodyModes,
      art: BattleCardArt(
        left: picks.elementAtOrNull(1),
        right: picks.elementAtOrNull(2) ?? picks.firstOrNull,
      ),
      records: [
        GameRecord(
          Icons.sports_kabaddi_outlined,
          l10n.playRecordWins(battles?.won ?? 0),
        ),
        if ((battles?.leagueWins ?? 0) > 0)
          GameRecord(
            Icons.workspace_premium_outlined,
            l10n.battleLeagueWins(battles!.leagueWins),
          ),
      ],
      needNote: _need(l10n, BattleScreen.minimumPool - showcase.withDetail),
      reduceMotion: reduceMotion,
      onTap: () {
        playSfx(ref, Sfx.tap);
        Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const BattleScreen()),
        );
      },
    );
    const cardGap = 14.0;

    return Scaffold(
      appBar: PokedexHeader(
        title: l10n.playTitle,
        detail: battles == null || battles.played == 0
            ? null
            : l10n.battleStats(battles.won, battles.played),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          WideLayout.start(context),
          Gaps.screen,
          WideLayout.end(context),
          WideLayout.navClearance(context),
        ),
        children: [
          // Sin total del catálogo (primer arranque sin red) no hay progreso que mostrar.
          if (total != null && total > 0) ...[
            PokedexProgress(
              saved: indicator.localCount,
              total: total,
              onTap: onOpenCatalog,
            ),
            const SizedBox(height: Gaps.sibling),
          ],
          // En horizontal los dos juegos quedan lado a lado, sin desplazar.
          if (WideLayout.of(context))
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: trivia),
                const SizedBox(width: cardGap),
                Expanded(child: battle),
              ],
            )
          else ...[
            trivia,
            const SizedBox(height: cardGap),
            battle,
          ],
        ],
      ),
    );
  }

  String? _need(AppLocalizations l10n, int missing) =>
      missing > 0 ? l10n.playNeedMore(missing) : null;
}
