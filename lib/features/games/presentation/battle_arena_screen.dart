import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/shell_tokens.dart';
import '../../../core/audio/sound_effects.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../../shared/l10n_x.dart';
import '../../../shared/layout/wide_layout.dart';
import '../../../shared/widgets/pokedex_header.dart';
import '../../../shared/widgets/pokedex_key.dart';
import '../../../shared/widgets/state_message.dart';
import '../domain/achievements.dart';
import '../domain/battle_engine.dart';
import '../domain/battle_items.dart';
import '../domain/battle_modes.dart';
import '../domain/battle_session.dart';
import '../domain/battle_setup.dart';
import '../domain/team.dart';
import 'battle_labels.dart';
import 'games_providers.dart';
import 'widgets/battle_action_menu.dart';
import 'widgets/battle_dialog.dart';
import 'widgets/battle_hp_box.dart';
import 'widgets/battle_move_tile.dart';
import 'widgets/battle_roster.dart';
import 'widgets/battle_scene.dart';
import 'widgets/battle_sprite.dart';
import 'widgets/battle_team_list.dart';
import 'widgets/grass_platform.dart';

enum _Panel { menu, moves, bag, bagTarget, switchTo, replace }

/// Un combate completo de cualquier modo: la lógica vive en [BattleSession] y
/// aquí solo se cuentan sus sucesos con mensajes, sonidos y barras de PS.
class BattleArenaScreen extends ConsumerStatefulWidget {
  const BattleArenaScreen({
    super.key,
    required this.mode,
    required this.difficulty,
    required this.team,
  });

  final BattleMode mode;
  final Difficulty difficulty;
  final List<TeamMember> team;

  @override
  ConsumerState<BattleArenaScreen> createState() => _BattleArenaScreenState();
}

class _BattleArenaScreenState extends ConsumerState<BattleArenaScreen> {
  BattleSetup? _setup;
  late final BattleRun _run;
  late final Bag _bag;
  List<Battler> _mine = const [];
  BattleSession? _session;
  bool _noRivals = false;

  Battler? _shownPlayer;
  Battler? _shownRival;
  final _shownHp = <Battler, int>{};

  /// Rivales que ya salieron al campo en esta etapa; el resto es una Pokébola.
  final _seenRivals = <Battler>{};
  int _playerHits = 0;
  int _rivalHits = 0;

  /// null es "tu turno": el texto se arma al construir por el idioma.
  String? _message;
  bool _busy = true;
  _Panel _panel = _Panel.menu;
  BagItem? _pendingItem;

  /// Qué pasó con el combate de esta etapa, cuando ya terminó.
  bool? _stageWon;
  bool _fled = false;
  bool _healedNote = false;

  @override
  void initState() {
    super.initState();
    _run = BattleRun.start(widget.mode, random: ref.read(battleRandomProvider));
    _bag = Bag.forMode(widget.mode);
    unawaited(_init());
  }

  Future<void> _init() async {
    final setup = await createBattleSetup(ref);
    final mine = await setup.playerTeam(widget.team);
    if (!mounted) return;
    if (mine.isEmpty) return setState(() => _noRivals = true);
    _setup = setup;
    _mine = mine;
    await _startStage();
  }

  bool get _reduceMotion =>
      MediaQuery.disableAnimationsOf(context) ||
      ref.read(reduceMotionSettingProvider);

  Future<void> _startStage() async {
    final setup = _setup!;
    final l10n = context.l10n;
    final size = widget.mode == BattleMode.quick ? 1 : _mine.length;
    final rivalTeam = await setup.rivalTeam(
      size: size,
      difficulty: widget.difficulty,
      randomTeam: widget.mode == BattleMode.quick,
      opponent: _run.current,
      against: _mine,
      exclude: {for (final b in _mine) b.detail.summary.id},
    );
    if (!mounted) return;
    if (rivalTeam.isEmpty) return setState(() => _noRivals = true);
    final me = Combatant(name: 'player', team: _mine, bag: _bag)
      ..active = _mine.indexWhere((b) => !b.fainted);
    final session = BattleSession(
      engine: setup.engine,
      player: me,
      rival: setup.rivalCombatant(
        opponent: _run.current,
        team: rivalTeam,
        mode: widget.mode,
        difficulty: widget.difficulty,
      ),
      difficulty: widget.difficulty,
      canFlee: _run.canFlee,
      random: ref.read(battleRandomProvider),
    );
    setState(() {
      _session = session;
      _shownPlayer = me.current;
      _shownRival = session.rival.current;
      _seenRivals
        ..clear()
        ..add(session.rival.current);
      _shownHp
        ..clear()
        ..addAll({
          for (final b in [..._mine, ...rivalTeam]) b: b.hp,
        });
      _playerHits = 0;
      _rivalHits = 0;
      _stageWon = null;
      _fled = false;
      _panel = _Panel.menu;
      _busy = true;
      _message = null;
    });
    if (_healedNote) {
      _healedNote = false;
      await _say(l10n.battleHealedBetween);
    }
    await _replay(session.start());
    _afterEvents();
  }

  /// Espera a que el mensaje aparezca y se lea: cada cambio de PS cae con su texto.
  Future<void> _say(String text) async {
    if (!mounted) return;
    setState(() => _message = text);
    final reveal = _reduceMotion
        ? Duration.zero
        : BattleDialog.revealTime(text);
    await Future<void>.delayed(reveal + const Duration(milliseconds: 500));
  }

  String _name(Battler b) =>
      b.detail.summary.localizedName(context.languageCode);

  Future<void> _replay(List<BattleEvent> events) async {
    for (final e in events) {
      if (!mounted) return;
      await _show(e);
    }
  }

  Future<void> _show(BattleEvent e) async {
    final l10n = context.l10n;
    final trainer = _run.current.name;
    final messenger = ScaffoldMessenger.of(context);
    switch (e) {
      case SentOut():
        setState(() {
          if (e.side == Side.player) {
            _shownPlayer = e.battler;
          } else {
            _shownRival = e.battler;
            _seenRivals.add(e.battler);
          }
        });
        unawaited(playCry(ref, e.battler.detail.summary));
        await _say(
          e.side == Side.rival
              ? l10n.battleSentOutRival(trainer, _name(e.battler))
              : l10n.battleSentOutPlayer(_name(e.battler)),
        );
      case MoveUsed():
        await _say(
          e.move.isStruggle
              ? l10n.battleStruggle(_name(e.battler))
              : l10n.battleUsed(_name(e.battler), e.move.name),
        );
      case Missed():
        await _say(l10n.battleMissed);
      case Hit():
        setState(() {
          _shownHp[e.target] = e.hpAfter;
          if (e.damage > 0) _hit(e.side);
        });
        if (e.damage > 0) {
          playSfx(
            ref,
            e.effectiveness > 1
                ? Sfx.hitSuper
                : e.effectiveness < 1
                ? Sfx.hitWeak
                : Sfx.hit,
          );
        }
        final notes = [
          if (e.damage > 0) l10n.battleDamage(e.damage),
          if (e.critical) l10n.battleCritical,
          if (e.effectiveness == 0) l10n.battleNoEffect,
          if (e.effectiveness > 1) l10n.battleSuper,
          if (e.effectiveness > 0 && e.effectiveness < 1) l10n.battleNotVery,
        ];
        for (final note in notes) {
          await _say(note);
        }
        if (e.side == Side.rival && e.effectiveness >= 4) {
          unawaited(
            unlockAndAnnounce(ref, messenger, l10n, Achievement.typeMaster),
          );
        }
      case SashHeld():
        await _say(l10n.battleSashHeld(_name(e.battler)));
      case Recoil():
        setState(() {
          _shownHp[e.battler] = e.hpAfter;
          _hit(e.side);
        });
        playSfx(ref, Sfx.hit);
        await _say(l10n.battleRecoil(_name(e.battler)));
      case Fainted():
        playSfx(ref, Sfx.faint);
        unawaited(playCry(ref, e.battler.detail.summary));
        await _say(l10n.battleFainted(_name(e.battler)));
      case BerryEaten():
        setState(() => _shownHp[e.battler] = e.hpAfter);
        playSfx(ref, Sfx.heal);
        await _say(
          l10n.battleBerryEaten(_name(e.battler), heldItemName(l10n, e.item)),
        );
      case LeftoversHealed():
        setState(() => _shownHp[e.battler] = e.hpAfter);
        playSfx(ref, Sfx.heal);
        await _say(l10n.battleLeftoversHealed(_name(e.battler)));
      case BagItemUsed():
        setState(() => _shownHp[e.battler] = e.hpAfter);
        playSfx(ref, e.item.revives ? Sfx.item : Sfx.heal);
        final item = bagItemName(l10n, e.item);
        await _say(
          e.side == Side.player
              ? l10n.battleBagUsedPlayer(item, _name(e.battler))
              : l10n.battleBagUsedRival(trainer, item, _name(e.battler)),
        );
      case Switched():
        setState(() {
          if (e.side == Side.player) {
            _shownPlayer = e.to;
          } else {
            _shownRival = e.to;
            _seenRivals.add(e.to);
          }
        });
        unawaited(playCry(ref, e.to.detail.summary));
        await _say(
          e.side == Side.player
              ? l10n.battleSwitchedPlayer(_name(e.from), _name(e.to))
              : l10n.battleSwitchedRival(trainer, _name(e.to)),
        );
      case FleeTried():
        await _say(e.escaped ? l10n.battleFleeOk : l10n.battleFleeFail);
    }
  }

  void _hit(Side target) {
    if (target == Side.player) {
      _playerHits++;
    } else {
      _rivalHits++;
    }
  }

  /// Tras contar un turno: seguir, elegir relevo o cerrar el combate.
  void _afterEvents() {
    if (!mounted) return;
    final session = _session!;
    if (session.isOver) {
      unawaited(_endStage());
    } else if (session.needsReplacement) {
      setState(() {
        _busy = false;
        _panel = _Panel.replace;
        _message = context.l10n.battleSwitchForced(
          _name(session.player.current),
        );
      });
    } else {
      setState(() {
        _busy = false;
        _panel = _Panel.menu;
        _message = null;
      });
    }
  }

  Future<void> _act(BattleAction action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _panel = _Panel.menu;
      _pendingItem = null;
    });
    await _replay(_session!.playTurn(action));
    _afterEvents();
  }

  Future<void> _replace(int index) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _panel = _Panel.menu;
    });
    await _replay(_session!.replacePlayer(index));
    _afterEvents();
  }

  Future<void> _endStage() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final session = _session!;
    final repo = ref.read(gamificationRepositoryProvider);
    if (session.fled) {
      setState(() {
        _busy = false;
        _fled = true;
        _stageWon = false;
        _message = l10n.battleFled;
      });
      return;
    }
    final won = session.winner == Side.player;
    _run.report(won: won);
    playSfx(ref, won ? Sfx.victory : Sfx.defeat);
    setState(() {
      _busy = false;
      _stageWon = won;
      _message = _resultMessage(l10n, won);
    });
    await repo.saveBattle(
      playerId: session.player.current.detail.summary.id,
      rivalId: session.rival.current.detail.summary.id,
      won: won,
      turns: session.turns,
    );
    if (!won) return;
    await unlockAndAnnounce(ref, messenger, l10n, Achievement.firstBattleWin);
    final stats = await repo.watchBattleStats().first;
    if (stats.won >= 5) {
      await unlockAndAnnounce(ref, messenger, l10n, Achievement.fiveBattleWins);
    }
    if (_run.completed && widget.mode == BattleMode.league) {
      await repo.saveLeagueWin();
    }
  }

  String _resultMessage(AppLocalizations l10n, bool won) {
    if (_run.stageCount == 1) return won ? l10n.battleWon : l10n.battleLost;
    if (!_run.isOver) return l10n.battleWon;
    final league = widget.mode == BattleMode.league;
    if (_run.completed) {
      return league ? l10n.battleLeagueWon : l10n.battleTournamentWon;
    }
    return league ? l10n.battleLeagueLost : l10n.battleTournamentLost;
  }

  Future<void> _nextStage() async {
    playSfx(ref, Sfx.tap);
    if (_run.healsBetweenStages) {
      for (final b in _mine) {
        b.restoreAll();
      }
      _healedNote = true;
    }
    await _startStage();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final stage = stageLabel(l10n, _run);
    final detail = [?stage, l10n.battleVersus(_run.current.name)].join(', ');
    return Scaffold(
      appBar: PokedexHeader(
        title: modeTitle(l10n, widget.mode),
        detail: _session == null ? null : detail,
      ),
      body: _body(context),
    );
  }

  Widget _body(BuildContext context) {
    final l10n = context.l10n;
    if (_noRivals) {
      return SafeArea(
        child: StateMessage(
          icon: Icons.sports_kabaddi_outlined,
          title: l10n.battleTitle,
          body: l10n.battleNotEnoughRivals,
        ),
      );
    }
    final session = _session;
    if (session == null) {
      return Center(
        child: Semantics(
          liveRegion: true,
          label: l10n.battleLoading,
          child: const CircularProgressIndicator(),
        ),
      );
    }
    final reduceMotion = shouldReduceMotion(context, ref);
    final lang = context.languageCode;
    final player = _shownPlayer!;
    final rival = _shownRival!;
    final message =
        _message ??
        l10n.battleYourTurn(player.detail.summary.localizedName(lang));
    final scene = BattleScene(
      player: player,
      rival: rival,
      playerHits: _playerHits,
      rivalHits: _rivalHits,
      playerHp: _shownHp[player],
      rivalHp: _shownHp[rival],
      reduceMotion: reduceMotion,
    );
    final pad = MediaQuery.paddingOf(context);
    final actions = Column(
      children: [
        BattleDialog(
          message: message,
          reduceMotion: reduceMotion,
          showArrow: _busy,
        ),
        const SizedBox(height: Gaps.sibling),
        if (_stageWon != null) _result(context) else _controls(context),
        SizedBox(height: pad.bottom + Gaps.section),
      ],
    );
    return LayoutBuilder(
      builder: (context, box) {
        if (!WideLayout.fits(box)) {
          return SingleChildScrollView(
            child: Column(
              children: [
                scene,
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Gaps.screen),
                  child: actions,
                ),
              ],
            ),
          );
        }
        return _landscape(
          context,
          player: player,
          rival: rival,
          message: _message ?? _prompt(l10n) ?? message,
          reduceMotion: reduceMotion,
        );
      },
    );
  }

  /// Acostado el título de cada panel lo dice el diálogo: no hay sitio para otro rótulo.
  String? _prompt(AppLocalizations l10n) {
    if (_busy || _stageWon != null) return null;
    return switch (_panel) {
      _Panel.bag => l10n.battleBagTitle,
      _Panel.bagTarget => l10n.battleBagChooseTarget,
      _Panel.switchTo => l10n.battleSwitchTitle,
      _ => null,
    };
  }

  /// El campo llena la pantalla bajo la cabecera. Arriba, los dos equipos en las
  /// esquinas; abajo, el diálogo a la izquierda y las teclas al aire a la derecha.
  Widget _landscape(
    BuildContext context, {
    required Battler player,
    required Battler rival,
    required String message,
    required bool reduceMotion,
  }) {
    final l10n = context.l10n;
    final session = _session!;
    final me = session.player;
    final pad = MediaQuery.paddingOf(context);
    final left = pad.left + Gaps.sibling;
    final right = pad.right + Gaps.sibling;
    // Dos filas de teclas de 48 con 8 de aire: lo que ocupa la banda de abajo.
    const band = 104.0;
    final fieldBottom = pad.bottom + band + 8;
    final picking = switch (_panel) {
      _Panel.switchTo => (int i) => !me.team[i].fainted && i != me.active,
      _Panel.replace => (int i) => !me.team[i].fainted,
      _Panel.bagTarget => (int i) => session.canUse(me, _pendingItem!, i),
      _ => null,
    };
    final pick = _busy || _stageWon != null ? null : picking;
    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/battle/bg-meadow.png',
            fit: BoxFit.cover,
            alignment: Alignment.bottomCenter,
            filterQuality: FilterQuality.none,
            isAntiAlias: false,
            excludeFromSemantics: true,
          ),
        ),
        Positioned(
          left: left + BattleRoster.width + Gaps.sibling,
          right: right + BattleRoster.width + Gaps.sibling,
          top: 0,
          bottom: fieldBottom,
          child: _field(player, rival, reduceMotion),
        ),
        Positioned(
          left: left,
          top: Gaps.sibling,
          width: BattleRoster.width,
          child: BattleRoster(
            title: l10n.battleYourTeam,
            slots: [
              for (var i = 0; i < me.team.length; i++)
                (
                  pokemon: me.team[i].detail.summary,
                  hp: _shownHp[me.team[i]] ?? me.team[i].hp,
                  maxHp: me.team[i].maxHp,
                  active: me.team[i] == player,
                ),
            ],
            enabled: pick,
            onTap: pick == null ? null : _pickFromRoster,
          ),
        ),
        Positioned(
          right: right,
          top: Gaps.sibling,
          width: BattleRoster.width,
          child: BattleRoster(
            title: l10n.battleRivalTeam(_run.current.name),
            slots: [
              for (final b in session.rival.team)
                (
                  pokemon: _seenRivals.contains(b) ? b.detail.summary : null,
                  hp: _shownHp[b] ?? b.hp,
                  maxHp: b.maxHp,
                  active: b == rival,
                ),
            ],
          ),
        ),
        Positioned(
          left: left,
          right: right + WideLayout.actionColumn + Gaps.sibling,
          bottom: pad.bottom,
          child: BattleDialog(
            message: message,
            reduceMotion: reduceMotion,
            showArrow: _busy,
          ),
        ),
        Positioned(
          right: right,
          width: WideLayout.actionColumn,
          bottom: pad.bottom,
          child: _stageWon != null
              ? _resultWide(context)
              : _controlsWide(context),
        ),
      ],
    );
  }

  /// Las posiciones de la escena vertical, a la escala de un campo de 180 de alto.
  Widget _field(Battler player, Battler rival, bool reduceMotion) {
    final lang = context.languageCode;
    final playerHp = _shownHp[player] ?? player.hp;
    final rivalHp = _shownHp[rival] ?? rival.hp;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned(
          right: 6,
          top: 82,
          child: GrassPlatform(width: 150, height: 36),
        ),
        const Positioned(
          left: -6,
          bottom: -26,
          child: GrassPlatform(width: 190, height: 44),
        ),
        Positioned(
          right: 8,
          top: -14,
          child: BattleSprite(
            pokemon: rival.detail.summary,
            back: false,
            width: 150,
            height: 136,
            hits: _rivalHits,
            fainted: rivalHp <= 0,
            reduceMotion: reduceMotion,
          ),
        ),
        // Como en los juegos, la espalda propia se hunde detrás del diálogo.
        Positioned(
          left: 0,
          bottom: -30,
          child: BattleSprite(
            pokemon: player.detail.summary,
            back: true,
            width: 190,
            height: 190,
            hits: _playerHits,
            fainted: playerHp <= 0,
            reduceMotion: reduceMotion,
          ),
        ),
        Positioned(
          left: 0,
          top: Gaps.sibling,
          child: BattleHpBox(
            name: rival.detail.summary.localizedName(lang),
            level: rival.level,
            hp: rivalHp,
            maxHp: rival.maxHp,
            reduceMotion: reduceMotion,
          ),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: BattleHpBox(
            name: player.detail.summary.localizedName(lang),
            level: player.level,
            hp: playerHp,
            maxHp: player.maxHp,
            showNumbers: true,
            reduceMotion: reduceMotion,
          ),
        ),
      ],
    );
  }

  void _pickFromRoster(int i) {
    switch (_panel) {
      case _Panel.switchTo:
        unawaited(_act(SwitchAction(i)));
      case _Panel.replace:
        unawaited(_replace(i));
      case _Panel.bagTarget:
        unawaited(_act(ItemAction(_pendingItem!, i)));
      case _Panel.menu || _Panel.moves || _Panel.bag:
        break;
    }
  }

  /// Volver, como tecla de la carcasa junto a lo que se está eligiendo.
  Widget _backKey(_Panel to) => HeaderKey(
    icon: HeaderIcon.left,
    tooltip: context.l10n.battleBack,
    onPressed: () => _go(to),
  );

  Widget _controlsWide(BuildContext context) {
    final l10n = context.l10n;
    final session = _session!;
    final me = session.player;
    switch (_panel) {
      case _Panel.menu:
        final hasOtherAlive = me.alive.any((i) => i != me.active);
        final bagUsable = BagItem.values.any(
          (item) => _targets(item).isNotEmpty,
        );
        return BattleActionMenu(
          onFight: _busy ? null : () => _go(_Panel.moves),
          onBag: _busy || !bagUsable ? null : () => _go(_Panel.bag),
          onSwitch: _busy || !hasOtherAlive ? null : () => _go(_Panel.switchTo),
          onRun: _run.canFlee && !_busy
              ? () {
                  playSfx(ref, Sfx.tap);
                  unawaited(_act(const FleeAction()));
                }
              : null,
          showRun: _run.canFlee,
          compact: true,
        );
      case _Panel.moves:
        final player = me.current;
        final rival = session.rival.current;
        final outOfPp = !player.hasPp;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _backKey(_Panel.menu),
            const SizedBox(width: 4),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: BattleMoveTile.compactHeight + PokedexKey.depth,
                padding: EdgeInsets.zero,
                children: [
                  for (var i = 0; i < player.moves.length; i++)
                    BattleMoveTile(
                      compact: true,
                      move: player.moves[i],
                      ppLeft: player.pp[i],
                      immune:
                          session.engine.effectiveness(
                            player.moves[i].type,
                            rival.types,
                          ) ==
                          0,
                      enabled: !_busy && (player.pp[i] > 0 || outOfPp),
                      onTap: () => unawaited(_act(MoveAction(i))),
                    ),
                ],
              ),
            ),
          ],
        );
      case _Panel.bag:
        final t = context.tokens;
        final items = [
          for (final item in BagItem.values)
            if (me.bag.count(item) > 0) item,
        ];
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            _backKey(_Panel.menu),
            const SizedBox(width: 4),
            Expanded(
              child: GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: BattleMoveTile.compactHeight + PokedexKey.depth,
                padding: EdgeInsets.zero,
                children: [
                  for (final item in items)
                    PokedexKey.custom(
                      fill: t.sf,
                      outline: context.shell.trazo,
                      height: BattleMoveTile.compactHeight,
                      semanticLabel:
                          '${bagItemName(l10n, item)}, '
                          '${l10n.battleBagCount(me.bag.count(item))}, '
                          '${bagItemDescription(l10n, item)}',
                      onPressed: _targets(item).isEmpty
                          ? null
                          : () {
                              playSfx(ref, Sfx.tap);
                              setState(() {
                                _pendingItem = item;
                                _panel = _Panel.bagTarget;
                              });
                            },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              bagItemName(l10n, item),
                              maxLines: 1,
                              style: context.text.labelMedium?.copyWith(
                                color: t.ink,
                                height: 1.2,
                              ),
                            ),
                          ),
                          Text(
                            l10n.battleBagCount(me.bag.count(item)),
                            style: context.gameTextSmall.copyWith(
                              fontSize: 11,
                              color: t.mute,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      case _Panel.bagTarget:
        return Align(
          alignment: Alignment.bottomRight,
          child: _backKey(_Panel.bag),
        );
      case _Panel.switchTo:
        return Align(
          alignment: Alignment.bottomRight,
          child: _backKey(_Panel.menu),
        );
      case _Panel.replace:
        return const SizedBox.shrink();
    }
  }

  Widget _resultWide(BuildContext context) {
    final l10n = context.l10n;
    final next = _stageWon! && !_run.isOver && !_fled;
    return Row(
      children: [
        if (next) ...[
          Expanded(
            child: PokedexKey(
              label: l10n.battleContinue,
              onPressed: () => unawaited(_nextStage()),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: PokedexKey(
            label: next ? l10n.battleExit : l10n.playAgain,
            kind: next ? PokedexKeyKind.outline : PokedexKeyKind.primary,
            onPressed: () {
              playSfx(ref, Sfx.tap);
              Navigator.pop(context);
            },
          ),
        ),
      ],
    );
  }

  Widget _result(BuildContext context) {
    final l10n = context.l10n;
    final next = _stageWon! && !_run.isOver && !_fled;
    return Column(
      children: [
        if (next)
          SizedBox(
            width: double.infinity,
            child: PokedexKey(
              label: l10n.battleContinue,
              onPressed: () => unawaited(_nextStage()),
            ),
          ),
        if (next) const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: PokedexKey(
            label: next ? l10n.battleExit : l10n.playAgain,
            kind: next ? PokedexKeyKind.outline : PokedexKeyKind.primary,
            onPressed: () {
              playSfx(ref, Sfx.tap);
              Navigator.pop(context);
            },
          ),
        ),
      ],
    );
  }

  Widget _controls(BuildContext context) {
    final l10n = context.l10n;
    final session = _session!;
    final me = session.player;
    switch (_panel) {
      case _Panel.menu:
        final hasOtherAlive = me.alive.any((i) => i != me.active);
        final bagUsable = BagItem.values.any(
          (item) => _targets(item).isNotEmpty,
        );
        return BattleActionMenu(
          onFight: _busy ? null : () => _go(_Panel.moves),
          onBag: _busy || !bagUsable ? null : () => _go(_Panel.bag),
          onSwitch: _busy || !hasOtherAlive ? null : () => _go(_Panel.switchTo),
          onRun: _run.canFlee && !_busy
              ? () {
                  playSfx(ref, Sfx.tap);
                  unawaited(_act(const FleeAction()));
                }
              : null,
          showRun: _run.canFlee,
        );
      case _Panel.moves:
        return _moves(context);
      case _Panel.bag:
        return _bagPanel(context);
      case _Panel.bagTarget:
        return _panelWithBack(
          context,
          title: l10n.battleBagChooseTarget,
          back: _Panel.bag,
          child: BattleTeamList(
            team: me.team,
            active: me.active,
            hpOf: (b) => _shownHp[b] ?? b.hp,
            enabled: (i) => session.canUse(me, _pendingItem!, i),
            onTap: (i) => unawaited(_act(ItemAction(_pendingItem!, i))),
          ),
        );
      case _Panel.switchTo:
        return _panelWithBack(
          context,
          title: l10n.battleSwitchTitle,
          back: _Panel.menu,
          child: _teamPicker(
            enabled: (i) => !me.team[i].fainted && i != me.active,
            onTap: (i) => unawaited(_act(SwitchAction(i))),
          ),
        );
      case _Panel.replace:
        return _teamPicker(
          enabled: (i) => !me.team[i].fainted,
          onTap: (i) => unawaited(_replace(i)),
        );
    }
  }

  Widget _teamPicker({
    required bool Function(int) enabled,
    required ValueChanged<int> onTap,
  }) {
    final me = _session!.player;
    return BattleTeamList(
      team: me.team,
      active: me.active,
      hpOf: (b) => _shownHp[b] ?? b.hp,
      enabled: enabled,
      onTap: onTap,
    );
  }

  void _go(_Panel panel) {
    playSfx(ref, Sfx.tap);
    setState(() => _panel = panel);
  }

  List<int> _targets(BagItem item) {
    final session = _session!;
    return [
      for (var i = 0; i < session.player.team.length; i++)
        if (session.canUse(session.player, item, i)) i,
    ];
  }

  Widget _panelWithBack(
    BuildContext context, {
    required String title,
    required _Panel back,
    required Widget child,
  }) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: context.text.titleLarge),
        ),
        const SizedBox(height: 8),
        child,
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: PokedexKey(
            label: l10n.battleBack,
            kind: PokedexKeyKind.outline,
            onPressed: () => _go(back),
          ),
        ),
      ],
    );
  }

  Widget _moves(BuildContext context) {
    final session = _session!;
    final player = session.player.current;
    final rival = session.rival.current;
    final outOfPp = !player.hasPp;
    return Column(
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: BattleMoveTile.height + PokedexKey.depth,
          padding: EdgeInsets.zero,
          children: [
            for (var i = 0; i < player.moves.length; i++)
              BattleMoveTile(
                move: player.moves[i],
                ppLeft: player.pp[i],
                immune:
                    session.engine.effectiveness(
                      player.moves[i].type,
                      rival.types,
                    ) ==
                    0,
                // Sin usos en ninguno se deja elegir cualquiera: sale Forcejeo.
                enabled: !_busy && (player.pp[i] > 0 || outOfPp),
                onTap: () => unawaited(_act(MoveAction(i))),
              ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: PokedexKey(
            label: context.l10n.battleBack,
            kind: PokedexKeyKind.outline,
            onPressed: () => _go(_Panel.menu),
          ),
        ),
      ],
    );
  }

  Widget _bagPanel(BuildContext context) {
    final l10n = context.l10n;
    final session = _session!;
    final t = context.tokens;
    return _panelWithBack(
      context,
      title: l10n.battleBagTitle,
      back: _Panel.menu,
      child: Column(
        children: [
          for (final item in BagItem.values)
            if (session.player.bag.count(item) > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Opacity(
                  opacity: _targets(item).isEmpty ? 0.6 : 1,
                  child: Material(
                    color: t.sf,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(Radii.block),
                      side: BorderSide(color: t.ln),
                    ),
                    child: Semantics(
                      button: true,
                      enabled: _targets(item).isNotEmpty,
                      label:
                          '${bagItemName(l10n, item)}, '
                          '${l10n.battleBagCount(session.player.bag.count(item))}, '
                          '${bagItemDescription(l10n, item)}',
                      excludeSemantics: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(Radii.block),
                        onTap: _targets(item).isEmpty
                            ? null
                            : () {
                                playSfx(ref, Sfx.tap);
                                setState(() {
                                  _pendingItem = item;
                                  _panel = _Panel.bagTarget;
                                });
                              },
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 56),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        bagItemName(l10n, item),
                                        style: context.text.titleMedium,
                                      ),
                                      Text(
                                        bagItemDescription(l10n, item),
                                        style: context.text.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  l10n.battleBagCount(
                                    session.player.bag.count(item),
                                  ),
                                  style: context.text.titleMedium,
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
      ),
    );
  }
}
