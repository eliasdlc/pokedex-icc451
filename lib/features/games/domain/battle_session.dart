import 'dart:math';

import 'battle_engine.dart';
import 'battle_items.dart';
import 'battle_modes.dart';

enum Side { player, rival }

sealed class BattleAction {
  const BattleAction();
}

/// [index] es el lugar del movimiento; sin usos en ninguno, cualquiera vale Forcejeo.
class MoveAction extends BattleAction {
  const MoveAction(this.index);
  final int index;
}

/// [target] es el lugar del Pokémon en el equipo.
class ItemAction extends BattleAction {
  const ItemAction(this.item, this.target);
  final BagItem item;
  final int target;
}

class SwitchAction extends BattleAction {
  const SwitchAction(this.target);
  final int target;
}

class FleeAction extends BattleAction {
  const FleeAction();
}

/// Lo que pasó en un turno, en orden: la pantalla lo cuenta con sus mensajes,
/// sus sonidos y las barras de PS (`hpAfter` es la vida tras ese suceso).
sealed class BattleEvent {
  const BattleEvent(this.side);

  /// De quién es el Pokémon al que le pasa o que actúa.
  final Side side;
}

class SentOut extends BattleEvent {
  const SentOut(super.side, this.battler);
  final Battler battler;
}

class MoveUsed extends BattleEvent {
  const MoveUsed(super.side, this.battler, this.move);
  final Battler battler;
  final BattleMove move;
}

class Missed extends BattleEvent {
  const Missed(super.side, this.battler);
  final Battler battler;
}

/// [side] es el que recibe el golpe.
class Hit extends BattleEvent {
  const Hit(
    super.side,
    this.target,
    this.damage,
    this.effectiveness,
    this.critical,
    this.hpAfter,
  );
  final Battler target;
  final int damage;
  final double effectiveness;
  final bool critical;
  final int hpAfter;
}

class SashHeld extends BattleEvent {
  const SashHeld(super.side, this.battler);
  final Battler battler;
}

class Recoil extends BattleEvent {
  const Recoil(super.side, this.battler, this.damage, this.hpAfter);
  final Battler battler;
  final int damage;
  final int hpAfter;
}

class Fainted extends BattleEvent {
  const Fainted(super.side, this.battler);
  final Battler battler;
}

class BerryEaten extends BattleEvent {
  const BerryEaten(super.side, this.battler, this.item, this.hpAfter);
  final Battler battler;
  final HeldItem item;
  final int hpAfter;
}

class LeftoversHealed extends BattleEvent {
  const LeftoversHealed(super.side, this.battler, this.hpAfter);
  final Battler battler;
  final int hpAfter;
}

class BagItemUsed extends BattleEvent {
  const BagItemUsed(super.side, this.battler, this.item, this.hpAfter);
  final Battler battler;
  final BagItem item;
  final int hpAfter;
}

class Switched extends BattleEvent {
  const Switched(super.side, this.from, this.to);
  final Battler from;
  final Battler to;
}

class FleeTried extends BattleEvent {
  const FleeTried(super.side, {required this.escaped});
  final bool escaped;
}

/// Un lado del combate: su equipo, el Pokémon en campo y su mochila.
class Combatant {
  Combatant({required this.name, required this.team, Bag? bag})
    : bag = bag ?? Bag({});

  final String name;
  final List<Battler> team;
  final Bag bag;
  int active = 0;

  Battler get current => team[active];
  bool get defeated => team.every((b) => b.fainted);
  List<int> get alive => [
    for (var i = 0; i < team.length; i++)
      if (!team[i].fainted) i,
  ];
}

/// Un combate por turnos como máquina de estados, sin Flutter: la pantalla
/// pide acciones y recibe la lista de sucesos que reproduce.
class BattleSession {
  BattleSession({
    required this.engine,
    required this.player,
    required this.rival,
    this.difficulty = Difficulty.normal,
    this.canFlee = false,
    Random? random,
  }) : _random = random ?? Random();

  final BattleEngine engine;
  final Combatant player;
  final Combatant rival;
  final Difficulty difficulty;
  final bool canFlee;
  final Random _random;

  Side? _winner;
  bool _fled = false;
  int _turn = 0;
  int _lastRivalSwitch = -9;
  int _fleeAttempts = 0;

  /// Null mientras sigue el combate y también si huiste.
  Side? get winner => _winner;
  bool get fled => _fled;
  bool get isOver => _winner != null || _fled;
  int get turns => _turn;

  /// Tu Pokémon se debilitó y queda alguien: toca elegir al siguiente.
  bool get needsReplacement =>
      !isOver && player.current.fainted && player.alive.isNotEmpty;

  Combatant _of(Side side) => side == Side.player ? player : rival;
  Combatant _other(Side side) => side == Side.player ? rival : player;

  List<BattleEvent> start() => [
    SentOut(Side.rival, rival.current),
    SentOut(Side.player, player.current),
  ];

  /// Elegir al siguiente tras un debilitado no gasta turno.
  List<BattleEvent> replacePlayer(int index) {
    assert(needsReplacement && !player.team[index].fainted);
    final from = player.current;
    player.active = index;
    return [Switched(Side.player, from, player.current)];
  }

  List<BattleEvent> playTurn(BattleAction playerAction) {
    assert(!isOver && !needsReplacement);
    _turn++;
    final events = <BattleEvent>[];
    final entries = [(Side.player, playerAction), (Side.rival, _chooseRival())]
      ..sort(_byOrder);
    for (final (side, action) in entries) {
      if (isOver) break;
      // Un debilitado antes de su turno no ataca; los cambios y objetos ya pasaron.
      if (action is MoveAction && _of(side).current.fainted) continue;
      events.addAll(_perform(side, action));
      if (isOver) break;
    }
    if (!isOver) events.addAll(_endOfTurn());
    return events;
  }

  int _priority(BattleAction a) => switch (a) {
    FleeAction() => 3,
    SwitchAction() => 2,
    ItemAction() => 1,
    MoveAction() => 0,
  };

  int _byOrder((Side, BattleAction) a, (Side, BattleAction) b) {
    final byPriority = _priority(b.$2).compareTo(_priority(a.$2));
    if (byPriority != 0) return byPriority;
    final sa = _of(a.$1).current.speed;
    final sb = _of(b.$1).current.speed;
    if (sa != sb) return sb.compareTo(sa);
    return _random.nextBool() ? -1 : 1;
  }

  List<BattleEvent> _perform(Side side, BattleAction action) =>
      switch (action) {
        MoveAction() => _move(side, action.index),
        ItemAction() => _item(side, action),
        SwitchAction() => _switch(side, action.target),
        FleeAction() => _flee(),
      };

  List<BattleEvent> _move(Side side, int index) {
    final attacker = _of(side).current;
    final defender = _other(side).current;
    // El retroceso de Forcejeo pudo dejar al otro lado sin Pokémon en pie.
    if (defender.fainted) return const [];
    final struggling = !attacker.hasPp;
    final move = struggling
        ? BattleMove.struggle(attacker.types.first)
        : attacker.moves[index];
    if (!struggling) attacker.pp[index] = max(0, attacker.pp[index] - 1);
    final events = <BattleEvent>[MoveUsed(side, attacker, move)];
    final result = engine.attack(attacker, defender, move);
    final targetSide = side == Side.player ? Side.rival : Side.player;
    if (result.missed) {
      events.add(Missed(side, attacker));
    } else {
      events.add(
        Hit(
          targetSide,
          defender,
          result.damage,
          result.effectiveness,
          result.critical,
          defender.hp,
        ),
      );
      if (result.sashHeld) events.add(SashHeld(targetSide, defender));
    }
    if (defender.fainted) {
      events.add(Fainted(targetSide, defender));
    } else if (result.damage > 0) {
      final berry = engine.eatBerry(defender);
      if (berry != null) {
        events.add(BerryEaten(targetSide, defender, berry, defender.hp));
      }
    }
    if (struggling && result.damage > 0) {
      final recoil = max(1, result.damage ~/ 4);
      attacker.hp = max(0, attacker.hp - recoil);
      events.add(Recoil(side, attacker, recoil, attacker.hp));
      if (attacker.fainted) events.add(Fainted(side, attacker));
    }
    _checkEnd();
    return events;
  }

  List<BattleEvent> _item(Side side, ItemAction action) {
    final combatant = _of(side);
    final target = combatant.team[action.target];
    if (!combatant.bag.take(action.item)) return const [];
    if (action.item.revives) {
      target.hp = max(1, target.maxHp ~/ 2);
    } else if (action.item == BagItem.fullRestore) {
      target.hp = target.maxHp;
    } else {
      target.hp = min(target.maxHp, target.hp + action.item.heals);
    }
    return [BagItemUsed(side, target, action.item, target.hp)];
  }

  /// Un objeto sirve si cura a alguien que lo necesita (o revive a un debilitado).
  bool canUse(Combatant who, BagItem item, int target) {
    final b = who.team[target];
    if (who.bag.count(item) == 0) return false;
    return item.revives ? b.fainted : (!b.fainted && b.hp < b.maxHp);
  }

  List<BattleEvent> _switch(Side side, int target) {
    final combatant = _of(side);
    final from = combatant.current;
    combatant.active = target;
    if (side == Side.rival) _lastRivalSwitch = _turn;
    return [Switched(side, from, combatant.current)];
  }

  List<BattleEvent> _flee() {
    _fleeAttempts++;
    final p = player.current.speed;
    final r = max(1, rival.current.speed);
    final odds = (p * 128 ~/ r) + 30 * _fleeAttempts;
    final escaped = canFlee && (odds > 255 || _random.nextInt(256) < odds);
    if (escaped) _fled = true;
    return [FleeTried(Side.player, escaped: escaped)];
  }

  /// Restos al final del turno y el relevo del rival.
  List<BattleEvent> _endOfTurn() {
    final events = <BattleEvent>[];
    for (final side in Side.values) {
      final b = _of(side).current;
      final healed = engine.leftoversHeal(b);
      if (healed > 0) events.add(LeftoversHealed(side, b, b.hp));
    }
    if (rival.current.fainted && rival.alive.isNotEmpty) {
      final next = _bestReplacement();
      rival.active = next;
      events.add(SentOut(Side.rival, rival.current));
    }
    return events;
  }

  /// Después de un golpe: si un lado se quedó sin equipo, el combate termina.
  void _checkEnd() {
    if (rival.defeated) {
      _winner = Side.player;
    } else if (player.defeated) {
      _winner = Side.rival;
    }
  }

  // Rival: nivel de dificultad

  BattleAction _chooseRival() {
    final me = rival.current;
    final foe = player.current;
    if (difficulty == Difficulty.hard) {
      final heal = _hardHeal();
      if (heal != null) return heal;
      final swap = _hardSwitch();
      if (swap != null) return swap;
    }
    final usable = engine.usableMoves(me).toList();
    switch (difficulty) {
      case Difficulty.easy:
        return MoveAction(usable[_random.nextInt(usable.length)]);
      case Difficulty.normal:
        // Casi siempre lo mejor, a veces un movimiento cualquiera.
        if (_random.nextDouble() < 0.25) {
          return MoveAction(usable[_random.nextInt(usable.length)]);
        }
        return MoveAction(_bestIndex(me, foe, usable));
      case Difficulty.hard:
        return MoveAction(_bestIndex(me, foe, usable));
    }
  }

  int _bestIndex(Battler me, Battler foe, List<int> usable) => usable.reduce(
    (a, b) =>
        engine.expectedValue(me.moves[a], me, foe) >=
            engine.expectedValue(me.moves[b], me, foe)
        ? a
        : b,
  );

  /// Difícil usa una Hiperpoción cuando le queda poca vida.
  BattleAction? _hardHeal() {
    final me = rival.current;
    if (me.hp * 100 > me.maxHp * 35) return null;
    return canUse(rival, BagItem.hyperPotion, rival.active)
        ? ItemAction(BagItem.hyperPotion, rival.active)
        : null;
  }

  /// Difícil cambia cuando tu Pokémon le pega muy fuerte y otro aguanta mejor.
  BattleAction? _hardSwitch() {
    if (_turn - _lastRivalSwitch < 3) return null;
    final foe = player.current;
    double threat(Battler b) => foe.moves.fold(
      0.0,
      (best, m) => max(best, engine.effectiveness(m.type, b.types)),
    );
    if (threat(rival.current) < 2) return null;
    final reserves = [
      for (final i in rival.alive)
        if (i != rival.active && threat(rival.team[i]) <= 1) i,
    ];
    if (reserves.isEmpty) return null;
    reserves.sort(
      (a, b) => threat(rival.team[a]).compareTo(threat(rival.team[b])),
    );
    return SwitchAction(reserves.first);
  }

  /// Quien sale cuando el rival pierde a uno: el que mejor le pega a tu Pokémon.
  int _bestReplacement() {
    final foe = player.current;
    if (difficulty == Difficulty.easy) return rival.alive.first;
    double score(Battler b) => b.moves.fold(
      0.0,
      (best, m) => max(best, engine.expectedValue(m, b, foe)),
    );
    return rival.alive.reduce(
      (a, b) => score(rival.team[a]) >= score(rival.team[b]) ? a : b,
    );
  }
}
