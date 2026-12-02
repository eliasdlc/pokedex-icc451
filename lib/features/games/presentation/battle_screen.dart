import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/audio/sound_effects.dart';
import '../../../shared/l10n_x.dart';
import '../../../shared/layout/wide_layout.dart';
import '../../../shared/widgets/choice_pill.dart';
import '../../../shared/widgets/pokedex_header.dart';
import '../../../shared/widgets/state_message.dart';
import '../../pokedex/domain/entities/pokemon_summary.dart';
import '../domain/battle_modes.dart';
import '../domain/gamification_repository.dart' show BattleStats;
import '../domain/team.dart';
import 'battle_arena_screen.dart';
import 'battle_labels.dart';
import 'games_providers.dart';
import 'team_screen.dart';
import 'widgets/battle_picker.dart';

/// El menú de Batalla: dificultad, equipo y los cuatro modos.
class BattleScreen extends ConsumerStatefulWidget {
  const BattleScreen({super.key});

  /// Pokémon con detalle guardado para combatir sin red: el tuyo y uno rival.
  static const minimumPool = 2;

  @override
  ConsumerState<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends ConsumerState<BattleScreen> {
  Difficulty _difficulty = Difficulty.normal;

  void _push(Widget screen) {
    playSfx(ref, Sfx.tap);
    unawaited(
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen)),
    );
  }

  void _open(BattleMode mode, List<TeamMember> team) {
    if (mode == BattleMode.quick) {
      return _push(_QuickPickScreen(difficulty: _difficulty));
    }
    _push(
      team.isEmpty
          ? const TeamScreen()
          : BattleArenaScreen(mode: mode, difficulty: _difficulty, team: team),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stats = ref.watch(battleStatsProvider).value;
    final pool = ref.watch(detailedPoolProvider).value;
    final detailedIds = {
      for (final p in pool ?? const <PokemonSummary>[]) p.id,
    };
    // Un miembro sin detalle no puede pelear: el equipo se filtra con lo que hay.
    final team = [
      for (final m in ref.watch(teamProvider).value ?? const <TeamMember>[])
        if (detailedIds.contains(m.pokemonId)) m,
    ];
    return Scaffold(
      appBar: PokedexHeader(
        title: l10n.gamesBattleCardTitle,
        detail: stats == null || stats.played == 0
            ? null
            : l10n.playRecordWins(stats.won),
      ),
      body: pool == null
          ? const SizedBox.shrink()
          : pool.length < BattleScreen.minimumPool
          ? SafeArea(
              child: StateMessage(
                icon: Icons.sports_kabaddi_outlined,
                title: l10n.battleTitle,
                body: l10n.battleNeedDetails,
                actionLabel: l10n.battleMyTeam,
                action: () => _push(const TeamScreen()),
              ),
            )
          : _content(context, team, stats),
    );
  }

  Widget _content(BuildContext context, List<TeamMember> team, BattleStats? s) {
    final l10n = context.l10n;
    final teamCount = ref.watch(teamProvider).value?.length ?? 0;
    // En horizontal la lista se centra con ancho de lectura.
    final side = WideLayout.side(context);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        side,
        Gaps.screen,
        side,
        MediaQuery.paddingOf(context).bottom + Gaps.section,
      ),
      children: [
        _Tile(
          icon: Icons.groups_outlined,
          title: l10n.battleMyTeam,
          body: l10n.battleMyTeamCount(teamCount),
          onTap: () => _push(const TeamScreen()),
        ),
        const SizedBox(height: Gaps.section),
        Semantics(
          header: true,
          child: Text(
            l10n.battleDifficultyTitle,
            style: context.text.headlineMedium,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final d in Difficulty.values)
              ChoicePill(
                label: difficultyName(l10n, d),
                selected: d == _difficulty,
                onTap: () => setState(() => _difficulty = d),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l10n.battleDifficultyHint(_difficulty.rivalLevel),
          style: context.text.bodyMedium,
        ),
        const SizedBox(height: Gaps.section),
        Semantics(
          header: true,
          child: Text(
            l10n.battleModesTitle,
            style: context.text.headlineMedium,
          ),
        ),
        const SizedBox(height: 8),
        for (final mode in BattleMode.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Tile(
              icon: modeIcon(mode),
              title: modeTitle(l10n, mode),
              body: mode != BattleMode.quick && team.isEmpty
                  ? l10n.battleModeNeedTeam
                  : modeBody(l10n, mode),
              onTap: () => _open(mode, team),
            ),
          ),
        if ((s?.leagueWins ?? 0) > 0)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              l10n.battleLeagueWins(s!.leagueWins),
              style: context.text.bodyMedium,
            ),
          ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.body,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: t.sf,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.surface),
        side: BorderSide(color: t.ln),
      ),
      child: Semantics(
        button: true,
        label: '$title, $body',
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.surface),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: t.sf2,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: t.ink),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: context.text.titleMedium),
                        Text(body, style: context.text.bodyMedium),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: t.mute),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// El combate rápido es un Pokémon contra otro: se elige uno de los que tienen detalle.
class _QuickPickScreen extends ConsumerWidget {
  const _QuickPickScreen({required this.difficulty});

  final Difficulty difficulty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final pool = ref.watch(detailedPoolProvider).value ?? const [];
    return Scaffold(
      appBar: PokedexHeader(
        title: l10n.battleModeQuick,
        detail: difficultyName(l10n, difficulty),
      ),
      body: SafeArea(
        child: BattlePicker(
          pool: pool,
          onPick: (p) {
            playSfx(ref, Sfx.tap);
            unawaited(
              Navigator.pushReplacement(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => BattleArenaScreen(
                    mode: BattleMode.quick,
                    difficulty: difficulty,
                    team: [TeamMember(pokemonId: p.id)],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
