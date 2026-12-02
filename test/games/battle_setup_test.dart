import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/games/domain/battle_engine.dart';
import 'package:pokedex/features/games/domain/battle_items.dart';
import 'package:pokedex/features/games/domain/battle_modes.dart';
import 'package:pokedex/features/games/domain/battle_setup.dart';
import 'package:pokedex/features/games/domain/team.dart';

import 'game_fixtures.dart' as fx;
import 'games_host.dart';

void main() {
  final pool = [
    for (var i = 1; i <= 8; i++) mon(i, [i.isEven ? fx.fire : fx.water]),
  ];

  Future<BattleSetup> setup(
    FakeRepo repo, {
    Future<void> Function(int)? request,
  }) => BattleSetup.create(
    repository: repo,
    engineFor: (efficacy) =>
        BattleEngine(efficacy: efficacy, random: Random(1)),
    requestDetail: request,
    random: Random(2),
  );

  test('tu equipo conserva el orden y el objeto, a nivel 50', () async {
    final s = await setup(FakeRepo(pool));
    final team = await s.playerTeam(const [
      TeamMember(pokemonId: 3, heldItem: HeldItem.leftovers),
      TeamMember(pokemonId: 1),
    ]);
    expect(team.map((b) => b.detail.summary.id), [3, 1]);
    expect(team.first.heldItem, HeldItem.leftovers);
    expect(team.every((b) => b.level == 50), isTrue);
  });

  test(
    'el rival sale al nivel de la dificultad y sin repetir al tuyo',
    () async {
      final s = await setup(FakeRepo(pool));
      for (final d in Difficulty.values) {
        final rivals = await s.rivalTeam(
          size: 3,
          difficulty: d,
          randomTeam: false,
          opponent: const Opponent(name: 'Prueba'),
          against: await s.playerTeam(const [
            TeamMember(pokemonId: 1),
            TeamMember(pokemonId: 2),
            TeamMember(pokemonId: 3),
          ]),
          exclude: {1, 2, 3},
        );
        expect(rivals, hasLength(3));
        expect(rivals.every((b) => b.level == d.rivalLevel), isTrue);
        expect(
          rivals.any((b) => {1, 2, 3}.contains(b.detail.summary.id)),
          isFalse,
        );
      }
    },
  );

  test('la Liga prefiere el tipo temático del entrenador', () async {
    final s = await setup(FakeRepo(pool));
    final rivals = await s.rivalTeam(
      size: 3,
      difficulty: Difficulty.normal,
      randomTeam: false,
      opponent: const Opponent(name: 'Braulio', typeSlug: 'fire'),
      against: await s.playerTeam(const [TeamMember(pokemonId: 1)]),
      exclude: {1},
    );
    expect(rivals.every((b) => b.types.any((t) => t.slug == 'fire')), isTrue);
  });

  test('pide el detalle que falta y sigue con lo que llegue', () async {
    final repo = FakeRepo(pool, detailed: {1});
    final asked = <int>[];
    final s = await setup(
      repo,
      request: (id) async {
        asked.add(id);
        repo.markDetailed(id);
      },
    );
    final rivals = await s.rivalTeam(
      size: 3,
      difficulty: Difficulty.easy,
      randomTeam: true,
      opponent: const Opponent(name: 'Prueba'),
      against: await s.playerTeam(const [TeamMember(pokemonId: 1)]),
      exclude: {1},
    );
    expect(asked, isNotEmpty);
    expect(rivals, hasLength(3));
  });

  test('sin servicio ni detalle, el rival usa lo que haya guardado', () async {
    final s = await setup(FakeRepo(pool, detailed: {1, 2}));
    final rivals = await s.rivalTeam(
      size: 3,
      difficulty: Difficulty.normal,
      randomTeam: true,
      opponent: const Opponent(name: 'Prueba'),
      against: await s.playerTeam(const [TeamMember(pokemonId: 1)]),
      exclude: {1},
    );
    expect(rivals.map((b) => b.detail.summary.id), [2]);
  });

  test('si la petición falla no se bloquea ni lanza', () async {
    final s = await setup(
      FakeRepo(pool, detailed: {1}),
      request: (_) async => throw Exception('sin red'),
    );
    final rivals = await s.rivalTeam(
      size: 2,
      difficulty: Difficulty.normal,
      randomTeam: true,
      opponent: const Opponent(name: 'Prueba'),
      against: await s.playerTeam(const [TeamMember(pokemonId: 1)]),
      exclude: {1},
    );
    // El único con detalle es el tuyo: se repite antes que quedarse sin rival.
    expect(rivals, isNotEmpty);
  });

  test('solo el rival difícil lleva Hiperpociones', () async {
    final s = await setup(FakeRepo(pool));
    final mine = await s.playerTeam(const [TeamMember(pokemonId: 1)]);
    for (final d in Difficulty.values) {
      final c = s.rivalCombatant(
        opponent: const Opponent(name: 'X'),
        team: mine,
        mode: BattleMode.team,
        difficulty: d,
      );
      expect(c.bag.count(BagItem.hyperPotion), d == Difficulty.hard ? 2 : 0);
    }
  });
}
