/// Datos fijos de la serie: viven aquí y no en la base para pintar las regiones antes de la primera sincronización.
class RegionInfo {
  const RegionInfo({
    required this.generationId,
    required this.name,
    required this.firstId,
    required this.lastId,
    required this.starterIds,
  });

  /// Coincide con el id de generación de PokéAPI.
  final int generationId;
  final String name;

  final int firstId;
  final int lastId;

  final List<int> starterIds;

  int get size => lastId - firstId + 1;

  /// Se redondea hacia abajo: 100 % solo si no falta ninguno.
  int savedPercent(int saved) => (saved * 100 ~/ size).clamp(0, 100);
}

const regions = <RegionInfo>[
  RegionInfo(
    generationId: 1,
    name: 'Kanto',
    firstId: 1,
    lastId: 151,
    starterIds: [1, 4, 7],
  ),
  RegionInfo(
    generationId: 2,
    name: 'Johto',
    firstId: 152,
    lastId: 251,
    starterIds: [152, 155, 158],
  ),
  RegionInfo(
    generationId: 3,
    name: 'Hoenn',
    firstId: 252,
    lastId: 386,
    starterIds: [252, 255, 258],
  ),
  RegionInfo(
    generationId: 4,
    name: 'Sinnoh',
    firstId: 387,
    lastId: 493,
    starterIds: [387, 390, 393],
  ),
  RegionInfo(
    generationId: 5,
    name: 'Unova',
    firstId: 494,
    lastId: 649,
    starterIds: [495, 498, 501],
  ),
  RegionInfo(
    generationId: 6,
    name: 'Kalos',
    firstId: 650,
    lastId: 721,
    starterIds: [650, 653, 656],
  ),
  RegionInfo(
    generationId: 7,
    name: 'Alola',
    firstId: 722,
    lastId: 809,
    starterIds: [722, 725, 728],
  ),
  RegionInfo(
    generationId: 8,
    name: 'Galar',
    firstId: 810,
    lastId: 905,
    starterIds: [810, 813, 816],
  ),
  RegionInfo(
    generationId: 9,
    name: 'Paldea',
    firstId: 906,
    lastId: 1025,
    starterIds: [906, 909, 912],
  ),
];
