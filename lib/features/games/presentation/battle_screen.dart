import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/audio/sound_effects.dart';
import '../../../shared/l10n_x.dart';
import '../../../shared/widgets/pokedex_header.dart';
import '../../../shared/widgets/pokedex_key.dart';
import '../../../shared/widgets/state_message.dart';
import '../../pokedex/domain/entities/poke_type.dart';
import '../../pokedex/domain/entities/pokemon_summary.dart';
import '../domain/achievements.dart';
import '../domain/battle_engine.dart';
import 'games_providers.dart';
import 'widgets/battle_dialog.dart';
import 'widgets/battle_move_tile.dart';
import 'widgets/battle_picker.dart';
import 'widgets/battle_scene.dart';

class BattleScreen extends ConsumerStatefulWidget {
  const BattleScreen({super.key});

  /// Pokémon con detalle guardado para combatir sin red: el tuyo y uno rival.
  static const minimumPool = 2;

  @override
  ConsumerState<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends ConsumerState<BattleScreen> {
  List<PokemonSummary>? _pool;
  BattleEngine? _engine;
  Battler? _player;
  Battler? _rival;

  /// null es "tu turno" o el resultado; se calcula al construir por el idioma.
  String? _message;
  int _playerHits = 0;
  int _rivalHits = 0;
  bool _busy = false;
  int _turns = 0;
  bool? _won;
  final _ppLeft = <BattleMove, int>{};

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final repository = ref.read(pokedexRepositoryProvider);
    final pool = await repository.playablePokemon(requireDetail: true);
    final efficacy = await repository.typeEfficacy();
    if (!mounted) return;
    setState(() {
      _pool = pool..sort((a, b) => a.id.compareTo(b.id));
      _engine = BattleEngine(efficacy: efficacy);
    });
  }

  Future<Battler?> _battler(int id, Map<int, PokeType> types) async {
    final detail = await ref.read(pokedexRepositoryProvider).getDetail(id);
    if (detail == null || !detail.isComplete) return null;
    return Battler(detail: detail, moves: _engine!.pickMoves(detail, types));
  }

  Future<void> _choose(PokemonSummary pick) async {
    playSfx(ref, Sfx.tap);
    // Se lee de la base: typesProvider podría no haber emitido aún.
    final allTypes = await ref
        .read(pokedexRepositoryProvider)
        .watchTypes()
        .first;
    final types = {for (final t in allTypes) t.id: t};
    final rivals = _pool!.where((p) => p.id != pick.id).toList();
    final rivalPick = rivals[Random().nextInt(rivals.length)];
    final player = await _battler(pick.id, types);
    final rival = await _battler(rivalPick.id, types);
    if (player == null || rival == null || !mounted) return;
    setState(() {
      _player = player;
      _rival = rival;
      _message = null;
      _playerHits = 0;
      _rivalHits = 0;
      _turns = 0;
      _won = null;
      _ppLeft
        ..clear()
        ..addAll({for (final m in player.moves) m: m.pp});
    });
    unawaited(playCry(ref, player.detail.summary));
    unawaited(playCry(ref, rival.detail.summary));
  }

  /// Espera a que el mensaje aparezca y se lea, para que cada cambio de PS caiga con su texto.
  Future<void> _say(String text, {required bool reduceMotion}) async {
    if (!mounted) return;
    setState(() => _message = text);
    final reveal = reduceMotion ? Duration.zero : BattleDialog.revealTime(text);
    await Future<void>.delayed(reveal + const Duration(milliseconds: 500));
  }

  Future<void> _useMove(BattleMove move) async {
    if (_busy || _won != null) return;
    final engine = _engine!;
    final player = _player!;
    final rival = _rival!;
    final l10n = context.l10n;
    final lang = context.languageCode;
    final messenger = ScaffoldMessenger.of(context);
    // Se lee antes de los awaits y vale para todo el turno.
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        ref.read(reduceMotionSettingProvider);
    setState(() {
      _busy = true;
      _ppLeft[move] = max(0, (_ppLeft[move] ?? move.pp) - 1);
    });
    _turns++;

    final playerFirst = engine.playerGoesFirst(player, rival);
    final order = playerFirst
        ? [
            (player, rival, move),
            (rival, player, engine.bestMove(rival, player)),
          ]
        : [
            (rival, player, engine.bestMove(rival, player)),
            (player, rival, move),
          ];

    for (final (attacker, defender, m) in order) {
      if (attacker.fainted || defender.fainted) break;
      final name = attacker.detail.summary.localizedName(lang);
      await _say(l10n.battleUsed(name, m.name), reduceMotion: reduceMotion);
      if (!mounted) return;
      // Daño tras nombrar el ataque: la barra baja mientras se lee el resultado.
      final result = engine.attack(attacker, defender, m);
      setState(() {
        if (result.damage > 0) {
          if (defender == player) {
            _playerHits++;
          } else {
            _rivalHits++;
          }
        }
      });
      if (result.damage > 0) {
        playSfx(
          ref,
          result.effectiveness > 1
              ? Sfx.hitSuper
              : result.effectiveness < 1
              ? Sfx.hitWeak
              : Sfx.hit,
        );
      }
      if (defender.fainted) {
        playSfx(ref, Sfx.faint);
        unawaited(playCry(ref, defender.detail.summary));
      }
      final notes = <String>[
        if (result.damage > 0) l10n.battleDamage(result.damage),
        if (result.missed)
          l10n.battleMissed
        else ...[
          if (result.critical) l10n.battleCritical,
          if (result.effectiveness == 0) l10n.battleNoEffect,
          if (result.effectiveness > 1) l10n.battleSuper,
          if (result.effectiveness > 0 && result.effectiveness < 1)
            l10n.battleNotVery,
        ],
      ];
      for (final note in notes) {
        await _say(note, reduceMotion: reduceMotion);
      }
      if (attacker == player && result.effectiveness >= 4) {
        unawaited(
          unlockAndAnnounce(ref, messenger, l10n, Achievement.typeMaster),
        );
      }
    }
    if (!mounted) return;

    if (player.fainted || rival.fainted) {
      final won = rival.fainted;
      playSfx(ref, won ? Sfx.victory : Sfx.defeat);
      setState(() {
        _won = won;
        _message = won ? l10n.battleWon : l10n.battleLost;
      });
      final repo = ref.read(gamificationRepositoryProvider);
      await repo.saveBattle(
        playerId: player.detail.summary.id,
        rivalId: rival.detail.summary.id,
        won: won,
        turns: _turns,
      );
      if (won) {
        await unlockAndAnnounce(
          ref,
          messenger,
          l10n,
          Achievement.firstBattleWin,
        );
        final stats = await repo.watchBattleStats().first;
        if (stats.won >= 5) {
          await unlockAndAnnounce(
            ref,
            messenger,
            l10n,
            Achievement.fiveBattleWins,
          );
        }
      }
    }
    if (mounted) {
      setState(() {
        _busy = false;
        if (_won == null) _message = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final summary = _player == null
        ? l10n.gamesBattleSummary
        : '${l10n.gamesBattleSummary}, ${l10n.gamesBattleLevel(50)}';
    return Scaffold(
      appBar: PokedexHeader(title: l10n.gamesBattleCardTitle, detail: summary),
      body: _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final l10n = context.l10n;
    final pool = _pool;
    if (pool == null) return const SizedBox.shrink();
    if (pool.length < BattleScreen.minimumPool) {
      return SafeArea(
        child: StateMessage(
          icon: Icons.sports_kabaddi_outlined,
          title: l10n.battleTitle,
          body: l10n.battleNeedDetails,
        ),
      );
    }
    if (_player == null) {
      return SafeArea(
        child: BattlePicker(pool: pool, onPick: _choose),
      );
    }
    return _arena(context);
  }

  Widget _arena(BuildContext context) {
    final l10n = context.l10n;
    final lang = context.languageCode;
    final player = _player!;
    final rival = _rival!;
    final reduceMotion = shouldReduceMotion(context, ref);
    final outOfPp = player.moves.every((m) => (_ppLeft[m] ?? m.pp) == 0);
    final message =
        _message ??
        (_won == null
            ? l10n.battleYourTurn(player.detail.summary.localizedName(lang))
            : _won!
            ? l10n.battleWon
            : l10n.battleLost);
    return SingleChildScrollView(
      child: Column(
        children: [
          BattleScene(
            player: player,
            rival: rival,
            playerHits: _playerHits,
            rivalHits: _rivalHits,
            reduceMotion: reduceMotion,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gaps.screen),
            child: Column(
              children: [
                BattleDialog(
                  message: message,
                  reduceMotion: reduceMotion,
                  showArrow: _busy,
                ),
                const SizedBox(height: Gaps.sibling),
                if (_won == null)
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: BattleMoveTile.height + PokedexKey.depth,
                    padding: EdgeInsets.zero,
                    children: [
                      for (final m in player.moves)
                        BattleMoveTile(
                          move: m,
                          ppLeft: _ppLeft[m] ?? m.pp,
                          immune:
                              _engine!.effectiveness(m.type, rival.types) == 0,
                          // Sin PP en ningún ataque se deja usar cualquiera, para no trabar el combate.
                          enabled:
                              !_busy && ((_ppLeft[m] ?? m.pp) > 0 || outOfPp),
                          onTap: () => _useMove(m),
                        ),
                    ],
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: PokedexKey(
                      label: l10n.playAgain,
                      onPressed: () {
                        playSfx(ref, Sfx.tap);
                        setState(() => _player = null);
                      },
                    ),
                  ),
                SizedBox(
                  height: MediaQuery.paddingOf(context).bottom + Gaps.section,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
