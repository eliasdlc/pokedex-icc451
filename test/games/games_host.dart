import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart' show Fake;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:pokedex/app/di/providers.dart';
import 'package:pokedex/app/theme/app_theme.dart';
import 'package:pokedex/core/connectivity/connectivity_state.dart';
import 'package:pokedex/features/games/domain/achievements.dart';
import 'package:pokedex/features/games/domain/gamification_repository.dart';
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

PokemonSummary mon(int id, List<PokeType> types, {int hp = 60}) =>
    PokemonSummary(
      id: id,
      slug: 'poke-$id',
      nameEs: 'Poke $id',
      nameEn: 'Poke $id',
      generationId: 1,
      types: types,
      stats: BaseStats(
        hp: hp,
        attack: 80,
        defense: 70,
        specialAttack: 80,
        specialDefense: 70,
        speed: 60 + id,
      ),
      spriteUrl: null,
      artworkUrl: null,
      spriteFile: null,
      artworkFile: null,
      isFavorite: false,
    );

class FakeRepo extends Fake implements PokedexRepository {
  FakeRepo(this.pool);
  final List<PokemonSummary> pool;

  @override
  Future<List<PokemonSummary>> playablePokemon({
    bool requireDetail = false,
  }) async => [...pool];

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
  final saved = <TriviaScore>[];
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
  }) async {}
  @override
  Stream<BattleStats> watchBattleStats() =>
      Stream.value(const BattleStats(played: 2, won: 1));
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
}) {
  final env = testOverrides();
  final List<Override> overrides = [
    ...env.overrides,
    indicatorProvider.overrideWithValue(_indicator),
    pokedexRepositoryProvider.overrideWithValue(FakeRepo(pool)),
    gamificationRepositoryProvider.overrideWithValue(game ?? FakeGame()),
    soundEffectsProvider.overrideWithValue(sound ?? FakeSound()),
    favoritesProvider.overrideWith((ref) => Stream.value(<PokemonSummary>[])),
    mediaFileProvider.overrideWith((ref, request) async => null),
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
