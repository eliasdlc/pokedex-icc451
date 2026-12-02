import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart' show Fake;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:pokedex/app/di/providers.dart';
import 'package:pokedex/app/theme/app_theme.dart';
import 'package:pokedex/core/connectivity/connectivity_state.dart';
import 'package:pokedex/core/media/media_cache.dart';
import 'package:pokedex/features/games/domain/achievements.dart';
import 'package:pokedex/features/games/domain/gamification_repository.dart';
import 'package:pokedex/features/games/domain/team.dart';
import 'package:pokedex/features/games/presentation/games_providers.dart';
import 'package:pokedex/features/pokedex/domain/entities/poke_type.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/repositories/pokedex_repository.dart';
import 'package:pokedex/features/pokedex/presentation/favorites/favorites_screen.dart';
import 'package:pokedex/l10n/gen/app_localizations.dart';

import '../support/test_app.dart';
import 'fake_sound.dart';
import 'game_fixtures.dart' as fx;

PokemonSummary mon(
  int id,
  List<PokeType> types, {
  int hp = 60,
  String? sprite,
  BaseStats? stats,
}) => PokemonSummary(
  id: id,
  slug: 'poke-$id',
  nameEs: 'Poke $id',
  nameEn: 'Poke $id',
  generationId: 1,
  types: types,
  stats:
      stats ??
      BaseStats(
        hp: hp,
        attack: 80,
        defense: 70,
        specialAttack: 80,
        specialDefense: 70,
        speed: 60 + id,
      ),
  spriteUrl: null,
  artworkUrl: null,
  spriteFile: sprite,
  artworkFile: null,
  isFavorite: false,
);

class FakeRepo extends Fake implements PokedexRepository {
  /// [detailed] son los que ya tienen detalle; por defecto, todos.
  FakeRepo(this.pool, {Set<int>? detailed})
    : detailed = {
        ...(detailed ?? {for (final p in pool) p.id}),
      };
  final List<PokemonSummary> pool;
  final Set<int> detailed;
  final _changes = StreamController<Set<int>>.broadcast();

  /// Lo que haría una descarga que sí llega.
  void markDetailed(int id) {
    detailed.add(id);
    _changes.add({...detailed});
  }

  @override
  Future<List<PokemonSummary>> playablePokemon({
    bool requireDetail = false,
  }) async => [
    for (final p in pool)
      if (!requireDetail || detailed.contains(p.id)) p,
  ];

  @override
  Stream<Set<int>> watchDetailedIds() async* {
    yield {...detailed};
    yield* _changes.stream;
  }

  @override
  Stream<List<Generation>> watchGenerations() => Stream.value(const [
    Generation(id: 1, slug: 'generation-i', region: 'kanto'),
    Generation(id: 2, slug: 'generation-ii', region: 'johto'),
  ]);

  @override
  Stream<List<PokeType>> watchTypes() =>
      Stream.value(fx.allTypes.values.toList());

  @override
  Future<Map<(int, int), int>> typeEfficacy() async => {};

  @override
  Future<PokemonDetail?> getDetail(int id) async => fx.detail(
    pool.firstWhere((p) => p.id == id),
    moves: [
      fx.move(1, 'flamethrower', power: 90, typeId: 10),
      fx.move(2, 'slash', power: 70, typeId: 1),
      fx.move(3, 'surf', power: 90, typeId: 11),
      fx.move(4, 'vine-whip', power: 45, typeId: 12),
    ],
  );
}

class FakeGame implements GamificationRepository {
  FakeGame({
    List<TeamMember> team = const [],
    this.stats = const BattleStats(played: 2, won: 1),
  }) : team = [...team];

  final BattleStats stats;

  final saved = <TriviaScore>[];
  final battles = <bool>[];
  final leagueWinsSaved = <int>[];
  List<TeamMember> team;
  final _teamChanges = StreamController<List<TeamMember>>.broadcast();
  @override
  Future<void> saveTriviaScore(TriviaScore score) async => saved.add(score);
  @override
  Stream<List<TriviaScore>> watchRanking({int limit = 10}) =>
      Stream.value(saved);
  @override
  Stream<List<AchievementProgress>> watchAchievements() => Stream.value([]);
  @override
  Future<bool> unlock(Achievement achievement) async => true;
  @override
  Future<void> saveBattle({
    required int playerId,
    required int rivalId,
    required bool won,
    required int turns,
  }) async => battles.add(won);
  @override
  Stream<BattleStats> watchBattleStats() => Stream.value(stats);

  @override
  Stream<List<TeamMember>> watchTeam() async* {
    yield team;
    yield* _teamChanges.stream;
  }

  @override
  Future<void> saveTeam(List<TeamMember> next) async {
    team = [...next];
    _teamChanges.add(team);
  }

  @override
  Future<void> saveLeagueWin() async => leagueWinsSaved.add(1);
}

/// Pide detalle sin red: solo anota qué se pidió y, si [arrives], lo entrega.
class FakeSync extends Fake implements SyncService {
  FakeSync(this.repo, {this.arrives = true});
  final FakeRepo repo;
  final bool arrives;
  final requested = <int>[];

  @override
  Future<void> ensureDetail(int pokemonId) async {
    requested.add(pokemonId);
    if (arrives) repo.markDetailed(pokemonId);
  }
}

const _indicator = IndicatorView(
  status: IndicatorStatus.offline,
  origin: DataOrigin.localOnly,
  lastSyncedAt: null,
  isPartial: true,
  localCount: 23,
  remoteTotal: 1025,
);

/// El sprite cae al respaldo: `mediaFileProvider` no devuelve archivo.
Widget host(
  Widget child, {
  Brightness brightness = Brightness.light,
  String language = 'es',
  List<PokemonSummary> pool = const [],
  bool disableAnimations = false,
  FakeGame? game,
  FakeSound? sound,
  FakeRepo? repo,
  bool syncArrives = true,
  ServiceAvailability availability = ServiceAvailability.online,
  int seed = 1,
  List<Override> extra = const [],
  File? Function(({Uri url, MediaKind kind}) request)? media,
}) {
  final fake = repo ?? FakeRepo(pool);
  final env = testOverrides();
  final List<Override> overrides = [
    ...env.overrides,
    indicatorProvider.overrideWithValue(_indicator),
    availabilityProvider.overrideWith((ref) => Stream.value(availability)),
    pokedexRepositoryProvider.overrideWithValue(fake),
    syncServiceProvider.overrideWithValue(FakeSync(fake, arrives: syncArrives)),
    battleRandomProvider.overrideWithValue(Random(seed)),
    gamificationRepositoryProvider.overrideWithValue(game ?? FakeGame()),
    soundEffectsProvider.overrideWithValue(sound ?? FakeSound()),
    favoritesProvider.overrideWith((ref) => Stream.value(<PokemonSummary>[])),
    // Las capturas pasan [media] para dibujar los sprites reales.
    mediaFileProvider.overrideWith(
      (ref, request) async => media == null ? null : media(request),
    ),
    ...extra,
  ];
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: buildTheme(brightness),
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(disableAnimations: disableAnimations),
        child: app!,
      ),
      home: child,
    ),
  );
}
