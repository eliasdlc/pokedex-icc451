import 'battle_modes.dart';

/// Objeto que un Pokémon lleva equipado: uno por Pokémon, elegido en Mi equipo.
enum HeldItem {
  /// +10 PS la primera vez que baja de la mitad.
  oranBerry,

  /// +25 % de los PS la primera vez que baja de la mitad.
  sitrusBerry,

  /// Recupera 1/16 de los PS al final de cada turno.
  leftovers,

  /// Aguanta con 1 PS un golpe que lo debilitaría desde la vida llena, una vez.
  focusSash,

  /// x1.5 al ataque físico.
  choiceBand;

  bool get isBerry => this == oranBerry || this == sitrusBerry;
}

/// Objetos de la mochila: usarlos gasta el turno.
enum BagItem {
  potion(20),
  superPotion(60),
  hyperPotion(120),
  revive(0),
  fullRestore(0);

  const BagItem(this.heals);

  /// PS que devuelve; 0 en los que no curan una cantidad fija.
  final int heals;

  bool get revives => this == revive;
}

/// Cantidades que quedan de cada objeto; en torneo y Liga duran toda la serie.
class Bag {
  Bag(Map<BagItem, int> counts) : _counts = {...counts};

  /// La Liga da menos que los demás modos, y el 1 contra 1 no trae Revivir.
  factory Bag.forMode(BattleMode mode) => Bag(switch (mode) {
    BattleMode.quick => {
      BagItem.potion: 3,
      BagItem.superPotion: 2,
      BagItem.hyperPotion: 1,
    },
    BattleMode.team => {
      BagItem.potion: 3,
      BagItem.superPotion: 2,
      BagItem.hyperPotion: 1,
      BagItem.revive: 1,
      BagItem.fullRestore: 1,
    },
    BattleMode.tournament => {
      BagItem.potion: 4,
      BagItem.superPotion: 3,
      BagItem.hyperPotion: 2,
      BagItem.revive: 2,
      BagItem.fullRestore: 1,
    },
    BattleMode.league => {
      BagItem.potion: 2,
      BagItem.superPotion: 1,
      BagItem.hyperPotion: 1,
      BagItem.revive: 1,
      BagItem.fullRestore: 1,
    },
  });

  final Map<BagItem, int> _counts;

  int count(BagItem item) => _counts[item] ?? 0;
  int get total => _counts.values.fold(0, (a, b) => a + b);

  /// Devuelve false si no queda ninguno.
  bool take(BagItem item) {
    if (count(item) == 0) return false;
    _counts[item] = count(item) - 1;
    return true;
  }
}
