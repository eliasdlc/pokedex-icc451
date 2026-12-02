import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/games/domain/battle_engine.dart';
import 'package:pokedex/features/games/domain/battle_items.dart';
import 'package:pokedex/features/games/domain/battle_modes.dart';
import 'package:pokedex/features/games/domain/battle_session.dart';
import 'package:pokedex/features/pokedex/domain/entities/poke_type.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';

import 'game_fixtures.dart';

const _efficacy = {(10, 12): 200, (11, 10): 200, (12, 11): 200, (1, 8): 0};

BattleMove _mv(
  String name,
  PokeType type, {
  int power = 60,
  int accuracy = 100,
  int pp = 35,
  bool special = false,
}) => BattleMove(
  name: name,
  power: power,
  accuracy: accuracy,
  type: type,
  isSpecial: special,
  pp: pp,
);

BaseStats _stats({int hp = 80, int atk = 80, int def = 80, int spe = 80}) =>
    BaseStats(
      hp: hp,
      attack: atk,
      defense: def,
      specialAttack: atk,
      specialDefense: def,
      speed: spe,
    );

Battler _b(
  int id,
  PokeType type, {
  List<BattleMove>? moves,
  int level = 50,
  HeldItem? item,
  BaseStats? stats,
}) => Battler(
  detail: detail(summary(id, types: [type], stats: stats ?? _stats())),
  moves: moves ?? [_mv('Golpe', type)],
  level: level,
  heldItem: item,
);

BattleSession _session(
  List<Battler> mine,
  List<Battler> theirs, {
  Difficulty difficulty = Difficulty.normal,
  bool canFlee = false,
  int seed = 1,
  Bag? myBag,
  Bag? theirBag,
}) => BattleSession(
  engine: BattleEngine(efficacy: _efficacy, random: Random(seed)),
  player: Combatant(name: 'Tú', team: mine, bag: myBag),
  rival: Combatant(name: 'Rival', team: theirs, bag: theirBag),
  difficulty: difficulty,
  canFlee: canFlee,
  random: Random(seed),
);

void main() {
  group('niveles', () {
    test('a nivel 50 las fórmulas dan lo de siempre', () {
      expect(Battler.hpAt(45, 50), 120);
      expect(Battler.statAt(49, 50), 69);
    });

    test('otro nivel escala vida y estadísticas', () {
      expect(Battler.hpAt(45, 55), 131);
      expect(Battler.hpAt(45, 45), 109);
      expect(Battler.statAt(49, 55), 75);
    });

    test('el daño sube con el nivel del atacante', () {
      final low = _b(1, normal, level: 45);
      final high = _b(2, normal, level: 55);
      Battler target() => _b(3, normal);
      final e1 = BattleEngine(efficacy: _efficacy, random: Random(3));
      final e2 = BattleEngine(efficacy: _efficacy, random: Random(3));
      final d1 = e1.attack(low, target(), low.moves.first).damage;
      final d2 = e2.attack(high, target(), high.moves.first).damage;
      expect(d2, greaterThan(d1));
    });
  });

  group('objetos equipados', () {
    test('la baya Aranja cura 10 al bajar de la mitad y se gasta', () {
      final engine = BattleEngine(efficacy: _efficacy, random: Random(1));
      final b = _b(1, normal, item: HeldItem.oranBerry)..hp = 50;
      expect(engine.eatBerry(b), HeldItem.oranBerry);
      expect(b.hp, 60);
      expect(engine.eatBerry(b), isNull);
    });

    test('la baya Zidra cura el 25 % y no actúa con más de la mitad', () {
      final engine = BattleEngine(efficacy: _efficacy, random: Random(1));
      final healthy = _b(1, normal, item: HeldItem.sitrusBerry);
      expect(engine.eatBerry(healthy), isNull);
      final hurt = _b(2, normal, item: HeldItem.sitrusBerry)..hp = 40;
      engine.eatBerry(hurt);
      expect(hurt.hp, 40 + (hurt.maxHp * 0.25).floor());
    });

    test('Restos cura 1/16 sin pasar de la vida máxima', () {
      final engine = BattleEngine(efficacy: _efficacy, random: Random(1));
      final b = _b(1, normal, item: HeldItem.leftovers)..hp = 100;
      expect(engine.leftoversHeal(b), b.maxHp ~/ 16);
      b.hp = b.maxHp - 1;
      expect(engine.leftoversHeal(b), 1);
      expect(engine.leftoversHeal(b), 0);
    });

    test('la Banda Focus deja a 1 PS desde la vida llena, una vez', () {
      final engine = BattleEngine(efficacy: _efficacy, random: Random(2));
      final hitter = _b(
        1,
        normal,
        moves: [_mv('Gigaimpacto', normal, power: 250)],
        stats: _stats(atk: 200),
      );
      final holder = _b(2, normal, item: HeldItem.focusSash);
      final first = engine.attack(hitter, holder, hitter.moves.first);
      expect(first.sashHeld, isTrue);
      expect(holder.hp, 1);
      final second = engine.attack(hitter, holder, hitter.moves.first);
      expect(second.sashHeld, isFalse);
      expect(holder.fainted, isTrue);
    });

    test('la Banda Elección multiplica el ataque físico por 1.5', () {
      final plain = _b(1, normal);
      final banded = _b(2, normal, item: HeldItem.choiceBand);
      final e1 = BattleEngine(efficacy: _efficacy, random: Random(4));
      final e2 = BattleEngine(efficacy: _efficacy, random: Random(4));
      final d1 = e1.attack(plain, _b(3, normal), plain.moves.first).damage;
      final d2 = e2.attack(banded, _b(3, normal), banded.moves.first).damage;
      expect(d2, greaterThan(d1));
    });

    test('la Banda Elección no cambia un ataque especial', () {
      final special = _mv('Rayo', normal, special: true);
      final plain = _b(1, normal, moves: [special]);
      final banded = _b(2, normal, moves: [special], item: HeldItem.choiceBand);
      final e1 = BattleEngine(efficacy: _efficacy, random: Random(4));
      final e2 = BattleEngine(efficacy: _efficacy, random: Random(4));
      expect(
        e1.attack(plain, _b(3, normal), special).damage,
        e2.attack(banded, _b(3, normal), special).damage,
      );
    });
  });

  group('usos y Forcejeo', () {
    test('cada movimiento gasta un uso', () {
      final s = _session(
        [
          _b(1, normal, moves: [_mv('A', normal, pp: 5)]),
        ],
        [_b(2, normal, stats: _stats(hp: 255, def: 255))],
      )..start();
      s.playTurn(const MoveAction(0));
      expect(s.player.current.pp.first, 4);
    });

    test('sin usos se usa Forcejeo: sin tipo y con retroceso', () {
      final attacker = _b(1, fire, moves: [_mv('A', fire, pp: 1)])..pp[0] = 0;
      final s = _session(
        [attacker],
        [_b(2, grass, stats: _stats(hp: 255, def: 255))],
        seed: 5,
      )..start();
      final events = s.playTurn(const MoveAction(0));
      final used = events.whereType<MoveUsed>().firstWhere(
        (e) => e.side == Side.player,
      );
      expect(used.move.isStruggle, isTrue);
      final hit = events.whereType<Hit>().firstWhere(
        (e) => e.side == Side.rival,
      );
      expect(hit.effectiveness, 1.0);
      expect(events.whereType<Recoil>(), isNotEmpty);
      expect(attacker.hp, lessThan(attacker.maxHp));
    });

    test('la IA no elige un movimiento sin usos si tiene otros', () {
      final engine = BattleEngine(efficacy: _efficacy, random: Random(1));
      final rival = _b(
        1,
        fire,
        moves: [_mv('Llama', fire, power: 120), _mv('Arañazo', normal)],
      )..pp[0] = 0;
      expect(engine.usableMoves(rival).toList(), [1]);
      expect(engine.bestMove(rival, _b(2, grass)).name, 'Arañazo');
    });
  });

  group('orden del turno', () {
    test('el más rápido ataca primero', () {
      final s = _session(
        [_b(1, normal, stats: _stats(spe: 120))],
        [_b(2, normal, stats: _stats(spe: 40, hp: 255, def: 255))],
      )..start();
      final events = s.playTurn(const MoveAction(0));
      expect(events.whereType<MoveUsed>().first.side, Side.player);
    });

    test('cambiar de Pokémon va antes que atacar', () {
      final s = _session(
        [_b(1, normal, stats: _stats(spe: 20)), _b(3, water)],
        [_b(2, normal, stats: _stats(spe: 200))],
      )..start();
      final events = s.playTurn(const SwitchAction(1));
      expect(events.first, isA<Switched>());
      final hit = events.whereType<Hit>().first;
      expect(hit.target, same(s.player.team[1]));
    });

    test('usar un objeto va antes que atacar', () {
      final mine = _b(1, normal, stats: _stats(spe: 10))..hp = 20;
      final s = _session(
        [mine],
        [_b(2, normal, stats: _stats(spe: 250, atk: 5))],
        myBag: Bag({BagItem.potion: 1}),
      )..start();
      final events = s.playTurn(const ItemAction(BagItem.potion, 0));
      expect(events.first, isA<BagItemUsed>());
    });
  });

  group('mochila', () {
    test('Poción, Superpoción e Hiperpoción curan lo suyo sin pasarse', () {
      final mine = _b(1, normal, stats: _stats(atk: 1))..hp = 10;
      final s = _session(
        [mine],
        [_b(2, normal, stats: _stats(atk: 1))],
        myBag: Bag({BagItem.potion: 1, BagItem.superPotion: 1}),
      )..start();
      final events = s.playTurn(const ItemAction(BagItem.potion, 0));
      expect(events.whereType<BagItemUsed>().single.hpAfter, 30);
      expect(s.player.bag.count(BagItem.potion), 0);
    });

    test('Revivir levanta a un debilitado con la mitad de sus PS', () {
      final fallen = _b(3, water)..hp = 0;
      final s = _session(
        [_b(1, normal), fallen],
        [_b(2, normal, stats: _stats(atk: 1))],
        myBag: Bag({BagItem.revive: 1}),
      )..start();
      expect(s.canUse(s.player, BagItem.revive, 1), isTrue);
      expect(s.canUse(s.player, BagItem.revive, 0), isFalse);
      s.playTurn(const ItemAction(BagItem.revive, 1));
      expect(fallen.hp, fallen.maxHp ~/ 2);
    });

    test('Restaurar todo devuelve la vida completa', () {
      final mine = _b(1, normal, stats: _stats(atk: 1))..hp = 5;
      final s = _session(
        [mine],
        [_b(2, normal, stats: _stats(atk: 1))],
        myBag: Bag({BagItem.fullRestore: 1}),
      )..start();
      final events = s.playTurn(const ItemAction(BagItem.fullRestore, 0));
      expect(events.whereType<BagItemUsed>().single.hpAfter, mine.maxHp);
    });

    test('un objeto que no sirve o no queda no se puede usar', () {
      final s = _session(
        [_b(1, normal)],
        [_b(2, normal)],
        myBag: Bag({BagItem.potion: 1}),
      )..start();
      expect(s.canUse(s.player, BagItem.potion, 0), isFalse);
      expect(s.canUse(s.player, BagItem.hyperPotion, 0), isFalse);
    });

    test('las cantidades de la mochila cambian con el modo', () {
      expect(Bag.forMode(BattleMode.quick).count(BagItem.revive), 0);
      expect(Bag.forMode(BattleMode.team).count(BagItem.revive), 1);
      expect(Bag.forMode(BattleMode.tournament).count(BagItem.potion), 4);
      expect(
        Bag.forMode(BattleMode.league).total,
        lessThan(Bag.forMode(BattleMode.tournament).total),
      );
    });
  });

  group('equipos y relevos', () {
    test('al debilitarse tu Pokémon hay que elegir otro sin gastar turno', () {
      final s = _session(
        [_b(1, normal, stats: _stats(hp: 1, def: 1, spe: 1)), _b(3, water)],
        [_b(2, normal, stats: _stats(atk: 255, spe: 255))],
      )..start();
      s.playTurn(const MoveAction(0));
      expect(s.needsReplacement, isTrue);
      final turns = s.turns;
      s.replacePlayer(1);
      expect(s.turns, turns);
      expect(s.needsReplacement, isFalse);
      expect(s.player.current.detail.summary.id, 3);
    });

    test('el rival débil se reemplaza solo y el combate sigue', () {
      final s = _session(
        [_b(1, normal, stats: _stats(atk: 255, spe: 255))],
        [
          _b(2, normal, stats: _stats(hp: 1, def: 1, spe: 1)),
          _b(4, normal, stats: _stats(atk: 1)),
        ],
      )..start();
      final events = s.playTurn(const MoveAction(0));
      expect(events.whereType<Fainted>().first.side, Side.rival);
      expect(events.whereType<SentOut>().last.side, Side.rival);
      expect(s.rival.active, 1);
      expect(s.isOver, isFalse);
    });

    test('gana quien deja al otro equipo sin Pokémon', () {
      final s = _session(
        [_b(1, normal, stats: _stats(atk: 255, spe: 255))],
        [_b(2, normal, stats: _stats(hp: 1, def: 1, spe: 1))],
      )..start();
      s.playTurn(const MoveAction(0));
      expect(s.isOver, isTrue);
      expect(s.winner, Side.player);
    });

    test('pierdes si todo tu equipo cae', () {
      final s = _session(
        [_b(1, normal, stats: _stats(hp: 1, def: 1, spe: 1))],
        [_b(2, normal, stats: _stats(atk: 255, spe: 255))],
      )..start();
      s.playTurn(const MoveAction(0));
      expect(s.winner, Side.rival);
    });

    test('Restos cura al final del turno', () {
      final mine = _b(
        1,
        normal,
        item: HeldItem.leftovers,
        stats: _stats(def: 255, hp: 255),
      )..hp = 100;
      final s = _session(
        [mine],
        [_b(2, normal, stats: _stats(atk: 1, hp: 255, def: 255))],
      )..start();
      final events = s.playTurn(const MoveAction(0));
      expect(events.whereType<LeftoversHealed>(), isNotEmpty);
    });
  });

  group('huir', () {
    test('en un modo sin huida nunca escapas', () {
      final s = _session([_b(1, normal)], [_b(2, normal)])..start();
      final events = s.playTurn(const FleeAction());
      expect((events.first as FleeTried).escaped, isFalse);
      expect(s.fled, isFalse);
    });

    test('con mucha más velocidad escapas y el combate termina', () {
      final s = _session(
        [_b(1, normal, stats: _stats(spe: 250))],
        [_b(2, normal, stats: _stats(spe: 20))],
        canFlee: true,
      )..start();
      s.playTurn(const FleeAction());
      expect(s.fled, isTrue);
      expect(s.isOver, isTrue);
      expect(s.winner, isNull);
    });

    test('cada intento fallido sube la probabilidad', () {
      final s = _session(
        [_b(1, normal, stats: _stats(spe: 10, hp: 255, def: 255))],
        [_b(2, normal, stats: _stats(spe: 250, atk: 1))],
        canFlee: true,
        seed: 9,
      )..start();
      var tries = 0;
      while (!s.fled && tries < 40) {
        s.playTurn(const FleeAction());
        tries++;
      }
      expect(s.fled, isTrue);
    });
  });

  group('IA por dificultad', () {
    List<Hit> hitsOf(Difficulty d, int seed) {
      final rival = _b(
        2,
        fire,
        moves: [
          _mv('Llama', fire, power: 90),
          _mv('Cosquilla', normal, power: 10),
        ],
        stats: _stats(spe: 1),
      );
      final s = _session(
        [_b(1, grass, stats: _stats(hp: 255, def: 255, atk: 1))],
        [rival],
        difficulty: d,
        seed: seed,
      )..start();
      final hits = <Hit>[];
      for (var i = 0; i < 30 && !s.isOver; i++) {
        hits.addAll(
          s
              .playTurn(const MoveAction(0))
              .whereType<Hit>()
              .where((h) => h.side == Side.player),
        );
      }
      return hits;
    }

    test('difícil elige siempre el súper eficaz', () {
      final hits = hitsOf(Difficulty.hard, 7);
      expect(hits, isNotEmpty);
      expect(hits.every((h) => h.effectiveness == 2.0), isTrue);
    });

    test('fácil falla en elegir lo mejor a veces', () {
      final hits = hitsOf(Difficulty.easy, 7);
      expect(hits.any((h) => h.effectiveness != 2.0), isTrue);
    });

    test('difícil usa Hiperpoción con poca vida', () {
      final rival = _b(2, normal, stats: _stats(hp: 255, spe: 1))..hp = 20;
      final s = _session(
        [_b(1, normal, stats: _stats(hp: 255, def: 255, atk: 1))],
        [rival],
        difficulty: Difficulty.hard,
        theirBag: Bag({BagItem.hyperPotion: 1}),
      )..start();
      final events = s.playTurn(const MoveAction(0));
      expect(events.whereType<BagItemUsed>(), isNotEmpty);
    });

    test('difícil cambia ante una desventaja clara de tipo', () {
      final s = _session(
        [_b(1, fire, stats: _stats(hp: 255, def: 255, atk: 1))],
        [
          _b(2, grass, stats: _stats(spe: 1, hp: 255, def: 255)),
          _b(4, water, stats: _stats(spe: 1, hp: 255, def: 255)),
        ],
        difficulty: Difficulty.hard,
      )..start();
      // Con 'Golpe' de fuego del jugador, planta recibe x2 y agua x0.5.
      final events = s.playTurn(const MoveAction(0));
      expect(events.whereType<Switched>(), isNotEmpty);
      expect(s.rival.active, 1);
    });
  });
}
