import 'dart:math';

enum BattleMode {
  /// Un Pokémon contra otro.
  quick,

  /// Tu equipo contra uno del mismo tamaño.
  team,

  /// Eliminación de 8 entrenadores: tres rondas seguidas.
  tournament,

  /// Alto Mando de cuatro y Campeón, sin curación entre combates.
  league,
}

enum Difficulty {
  easy(45),
  normal(50),
  hard(55);

  const Difficulty(this.rivalLevel);

  /// Tu equipo siempre pelea a nivel 50.
  final int rivalLevel;
}

/// Un rival de una serie; [typeSlug] es el tipo temático de la Liga.
class Opponent {
  const Opponent({required this.name, this.typeSlug});
  final String name;
  final String? typeSlug;
}

/// Nombres inventados: ninguno es de un personaje oficial.
const leagueOpponents = [
  Opponent(name: 'Nereida', typeSlug: 'water'),
  Opponent(name: 'Braulio', typeSlug: 'fire'),
  Opponent(name: 'Selene', typeSlug: 'ghost'),
  Opponent(name: 'Tadeo', typeSlug: 'rock'),
  Opponent(name: 'Ivanna', typeSlug: 'dragon'),
];

const _tournamentNames = [
  'Marisol',
  'Octavio',
  'Lidia',
  'Gaspar',
  'Anselma',
  'Rufino',
  'Dalila',
];

/// La serie de combates de un modo como máquina de estados: dice a quién toca
/// pelear, si hay que curar entre combates y cómo termina.
class BattleRun {
  BattleRun._(this.mode, this.opponents);

  /// Los rivales del torneo salen al azar de siete nombres.
  factory BattleRun.start(BattleMode mode, {Random? random}) {
    final rng = random ?? Random();
    return switch (mode) {
      BattleMode.quick || BattleMode.team => BattleRun._(mode, [
        Opponent(name: _tournamentNames[rng.nextInt(_tournamentNames.length)]),
      ]),
      BattleMode.tournament => BattleRun._(mode, [
        for (final name in ([..._tournamentNames]..shuffle(rng)).take(3))
          Opponent(name: name),
      ]),
      BattleMode.league => BattleRun._(mode, leagueOpponents),
    };
  }

  final BattleMode mode;
  final List<Opponent> opponents;

  int _stage = 0;
  bool _eliminated = false;

  int get stage => _stage;
  int get stageCount => opponents.length;
  Opponent get current => opponents[min(_stage, stageCount - 1)];
  bool get eliminated => _eliminated;
  bool get completed => !_eliminated && _stage >= stageCount;
  bool get isOver => _eliminated || completed;

  /// El torneo cura al equipo entre rondas; la Liga no.
  bool get healsBetweenStages => mode == BattleMode.tournament;

  /// Pelear en retirada solo existe en el combate rápido.
  bool get canFlee => mode == BattleMode.quick;

  /// Registra el resultado del combate de la etapa actual.
  void report({required bool won}) {
    if (isOver) return;
    if (won) {
      _stage++;
    } else {
      _eliminated = true;
    }
  }
}
