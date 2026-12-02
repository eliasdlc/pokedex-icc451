import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/audio/sound_effects.dart';
import '../../../shared/l10n_x.dart';
import '../../../shared/layout/wide_layout.dart';
import '../../../shared/widgets/pokedex_header.dart';
import '../../../shared/widgets/pokedex_key.dart';
import '../../../shared/widgets/type_chip.dart';
import '../../pokedex/domain/entities/pokemon_summary.dart';
import '../domain/team.dart';
import 'battle_labels.dart';
import 'games_providers.dart';
import 'team_picker_screen.dart';
import 'widgets/held_item_sheet.dart';
import 'widgets/mini_sprite.dart';

/// Hasta seis Pokémon, cada uno con su objeto: se guarda en la base del teléfono.
class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key});

  Future<void> _save(WidgetRef ref, List<TeamMember> team) =>
      ref.read(gamificationRepositoryProvider).saveTeam(team);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final team = ref.watch(teamProvider).value ?? const <TeamMember>[];
    final catalog = {
      for (final p
          in ref.watch(pickerCatalogProvider).value ?? const <PokemonSummary>[])
        p.id: p,
    };
    final full = team.length >= TeamMember.maxSize;
    return Scaffold(
      appBar: PokedexHeader(
        title: l10n.teamTitle,
        detail: l10n.battleMyTeamCount(team.length),
      ),
      // En horizontal la lista se centra con ancho de lectura.
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          WideLayout.side(context),
          Gaps.screen,
          WideLayout.side(context),
          MediaQuery.paddingOf(context).bottom + Gaps.section,
        ),
        children: [
          if (team.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: Gaps.sibling),
              child: Text(l10n.teamEmpty, style: context.text.bodyLarge),
            ),
          for (var i = 0; i < team.length; i++)
            if (catalog[team[i].pokemonId] case final pokemon?)
              _MemberRow(
                pokemon: pokemon,
                member: team[i],
                onItem: () async {
                  playSfx(ref, Sfx.tap);
                  final name = pokemon.localizedName(context.languageCode);
                  final picked = await showHeldItemSheet(
                    context,
                    pokemonName: name,
                    current: team[i].heldItem,
                  );
                  if (picked == null) return;
                  playSfx(ref, Sfx.item);
                  await _save(ref, [
                    for (var j = 0; j < team.length; j++)
                      j == i ? team[j].withItem(picked.item) : team[j],
                  ]);
                },
                onRemove: () {
                  playSfx(ref, Sfx.tap);
                  unawaited(
                    _save(ref, [
                      for (var j = 0; j < team.length; j++)
                        if (j != i) team[j],
                    ]),
                  );
                },
              ),
          const SizedBox(height: 4),
          PokedexKey(
            label: l10n.teamAdd,
            onPressed: full
                ? null
                : () {
                    playSfx(ref, Sfx.tap);
                    unawaited(
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const TeamPickerScreen(),
                        ),
                      ),
                    );
                  },
          ),
          if (full)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                l10n.teamFull,
                textAlign: TextAlign.center,
                style: context.text.bodyMedium,
              ),
            ),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.pokemon,
    required this.member,
    required this.onItem,
    required this.onRemove,
  });

  final PokemonSummary pokemon;
  final TeamMember member;
  final VoidCallback onItem;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final name = pokemon.localizedName(context.languageCode);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: t.sf,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.block),
          side: BorderSide(color: t.ln),
        ),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label:
                    '${l10n.teamItemChange(name)}, '
                    '${heldItemName(l10n, member.heldItem)}',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(Radii.block),
                  onTap: onItem,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 0, 6),
                    child: Row(
                      children: [
                        MiniSprite(pokemon),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    heldItemIcon(member.heldItem),
                                    size: 16,
                                    color: t.mute,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      heldItemName(l10n, member.heldItem),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.text.bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        for (final type in pokemon.types)
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: TypeChip(type, compact: true),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: l10n.teamRemove(name),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: onRemove,
              icon: Icon(Icons.close, color: t.mute),
            ),
          ],
        ),
      ),
    );
  }
}
