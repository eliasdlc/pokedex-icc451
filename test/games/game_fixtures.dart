import 'package:pokedex/features/pokedex/domain/entities/poke_type.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';

// Ids reales de PokéAPI: normal 1, bug 7, ghost 8, fire 10, water 11, grass 12.
const normal = PokeType(
  id: 1,
  slug: 'normal',
  nameEs: 'Normal',
  nameEn: 'Normal',
);
const bug = PokeType(id: 7, slug: 'bug', nameEs: 'Bicho', nameEn: 'Bug');
const ghost = PokeType(
  id: 8,
  slug: 'ghost',
  nameEs: 'Fantasma',
  nameEn: 'Ghost',
);
const fire = PokeType(id: 10, slug: 'fire', nameEs: 'Fuego', nameEn: 'Fire');
const water = PokeType(id: 11, slug: 'water', nameEs: 'Agua', nameEn: 'Water');
const grass = PokeType(
  id: 12,
  slug: 'grass',
  nameEs: 'Planta',
  nameEn: 'Grass',
);

const allTypes = {1: normal, 7: bug, 8: ghost, 10: fire, 11: water, 12: grass};

PokemonSummary summary(
  int id, {
  List<PokeType> types = const [normal],
  BaseStats stats = const BaseStats(
    hp: 45,
    attack: 49,
    defense: 49,
    specialAttack: 65,
    specialDefense: 65,
    speed: 45,
  ),
}) => PokemonSummary(
  id: id,
  slug: 'poke-$id',
  nameEs: 'Poke $id',
  nameEn: 'Poke $id',
  generationId: 1,
  types: types,
  stats: stats,
  spriteUrl: null,
  artworkUrl: null,
  spriteFile: '/local/$id.png',
  artworkFile: null,
  isFavorite: false,
);

PokemonMove move(
  int id,
  String slug, {
  required int? power,
  required int typeId,
  DamageClass damageClass = DamageClass.physical,
  int? accuracy = 100,
}) => PokemonMove(
  id: id,
  slug: slug,
  versionGroupId: 1,
  method: MoveLearnMethod.levelUp,
  level: 1,
  power: power,
  accuracy: accuracy,
  pp: 35,
  typeId: typeId,
  damageClass: damageClass,
);

PokemonDetail detail(PokemonSummary s, {List<PokemonMove> moves = const []}) =>
    PokemonDetail(
      summary: s,
      height: 7,
      weight: 69,
      flavorEs: null,
      flavorEn: null,
      eggGroups: const [],
      captureRate: 45,
      isLegendary: false,
      isMythical: false,
      shinyArtworkUrl: null,
      abilities: const [],
      moves: moves,
      evolution: null,
      matchups: const TypeMatchups({}),
      lastSyncedAt: null,
      isTampered: false,
    );
