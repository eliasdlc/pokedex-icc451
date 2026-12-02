import 'dart:math';

import '../../pokedex/domain/entities/poke_type.dart';
import '../../pokedex/domain/entities/pokemon_detail.dart';
import 'battle_items.dart';

/// Un Pokémon con nivel, hecho solo con datos locales: la batalla va sin red.
class Battler {
  Battler({
    required this.detail,
    required this.moves,
    this.level = 50,
    this.heldItem,
  }) : maxHp = hpAt(detail.summary.stats.hp, level),
       hp = hpAt(detail.summary.stats.hp, level),
       pp = [for (final m in moves) m.pp];

  final PokemonDetail detail;
  final List<BattleMove> moves;
  final int level;
  final HeldItem? heldItem;
  final int maxHp;
  int hp;

  /// Usos que quedan de cada movimiento, en el orden de [moves].
  final List<int> pp;

  /// Una baya o la Banda Focus se gastan una vez por combate.
  bool itemSpent = false;

  bool get fainted => hp <= 0;
  List<PokeType> get types => detail.summary.types;
  bool get hasPp => pp.any((p) => p > 0);

  /// La baya o la banda que sigue disponible, si la hay.
  HeldItem? get activeItem => itemSpent ? null : heldItem;

  int get speed => statAt(detail.summary.stats.speed, level);

  /// Fórmula de la serie principal con IV 31 y sin EV.
  static int hpAt(int base, int level) =>
      ((2 * base + 31) * level / 100).floor() + level + 10;
  static int statAt(int base, int level) =>
      ((2 * base + 31) * level / 100).floor() + 5;

  static int hpAtLevel50(int base) => hpAt(base, 50);
  static int statAtLevel50(int base) => statAt(base, 50);

  /// Entre rondas del torneo: vida, usos y objeto vuelven a estar completos.
  void restoreAll() {
    hp = maxHp;
    itemSpent = false;
    for (var i = 0; i < pp.length; i++) {
      pp[i] = moves[i].pp;
    }
  }
}

class BattleMove {
  const BattleMove({
    required this.name,
    required this.power,
    required this.accuracy,
    required this.type,
    required this.isSpecial,
    this.pp = 35,
    this.isStruggle = false,
  });

  /// Lo que se usa cuando ya no queda ningún uso: sin tipo, con retroceso.
  BattleMove.struggle(PokeType type)
    : this(
        name: 'Struggle',
        power: 50,
        accuracy: 100,
        type: type,
        isSpecial: false,
        isStruggle: true,
      );

  final String name;
  final int power;
  final int accuracy;
  final PokeType type;
  final bool isSpecial;

  /// Usos máximos; 35 cuando PokéAPI no lo trae, el valor de Placaje.
  final int pp;
  final bool isStruggle;
}

class AttackResult {
  const AttackResult({
    required this.attacker,
    required this.move,
    required this.damage,
    required this.effectiveness,
    required this.missed,
    required this.critical,
    this.sashHeld = false,
  });
  final Battler attacker;
  final BattleMove move;
  final int damage;
  final double effectiveness;
  final bool missed;
  final bool critical;

  /// La Banda Focus dejó al rival con 1 PS.
  final bool sashHeld;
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

  /// Crítico como desde la 6.ª generación: 1/24 y x1.5. Consume el Random en
  /// este orden: precisión, crítico, variación.
  AttackResult attack(Battler attacker, Battler defender, BattleMove move) {
    final missed = _random.nextInt(100) >= move.accuracy;
    final eff = move.isStruggle
        ? 1.0
        : effectiveness(move.type, defender.types);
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
    var atk = Battler.statAt(
      move.isSpecial ? a.specialAttack : a.attack,
      attacker.level,
    );
    if (!move.isSpecial && attacker.heldItem == HeldItem.choiceBand) {
      atk = (atk * 1.5).floor();
    }
    final def = Battler.statAt(
      move.isSpecial ? d.specialDefense : d.defense,
      defender.level,
    );
    final stab =
        !move.isStruggle && attacker.types.any((t) => t.id == move.type.id)
        ? 1.5
        : 1.0;
    final critical = _random.nextInt(24) == 0;
    final roll = 0.85 + _random.nextDouble() * 0.15;
    final base =
        ((2 * attacker.level / 5 + 2) * move.power * atk / def) / 50 + 2;
    var damage = max(
      1,
      (base * stab * eff * roll * (critical ? 1.5 : 1)).floor(),
    );
    // La banda solo salva desde la vida llena y se gasta al hacerlo.
    var sashHeld = false;
    if (defender.activeItem == HeldItem.focusSash &&
        defender.hp == defender.maxHp &&
        damage >= defender.hp) {
      damage = defender.hp - 1;
      defender.itemSpent = true;
      sashHeld = true;
    }
    defender.hp = max(0, defender.hp - damage);
    return AttackResult(
      attacker: attacker,
      move: move,
      damage: damage,
      effectiveness: eff,
      missed: false,
      critical: critical,
      sashHeld: sashHeld,
    );
  }

  /// Baya que se come al bajar de la mitad; null si no le toca.
  HeldItem? eatBerry(Battler b) {
    final item = b.activeItem;
    if (item == null || !item.isBerry || b.fainted) return null;
    if (b.hp * 2 > b.maxHp) return null;
    final heal = item == HeldItem.oranBerry ? 10 : (b.maxHp * 0.25).floor();
    b.hp = min(b.maxHp, b.hp + heal);
    b.itemSpent = true;
    return item;
  }

  /// Restos: 1/16 de los PS al final del turno. Devuelve lo curado.
  int leftoversHeal(Battler b) {
    if (b.heldItem != HeldItem.leftovers || b.fainted || b.hp >= b.maxHp) {
      return 0;
    }
    final before = b.hp;
    b.hp = min(b.maxHp, b.hp + max(1, b.maxHp ~/ 16));
    return b.hp - before;
  }

  /// Lo que valdría el movimiento contra [defender]: poder, precisión, tipo y STAB.
  double expectedValue(BattleMove m, Battler attacker, Battler defender) =>
      m.power *
      m.accuracy /
      100 *
      effectiveness(m.type, defender.types) *
      (attacker.types.any((t) => t.id == m.type.id) ? 1.5 : 1) *
      (!m.isSpecial && attacker.heldItem == HeldItem.choiceBand ? 1.5 : 1);

  /// Los movimientos con usos; si no queda ninguno, todos.
  Iterable<int> usableMoves(Battler attacker) {
    final usable = [
      for (var i = 0; i < attacker.moves.length; i++)
        if (attacker.pp[i] > 0) i,
    ];
    return usable.isEmpty
        ? List.generate(attacker.moves.length, (i) => i)
        : usable;
  }

  BattleMove bestMove(Battler attacker, Battler defender) {
    final candidates = usableMoves(attacker).map((i) => attacker.moves[i]);
    return candidates.reduce(
      (a, b) =>
          expectedValue(a, attacker, defender) >=
              expectedValue(b, attacker, defender)
          ? a
          : b,
    );
  }

  /// Quién ataca primero en el turno: el más rápido; empate, al azar.
  bool playerGoesFirst(Battler player, Battler rival) {
    final p = player.speed;
    final r = rival.speed;
    return p == r ? _random.nextBool() : p > r;
  }
}
