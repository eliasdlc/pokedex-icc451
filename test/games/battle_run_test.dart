import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/games/domain/battle_modes.dart';
import 'package:pokedex/features/games/domain/rival_team.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';

import 'game_fixtures.dart';

void main() {
  group('series de combates', () {
    test('rápido y equipos son un solo combate', () {
      for (final mode in [BattleMode.quick, BattleMode.team]) {
        final run = BattleRun.start(mode, random: Random(1));
        expect(run.stageCount, 1);
        run.report(won: true);
        expect(run.completed, isTrue);
      }
    });

    test('solo el combate rápido permite huir', () {
      expect(BattleRun.start(BattleMode.quick).canFlee, isTrue);
      expect(BattleRun.start(BattleMode.team).canFlee, isFalse);
      expect(BattleRun.start(BattleMode.league).canFlee, isFalse);
    });

    test(
      'el torneo son tres rondas con rivales distintos y cura entre ellas',
      () {
        final run = BattleRun.start(BattleMode.tournament, random: Random(2));
        expect(run.stageCount, 3);
        expect({for (final o in run.opponents) o.name}.length, 3);
        expect(run.healsBetweenStages, isTrue);
        run
          ..report(won: true)
          ..report(won: true);
        expect(run.completed, isFalse);
        run.report(won: true);
        expect(run.completed, isTrue);
        expect(run.eliminated, isFalse);
      },
    );

    test('perder una ronda del torneo te elimina', () {
      final run = BattleRun.start(BattleMode.tournament, random: Random(2))
        ..report(won: true)
        ..report(won: false);
      expect(run.eliminated, isTrue);
      expect(run.completed, isFalse);
      expect(run.isOver, isTrue);
      run.report(won: true);
      expect(run.stage, 1);
    });

    test('la Liga son cuatro del Alto Mando y el Campeón, sin curar', () {
      final run = BattleRun.start(BattleMode.league);
      expect(run.stageCount, 5);
      expect(run.healsBetweenStages, isFalse);
      expect(run.opponents.every((o) => o.typeSlug != null), isTrue);
      for (var i = 0; i < 5; i++) {
        expect(run.completed, isFalse);
        run.report(won: true);
      }
      expect(run.completed, isTrue);
    });

    test('las dificultades suben el nivel del rival', () {
      expect(Difficulty.easy.rivalLevel, 45);
      expect(Difficulty.normal.rivalLevel, 50);
      expect(Difficulty.hard.rivalLevel, 55);
    });
  });

  group('equipo rival', () {
    BaseStats total(int each) => BaseStats(
      hp: each,
      attack: each,
      defense: each,
      specialAttack: each,
      specialDefense: each,
      speed: each,
    );

    final pool = [
      for (var i = 1; i <= 12; i++)
        summary(
          i,
          types: [if (i.isEven) fire else water],
          stats: total(30 + i * 10),
        ),
    ];

    test('elige el tamaño pedido sin repetir', () {
      final picks = RivalTeamBuilder(random: Random(1))
          .pick(pool: pool, size: 4);
      expect(picks.length, 4);
      expect({for (final p in picks) p.id}.length, 4);
    });

    test('no repite los Pokémon de tu equipo si hay de sobra', () {
      final picks = RivalTeamBuilder(random: Random(1))
          .pick(pool: pool, size: 6, exclude: {1, 2, 3, 4, 5, 6});
      expect(picks.every((p) => p.id > 6), isTrue);
    });

    test('con pocos Pokémon repite antes que quedarse sin rival', () {
      final picks = RivalTeamBuilder(random: Random(1))
          .pick(pool: pool.take(2).toList(), size: 2, exclude: {1, 2});
      expect(picks.length, 2);
    });

    test('el tema pone primero al tipo pedido', () {
      final picks = RivalTeamBuilder(random: Random(3))
          .pick(pool: pool, size: 4, typeSlug: 'fire');
      expect(picks.every((p) => p.types.any((t) => t.slug == 'fire')), isTrue);
    });

    test('si no alcanza el tema, completa con otros tipos', () {
      final picks = RivalTeamBuilder(random: Random(3))
          .pick(pool: pool, size: 8, typeSlug: 'fire');
      expect(picks.length, 8);
      expect(picks.take(6).every((p) => p.types.first.slug == 'fire'), isTrue);
    });

    test('equilibrado busca un total de estadísticas parecido al tuyo', () {
      final mine = [pool[10]];
      final picks = RivalTeamBuilder(random: Random(3))
          .pick(pool: pool, size: 1, balancedTo: mine, exclude: {11});
      final diff = (picks.single.stats.total - mine.single.stats.total).abs();
      expect(diff, lessThanOrEqualTo(60));
    });

    test('es repetible con la misma semilla', () {
      List<int> ids(int seed) => [
        for (final p in RivalTeamBuilder(
          random: Random(seed),
        ).pick(pool: pool, size: 5))
          p.id,
      ];
      expect(ids(9), ids(9));
    });
  });
}
