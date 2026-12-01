import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/games/domain/battle_engine.dart';
import 'package:pokedex/features/pokedex/domain/entities/poke_type.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';

import 'game_fixtures.dart';

const efficacy = {
  (10, 12): 200, // fuego contra planta
  (10, 7): 200, // fuego contra bicho
  (11, 12): 50, // agua contra planta
  (1, 8): 0, // normal contra fantasma
};

const strong = BaseStats(
  hp: 80,
  attack: 100,
  defense: 80,
  specialAttack: 100,
  specialDefense: 80,
  speed: 100,
);

BattleMove battleMove(
  String name,
  PokeType type, {
  int power = 40,
  int accuracy = 100,
}) => BattleMove(
  name: name,
  power: power,
  accuracy: accuracy,
  type: type,
  isSpecial: false,
);

Battler battler(
  int id,
  List<PokeType> types, {
  List<BattleMove> moves = const [],
}) => Battler(
  detail: detail(summary(id, types: types, stats: strong)),
  moves: moves,
);

/// Consume el Random en el mismo orden que `attack`: precisión, crítico, variación.
int expectedDamage({
  required int seed,
  required double stab,
  required double eff,
}) {
  final r = Random(seed);
  r.nextInt(100); // tirada de precisión (100 nunca falla)
  final critical = r.nextInt(24) == 0;
  final roll = 0.85 + r.nextDouble() * 0.15;
  final atk = Battler.statAtLevel50(strong.attack);
  final def = Battler.statAtLevel50(strong.defense);
  final base = ((2 * 50 / 5 + 2) * 40 * atk / def) / 50 + 2;
  return max(1, (base * stab * eff * roll * (critical ? 1.5 : 1)).floor());
}

void main() {
  group('estadísticas a nivel 50 con IV 31 y sin EV', () {
    test('HP base 45 da 120', () {
      expect(Battler.hpAtLevel50(45), 120);
    });

    test('ataque base 49 da 69', () {
      expect(Battler.statAtLevel50(49), 69);
    });

    test('un Battler nuevo empieza con la vida llena', () {
      final b = Battler(detail: detail(summary(1)), moves: const []);
      expect(b.hp, 120);
      expect(b.maxHp, 120);
      expect(b.fainted, isFalse);
    });
  });

  group('efectividad desde la tabla local', () {
    final engine = BattleEngine(efficacy: efficacy);

    test('fuego contra planta y bicho se multiplica: x4', () {
      expect(engine.effectiveness(fire, [grass, bug]), 4.0);
    });

    test('un par que no está en la tabla cuenta como neutro', () {
      expect(engine.effectiveness(fire, [normal]), 1.0);
    });

    test('normal contra fantasma no hace daño y no cuenta como fallo', () {
      final attacker = battler(1, [normal]);
      final defender = battler(2, [ghost]);
      final result = engine.attack(
        attacker,
        defender,
        battleMove('Tackle', normal),
      );
      expect(result.damage, 0);
      expect(result.effectiveness, 0);
      expect(result.missed, isFalse);
      expect(defender.hp, defender.maxHp);
    });
  });

  group('daño con semilla fija', () {
    const seed = 7;

    test('sin STAB ni efectividad, el daño coincide con la fórmula', () {
      final engine = BattleEngine(efficacy: efficacy, random: Random(seed));
      final attacker = battler(1, [water]);
      final defender = battler(2, [normal]);
      final result = engine.attack(
        attacker,
        defender,
        battleMove('Ember', fire),
      );
      expect(result.damage, expectedDamage(seed: seed, stab: 1, eff: 1));
      expect(defender.hp, defender.maxHp - result.damage);
    });

    test('el STAB multiplica por 1.5 cuando el tipo del movimiento es del atacante', () {
      final engine = BattleEngine(efficacy: efficacy, random: Random(seed));
      final attacker = battler(1, [fire]);
      final defender = battler(2, [normal]);
      final result = engine.attack(
        attacker,
        defender,
        battleMove('Ember', fire),
      );
      expect(result.damage, expectedDamage(seed: seed, stab: 1.5, eff: 1));
      expect(
        result.damage,
        greaterThan(expectedDamage(seed: seed, stab: 1, eff: 1)),
      );
    });

    test('la efectividad x4 se aplica sobre el daño', () {
      final engine = BattleEngine(efficacy: efficacy, random: Random(seed));
      final attacker = battler(1, [water]);
      final defender = battler(2, [grass, bug]);
      final result = engine.attack(
        attacker,
        defender,
        battleMove('Ember', fire),
      );
      expect(result.effectiveness, 4.0);
      expect(result.damage, expectedDamage(seed: seed, stab: 1, eff: 4));
    });

    test('con precisión 0 el ataque siempre falla y no quita vida', () {
      final engine = BattleEngine(efficacy: efficacy, random: Random(seed));
      final defender = battler(2, [normal]);
      final result = engine.attack(
        battler(1, [fire]),
        defender,
        battleMove('Miss', fire, accuracy: 0),
      );
      expect(result.missed, isTrue);
      expect(result.damage, 0);
      expect(defender.hp, defender.maxHp);
    });

    test('la vida nunca baja de 0', () {
      final engine = BattleEngine(efficacy: efficacy, random: Random(seed));
      final defender = battler(2, [grass, bug])..hp = 1;
      engine.attack(battler(1, [fire]), defender, battleMove('Ember', fire));
      expect(defender.hp, 0);
      expect(defender.fainted, isTrue);
    });
  });

  group('IA y orden del turno', () {
    final engine = BattleEngine(efficacy: efficacy, random: Random(3));

    test(
      'bestMove elige el súper eficaz aunque otro tenga más poder y STAB',
      () {
        final bodySlam = battleMove('Body Slam', normal, power: 85);
        final ember = battleMove('Ember', fire);
        final rival = battler(1, [normal], moves: [bodySlam, ember]);
        final target = battler(2, [grass, bug]);
        // Body Slam: 85 x 1.5 (STAB) = 127.5. Ember: 40 x 4 = 160.
        expect(engine.bestMove(rival, target), same(ember));
      },
    );

    test('ataca primero el más rápido', () {
      final fast = Battler(
        detail: detail(summary(1, stats: strong)),
        moves: const [],
      );
      final slow = Battler(detail: detail(summary(2)), moves: const []);
      expect(engine.playerGoesFirst(fast, slow), isTrue);
      expect(engine.playerGoesFirst(slow, fast), isFalse);
    });
  });

  group('pickMoves', () {
    final engine = BattleEngine(efficacy: efficacy);

    test(
      'toma 4 movimientos de daño, sin los de estado, prefiriendo el STAB',
      () {
        final d = detail(
          summary(4, types: [fire]),
          moves: [
            move(
              1,
              'growl',
              power: null,
              typeId: 1,
              damageClass: DamageClass.status,
            ),
            move(2, 'scratch', power: 40, typeId: 1),
            move(
              3,
              'ember',
              power: 40,
              typeId: 10,
              damageClass: DamageClass.special,
            ),
            move(4, 'slash', power: 70, typeId: 1),
            move(
              5,
              'flamethrower',
              power: 90,
              typeId: 10,
              damageClass: DamageClass.special,
            ),
            move(6, 'mega-punch', power: 75, typeId: 1),
            move(7, 'water-gun', power: 40, typeId: 11),
          ],
        );
        final picked = engine.pickMoves(d, allTypes);
        expect(picked.map((m) => m.name), [
          'Flamethrower',
          'Ember',
          'Mega Punch',
          'Slash',
        ]);
        expect(picked.first.isSpecial, isTrue);
      },
    );

    test('sin movimientos de daño cae en Tackle de tipo normal', () {
      final picked = engine.pickMoves(
        detail(summary(5, types: [grass])),
        allTypes,
      );
      expect(picked, hasLength(1));
      expect(picked.single.name, 'Tackle');
      expect(picked.single.type, normal);
    });
  });
}
