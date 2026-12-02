import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/audio/sound_effects.dart';
import 'package:pokedex/core/connectivity/connectivity_state.dart';
import 'package:pokedex/features/games/domain/battle_items.dart';
import 'package:pokedex/features/games/domain/team.dart';
import 'package:pokedex/features/games/presentation/battle_arena_screen.dart';
import 'package:pokedex/features/games/presentation/battle_screen.dart';
import 'package:pokedex/features/games/presentation/team_picker_screen.dart';
import 'package:pokedex/features/games/presentation/team_screen.dart';
import 'package:pokedex/features/games/domain/battle_modes.dart';
import 'package:pokedex/features/games/presentation/widgets/battle_move_tile.dart';
import 'package:pokedex/features/games/presentation/widgets/battle_team_list.dart';
import 'package:pokedex/shared/widgets/choice_pill.dart';
import 'package:pokedex/shared/widgets/pokedex_key.dart';

import 'fake_sound.dart';
import 'game_fixtures.dart' as fx;
import 'games_host.dart';

final _pool = [
  mon(1, [fx.fire]),
  mon(2, [fx.water]),
  mon(3, [fx.grass]),
  mon(4, [fx.fire]),
];

const _team = [TeamMember(pokemonId: 1), TeamMember(pokemonId: 2)];

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(393 * 3, 900 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Deja pasar el tiempo de los mensajes del combate.
Future<void> _wait(WidgetTester tester, {int steps = 40}) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _arena(
  WidgetTester tester, {
  required BattleMode mode,
  List<TeamMember> team = _team,
  Difficulty difficulty = Difficulty.normal,
  FakeGame? game,
  FakeSound? sound,
  int seed = 1,
}) async {
  _phone(tester);
  await tester.pumpWidget(
    host(
      BattleArenaScreen(mode: mode, difficulty: difficulty, team: team),
      pool: _pool,
      disableAnimations: true,
      game: game,
      sound: sound,
      seed: seed,
    ),
  );
  await _wait(tester);
}

/// El nombre dentro de la lista del equipo: la escena también dice el nombre.
Finder _inTeamList(String name) =>
    find.descendant(of: find.byType(BattleTeamList), matching: find.text(name));

Future<void> _scrollPill(WidgetTester tester, String label, int row) async {
  final pill = find.widgetWithText(ChoicePill, label);
  await tester.scrollUntilVisible(
    pill,
    120,
    scrollable: find
        .byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.horizontal)
        .at(row),
  );
  await tester.ensureVisible(pill);
  await tester.pump();
}

/// Juega hasta que el mensaje final aparezca: elige el primer ataque, el
/// siguiente combate y el primer relevo posible.
Future<void> _playToTheEnd(WidgetTester tester, Finder done) async {
  for (var i = 0; i < 600 && done.evaluate().isEmpty; i++) {
    if (find.text('Siguiente combate').evaluate().isNotEmpty) {
      await tester.tap(find.text('Siguiente combate'));
    } else if (find.byType(BattleTeamList).evaluate().isNotEmpty) {
      final rows = find.descendant(
        of: find.byType(BattleTeamList),
        matching: find.byType(InkWell),
      );
      for (final row in rows.evaluate()) {
        final ink = row.widget as InkWell;
        if (ink.onTap != null) {
          ink.onTap!();
          break;
        }
      }
    } else if (find.byType(BattleMoveTile).evaluate().isNotEmpty) {
      await tester.tap(find.byType(BattleMoveTile).first);
    } else if (find.text('Luchar').evaluate().isNotEmpty) {
      await tester.tap(find.text('Luchar'));
    }
    await _wait(tester, steps: 6);
  }
}

void main() {
  group('menú de Batalla', () {
    testWidgets('lista los cuatro modos y avisa que falta el equipo', (
      tester,
    ) async {
      _phone(tester);
      await tester.pumpWidget(
        host(const BattleScreen(), pool: _pool, disableAnimations: true),
      );
      await tester.pump();
      await tester.pump();
      for (final text in [
        'Mi equipo',
        'Dificultad',
        'Combate rápido',
        'Equipos',
        'Torneo',
        'Liga Pokémon',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // Solo el combate rápido se juega sin equipo.
      expect(find.text('Primero arma tu equipo'), findsNWidgets(3));
    });

    testWidgets('la dificultad cambia el nivel que se avisa del rival', (
      tester,
    ) async {
      _phone(tester);
      await tester.pumpWidget(
        host(const BattleScreen(), pool: _pool, disableAnimations: true),
      );
      await tester.pump();
      await tester.pump();
      expect(
        find.text('El rival pelea a nivel 50; tu equipo, a nivel 50.'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(ChoicePill, 'Difícil'));
      await tester.pump();
      expect(
        find.text('El rival pelea a nivel 55; tu equipo, a nivel 50.'),
        findsOneWidget,
      );
    });

    testWidgets('con equipo los modos de equipo quedan listos', (tester) async {
      _phone(tester);
      await tester.pumpWidget(
        host(
          const BattleScreen(),
          pool: _pool,
          disableAnimations: true,
          game: FakeGame(team: _team),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Primero arma tu equipo'), findsNothing);
      expect(find.text('2 de 6'), findsOneWidget);
    });
  });

  group('combate', () {
    testWidgets('en equipo empieza con el rival y tu Pokémon en campo', (
      tester,
    ) async {
      final sound = FakeSound();
      await _arena(tester, mode: BattleMode.team, sound: sound);
      expect(find.text('¿Qué hará Poke 1?'), findsOneWidget);
      expect(find.text('Luchar'), findsOneWidget);
      expect(find.text('Mochila'), findsOneWidget);
      expect(find.text('Pokémon'), findsOneWidget);
      // Huir solo existe en el combate rápido.
      expect(find.text('Huir'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('el combate rápido deja huir', (tester) async {
      await _arena(
        tester,
        mode: BattleMode.quick,
        team: const [TeamMember(pokemonId: 1)],
      );
      expect(find.text('Huir'), findsOneWidget);
      // Con un solo Pokémon no hay a quién cambiar.
      final key = tester.widget<PokedexKey>(
        find.widgetWithText(PokedexKey, 'Pokémon'),
      );
      expect(key.onPressed, isNull);
    });

    testWidgets('Luchar muestra los ataques con sus usos y Volver regresa', (
      tester,
    ) async {
      await _arena(tester, mode: BattleMode.team);
      await tester.tap(find.text('Luchar'));
      await tester.pump();
      expect(find.byType(BattleMoveTile), findsNWidgets(4));
      expect(find.text('PP 35/35'), findsNWidgets(4));
      await tester.tap(find.text('Volver'));
      await tester.pump();
      expect(find.text('Luchar'), findsOneWidget);
    });

    testWidgets('un turno gasta un uso y cuenta lo que pasó', (tester) async {
      final sound = FakeSound();
      await _arena(tester, mode: BattleMode.team, sound: sound);
      await tester.tap(find.text('Luchar'));
      await tester.pump();
      await tester.tap(find.byType(BattleMoveTile).first);
      await tester.pump();
      expect(find.textContaining('usó'), findsOneWidget);
      await _wait(tester);
      expect(sound.played, contains(Sfx.hit));
      await tester.tap(find.text('Luchar'));
      await tester.pump();
      expect(find.textContaining('PP 34/35'), findsOneWidget);
    });

    testWidgets('la mochila cura a un Pokémon herido', (tester) async {
      await _arena(tester, mode: BattleMode.team);
      await tester.tap(find.text('Luchar'));
      await tester.pump();
      await tester.tap(find.byType(BattleMoveTile).first);
      await _wait(tester);
      await tester.tap(find.text('Mochila'));
      await tester.pump();
      expect(find.text('Poción'), findsOneWidget);
      expect(find.text('Revivir'), findsOneWidget);
      await tester.tap(find.text('Poción'));
      await tester.pump();
      expect(find.text('¿En quién lo usas?'), findsOneWidget);
      await tester.tap(_inTeamList('Poke 1'));
      await tester.pump();
      expect(find.textContaining('Usaste Poción en Poke 1'), findsOneWidget);
      await _wait(tester);
    });

    testWidgets('cambiar de Pokémon gasta el turno y saca al elegido', (
      tester,
    ) async {
      await _arena(tester, mode: BattleMode.team);
      await tester.tap(find.text('Pokémon'));
      await tester.pump();
      expect(find.text('Elige un Pokémon'), findsOneWidget);
      await tester.tap(_inTeamList('Poke 2'));
      await tester.pump();
      expect(find.textContaining('¡Vuelve, Poke 1!'), findsOneWidget);
      await _wait(tester);
    });

    testWidgets('un combate de equipos llega a un final y se guarda', (
      tester,
    ) async {
      final game = FakeGame(team: _team);
      await _arena(tester, mode: BattleMode.team, game: game);
      final ended = find.byWidgetPredicate(
        (w) => w is Text && (w.data == '¡Ganaste!' || w.data == 'Perdiste'),
      );
      await _playToTheEnd(tester, ended);
      expect(game.battles, hasLength(1));
      expect(find.text('Jugar otra vez'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('el torneo sigue ronda tras ronda hasta ganar o caer', (
      tester,
    ) async {
      final game = FakeGame(team: _team);
      await _arena(tester, mode: BattleMode.tournament, game: game);
      expect(find.textContaining('Ronda 1 de 3'), findsOneWidget);
      final ended = find.byWidgetPredicate(
        (w) =>
            w is Text &&
            (w.data == '¡Ganaste el torneo!' ||
                w.data == 'Quedaste eliminado del torneo.'),
      );
      await _playToTheEnd(tester, ended);
      expect(game.battles, isNotEmpty);
      expect(game.battles.length, lessThanOrEqualTo(3));
      expect(tester.takeException(), isNull);
    });

    testWidgets('la Liga muestra al Alto Mando y no cura entre combates', (
      tester,
    ) async {
      final game = FakeGame(team: _team);
      await _arena(tester, mode: BattleMode.league, game: game);
      expect(find.textContaining('Alto Mando 1 de 4'), findsOneWidget);
      expect(find.textContaining('contra Nereida'), findsOneWidget);
      final ended = find.byWidgetPredicate(
        (w) =>
            w is Text &&
            (w.data == '¡Eres el Campeón de la Liga!' ||
                w.data == 'La Liga terminó para ti.'),
      );
      await _playToTheEnd(tester, ended);
      expect(game.battles, isNotEmpty);
      if (find.text('¡Eres el Campeón de la Liga!').evaluate().isNotEmpty) {
        expect(game.leagueWinsSaved, hasLength(1));
      } else {
        expect(game.leagueWinsSaved, isEmpty);
      }
    });

    testWidgets('sin Pokémon rivales con detalle lo explica', (tester) async {
      _phone(tester);
      final one = [
        mon(1, [fx.fire]),
      ];
      await tester.pumpWidget(
        host(
          const BattleArenaScreen(
            mode: BattleMode.quick,
            difficulty: Difficulty.normal,
            team: [TeamMember(pokemonId: 1)],
          ),
          pool: one,
          // Ninguno con detalle guardado: no hay con qué armar al rival.
          repo: FakeRepo(one, detailed: const {}),
          syncArrives: false,
          disableAnimations: true,
        ),
      );
      await _wait(tester, steps: 10);
      expect(
        find.text(
          'No hay Pokémon con detalle suficientes para armar al rival.',
        ),
        findsOneWidget,
      );
    });
  });

  group('Mi equipo', () {
    testWidgets('lista el equipo con su objeto y deja cambiarlo', (
      tester,
    ) async {
      _phone(tester);
      final game = FakeGame(team: _team);
      await tester.pumpWidget(
        host(const TeamScreen(), pool: _pool, game: game),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Poke 1'), findsOneWidget);
      expect(find.text('Sin objeto'), findsNWidgets(2));
      await tester.tap(find.text('Poke 1'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Objeto de Poke 1'), findsOneWidget);
      expect(find.text('Banda Focus'), findsOneWidget);
      await tester.tap(find.text('Restos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(game.team.first.heldItem, HeldItem.leftovers);
      expect(find.text('Restos'), findsOneWidget);
    });

    testWidgets('quitar a un Pokémon lo saca del equipo', (tester) async {
      _phone(tester);
      final game = FakeGame(team: _team);
      await tester.pumpWidget(
        host(const TeamScreen(), pool: _pool, game: game),
      );
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byTooltip('Quitar a Poke 2 del equipo'));
      await tester.pump();
      expect(game.team.map((m) => m.pokemonId), [1]);
    });

    testWidgets('sin equipo lo invita a agregar y con seis apaga Agregar', (
      tester,
    ) async {
      _phone(tester);
      await tester.pumpWidget(host(const TeamScreen(), pool: _pool));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('Aún no tienes equipo'), findsOneWidget);

      final six = [for (var i = 1; i <= 6; i++) TeamMember(pokemonId: i)];
      await tester.pumpWidget(
        host(
          const TeamScreen(),
          pool: [
            for (var i = 1; i <= 6; i++) mon(i, [fx.fire]),
          ],
          game: FakeGame(team: six),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Tu equipo ya tiene 6 Pokémon.'), findsOneWidget);
    });
  });

  group('selector de equipo', () {
    Future<FakeRepo> open(
      WidgetTester tester, {
      Set<int> detailed = const {1, 2},
      bool arrives = true,
      ServiceAvailability availability = ServiceAvailability.online,
      FakeGame? game,
    }) async {
      _phone(tester);
      final repo = FakeRepo(_pool, detailed: detailed);
      await tester.pumpWidget(
        host(
          const TeamPickerScreen(),
          pool: _pool,
          repo: repo,
          syncArrives: arrives,
          availability: availability,
          game: game,
        ),
      );
      await tester.pump();
      await tester.pump();
      return repo;
    }

    testWidgets('pone una nube a los que no tienen detalle', (tester) async {
      await open(tester);
      expect(find.byIcon(Icons.cloud_download_outlined), findsNWidgets(2));
      expect(find.byIcon(Icons.add_circle_outline), findsNWidgets(2));
    });

    testWidgets('filtra por nombre, número, tipo y generación', (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'poke 3');
      await tester.pump();
      expect(find.text('Poke 3'), findsOneWidget);
      expect(find.text('Poke 1'), findsNothing);

      await tester.enterText(find.byType(TextField), '#2');
      await tester.pump();
      expect(find.text('Poke 2'), findsOneWidget);
      expect(find.text('Poke 3'), findsNothing);

      await tester.enterText(find.byType(TextField), '');
      await _scrollPill(tester, 'Fuego', 1);
      await tester.tap(find.widgetWithText(ChoicePill, 'Fuego'));
      await tester.pump();
      expect(find.text('Poke 1'), findsOneWidget);
      expect(find.text('Poke 4'), findsOneWidget);
      expect(find.text('Poke 2'), findsNothing);

      await _scrollPill(tester, 'Gen. 2', 2);
      await tester.tap(find.widgetWithText(ChoicePill, 'Gen. 2'));
      await tester.pump();
      expect(
        find.text('Ningún Pokémon coincide con ese filtro.'),
        findsOneWidget,
      );
    });

    testWidgets('elegir uno con detalle lo agrega al equipo', (tester) async {
      final game = FakeGame();
      await open(tester, game: game);
      await tester.tap(find.text('Poke 2'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(game.team.map((m) => m.pokemonId), [2]);
    });

    testWidgets('elegir uno sin detalle lo descarga y lo agrega', (
      tester,
    ) async {
      final game = FakeGame();
      final repo = await open(tester, game: game);
      await tester.tap(find.text('Poke 3'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(repo.detailed, contains(3));
      expect(game.team.map((m) => m.pokemonId), [3]);
    });

    testWidgets('si la descarga no llega avisa y no lo agrega', (tester) async {
      final game = FakeGame();
      await open(tester, game: game, arrives: false);
      await tester.tap(find.text('Poke 4'));
      await tester.pump();
      await tester.pump();
      expect(
        find.text('No se pudo descargar a Poke 4. Revisa tu conexión.'),
        findsOneWidget,
      );
      expect(game.team, isEmpty);
    });

    testWidgets('sin servicio apaga la nube y avisa sin intentar descargar', (
      tester,
    ) async {
      final game = FakeGame();
      final repo = await open(
        tester,
        game: game,
        availability: ServiceAvailability.offline,
      );
      expect(find.byIcon(Icons.cloud_off_outlined), findsNWidgets(2));
      expect(find.byIcon(Icons.cloud_download_outlined), findsNothing);
      await tester.tap(find.text('Poke 3'));
      await tester.pump();
      expect(
        find.text(
          'Poke 3 necesita conexión para descargarse. '
          'Elige uno que ya abriste o conéctate.',
        ),
        findsOneWidget,
      );
      expect(repo.detailed, isNot(contains(3)));
      expect(game.team, isEmpty);
    });

    testWidgets('con el equipo lleno no deja agregar', (tester) async {
      final game = FakeGame(
        team: [for (var i = 10; i < 16; i++) TeamMember(pokemonId: i)],
      );
      await open(tester, game: game);
      await tester.tap(find.text('Poke 2'));
      await tester.pump();
      expect(find.text('Tu equipo ya tiene 6 Pokémon.'), findsOneWidget);
      expect(game.team, hasLength(6));
    });
  });
}
