import 'dart:math';

import '../../pokedex/domain/entities/poke_type.dart';
import '../../pokedex/domain/entities/pokemon_detail.dart';

/// Pokémon a nivel 50 hecho solo con datos locales: la batalla va sin red.
class Battler {
  Battler({required this.detail, required this.moves})
    : maxHp = hpAtLevel50(detail.summary.stats.hp),
      hp = hpAtLevel50(detail.summary.stats.hp);

  final PokemonDetail detail;
  final List<BattleMove> moves;
  final int maxHp;
  int hp;

  bool get fainted => hp <= 0;
  List<PokeType> get types => detail.summary.types;

  /// Fórmula de la serie principal con IV 31 y sin EV.
  static int hpAtLevel50(int base) => ((2 * base + 31) * 50 / 100).floor() + 60;
  static int statAtLevel50(int base) =>
      ((2 * base + 31) * 50 / 100).floor() + 5;
}

class BattleMove {
  const BattleMove({
    required this.name,
    required this.power,
    required this.accuracy,
    required this.type,
    required this.isSpecial,
    this.pp = 35,
  });
  final String name;
  final int power;
  final int accuracy;
  final PokeType type;
  final bool isSpecial;

  /// Usos máximos; 35 cuando PokéAPI no lo trae, el valor de Placaje.
  final int pp;
}

class AttackResult {
  const AttackResult({
    required this.attacker,
    required this.move,
    required this.damage,
    required this.effectiveness,
    required this.missed,
    required this.critical,
  });
  final Battler attacker;
  final BattleMove move;
  final int damage;
  final double effectiveness;
  final bool missed;
  final bool critical;
}

class BattleEngine {
  BattleEngine({required this.efficacy, Random? random})
    : _random = random ?? Random();

  /// (tipo atacante, tipo defensor) -> factor x100, desde la base local.
  final Map<(int, int), int> efficacy;
  final Random _random;

  /// Hasta cuatro movimientos de daño, con preferencia por STAB y los más fuertes.
  /// `seen` evita el mismo movimiento por versión y método.
  List<BattleMove> pickMoves(PokemonDetail detail, Map<int, PokeType> types) {
    final seen = <int>{};
    final damaging =
        detail.moves
            .where(
              (m) =>
                  (m.power ?? 0) > 0 &&
                  m.damageClass != DamageClass.status &&
                  seen.add(m.id),
            )
            .toList()
          ..sort((a, b) {
            int score(PokemonMove m) =>
                (m.power ?? 0) +
                (detail.summary.types.any((t) => t.id == m.typeId) ? 40 : 0);
            return score(b).compareTo(score(a));
          });
    final chosen = damaging
        .take(4)
        .map(
          (m) => BattleMove(
            name: m.displayName,
            power: m.power!,
            accuracy: m.accuracy ?? 100,
            type: types[m.typeId] ?? detail.summary.types.first,
            isSpecial: m.damageClass == DamageClass.special,
            pp: m.pp ?? 35,
          ),
        );
    if (chosen.isNotEmpty) return chosen.toList();
    final normal = types[1] ?? detail.summary.types.first;
    return [
      BattleMove(
        name: 'Tackle',
        power: 40,
        accuracy: 100,
        type: normal,
        isSpecial: false,
      ),
    ];
  }

  double effectiveness(PokeType moveType, List<PokeType> defender) =>
      defender.fold(
        1.0,
        (acc, t) => acc * (efficacy[(moveType.id, t.id)] ?? 100) / 100,
      );

  /// Crítico como desde la 6.ª generación: 1/24 y x1.5.
  AttackResult attack(Battler attacker, Battler defender, BattleMove move) {
    final missed = _random.nextInt(100) >= move.accuracy;
    final eff = effectiveness(move.type, defender.types);
    if (missed || eff == 0) {
      return AttackResult(
        attacker: attacker,
        move: move,
        damage: 0,
        effectiveness: eff,
        missed: missed,
        critical: false,
      );
    }
    final a = attacker.detail.summary.stats;
    final d = defender.detail.summary.stats;
    final atk = Battler.statAtLevel50(
      move.isSpecial ? a.specialAttack : a.attack,
    );
    final def = Battler.statAtLevel50(
      move.isSpecial ? d.specialDefense : d.defense,
    );
    final stab = attacker.types.any((t) => t.id == move.type.id) ? 1.5 : 1.0;
    final critical = _random.nextInt(24) == 0;
    final roll = 0.85 + _random.nextDouble() * 0.15;
    final base = ((2 * 50 / 5 + 2) * move.power * atk / def) / 50 + 2;
    final damage = max(
      1,
      (base * stab * eff * roll * (critical ? 1.5 : 1)).floor(),
    );
    defender.hp = max(0, defender.hp - damage);
    return AttackResult(
      attacker: attacker,
      move: move,
      damage: damage,
      effectiveness: eff,
      missed: false,
      critical: critical,
    );
  }

  BattleMove bestMove(Battler attacker, Battler defender) {
    double expected(BattleMove m) =>
        m.power *
        m.accuracy /
        100 *
        effectiveness(m.type, defender.types) *
        (attacker.types.any((t) => t.id == m.type.id) ? 1.5 : 1);
    return attacker.moves.reduce((a, b) => expected(a) >= expected(b) ? a : b);
  }

  /// Quién ataca primero en el turno: el más rápido; empate, al azar.
  bool playerGoesFirst(Battler player, Battler rival) {
    final p = player.detail.summary.stats.speed;
    final r = rival.detail.summary.stats.speed;
    return p == r ? _random.nextBool() : p > r;
  }
}
