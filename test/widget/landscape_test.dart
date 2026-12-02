import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/home_shell.dart';
import 'package:pokedex/features/games/domain/battle_modes.dart';
import 'package:pokedex/features/games/domain/team.dart';
import 'package:pokedex/features/games/presentation/battle_arena_screen.dart';
import 'package:pokedex/features/games/presentation/trivia_screen.dart';
import 'package:pokedex/features/games/presentation/widgets/battle_move_tile.dart';
import 'package:pokedex/features/games/presentation/widgets/battle_roster.dart';
import 'package:pokedex/features/games/presentation/widgets/trivia_option.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/presentation/widgets/pokedex_entry_view.dart';
import 'package:pokedex/shared/widgets/pokeball_navbar.dart';
import 'package:pokedex/shared/widgets/pokedex_header.dart';

import '../games/game_fixtures.dart' as fx;
import '../games/games_host.dart' as g;
import '../support/fake_pokedex.dart';
import '../support/phone_host.dart';

FakePokedexRepository _repository() => FakePokedexRepository([
  fakePokemon(1, 'Bulbasaur', [fakeTypes[3]]),
  fakePokemon(25, 'Pikachu', [fakeTypes[1]]),
  fakePokemon(7, 'Squirtle', [fakeTypes[0]]),
]);

/// Lo que hay escrito en el único campo de búsqueda de la pantalla.
String _searchText(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText)).controller.text;

const _unseen = 'Pokémon del rival que aún no has visto';

/// Tu equipo arrasa: así el rival tiene que sacar al siguiente antes del final.
const _strong = BaseStats(
  hp: 255,
  attack: 200,
  defense: 200,
  specialAttack: 200,
  specialDefense: 200,
  speed: 200,
);

void main() {
  setUpAll(loadAppFonts);

  testWidgets('acostada las secciones van en la cabecera y no hay barra', (
    tester,
  ) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(
      phoneHost(
        const HomeShell(),
        overrides: fakePokedexOverrides(_repository()),
      ),
    );
    await settle(tester);
    expect(find.byType(PokeballNavbar), findsOneWidget);
    expect(find.byType(HeaderNavKeys), findsNothing);

    useLandscapeSurface(tester);
    await settle(tester);
    expect(find.byType(HeaderNavKeys), findsOneWidget);
    expect(find.byType(PokeballNavbar), findsNothing);
    expect(find.byType(PokedexEntryView), findsOneWidget);

    // La tecla de Favoritos de la cabecera cambia de sección.
    await tester.tap(find.byTooltip('Favoritos'));
    await settle(tester);
    expect(find.text('Favoritos'), findsWidgets);
    expect(find.byType(HeaderNavKeys), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('girar a media búsqueda conserva el texto y los resultados', (
    tester,
  ) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(
      phoneHost(
        const HomeShell(),
        overrides: fakePokedexOverrides(_repository()),
      ),
    );
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'pika');
    await tester.pump(const Duration(milliseconds: 500));
    await settle(tester);
    expect(find.text('Bulbasaur'), findsNothing);

    // Con texto escrito el buscador acostado ya está abierto.
    useLandscapeSurface(tester);
    await settle(tester);
    expect(_searchText(tester), 'pika');
    expect(find.text('Pikachu'), findsWidgets);
    expect(find.text('Bulbasaur'), findsNothing);
    expect(find.textContaining('Entrada Nº 0025'), findsOneWidget);

    usePhoneSurface(tester);
    await settle(tester);
    expect(_searchText(tester), 'pika');
    await unmount(tester);
  });

  testWidgets('girar conserva el Pokémon elegido en la rueda', (tester) async {
    useLandscapeSurface(tester);
    await tester.pumpWidget(
      phoneHost(
        const HomeShell(),
        overrides: fakePokedexOverrides(_repository()),
      ),
    );
    await settle(tester);
    expect(find.textContaining('Entrada Nº 0001'), findsOneWidget);

    await tester.tap(find.byTooltip('Siguiente'));
    await settle(tester);
    final chosen = find.textContaining(RegExp(r'Entrada Nº 00(07|25)'));
    expect(chosen, findsOneWidget);
    final header = tester.widget<Text>(chosen).data;

    usePhoneSurface(tester);
    await settle(tester);
    expect(find.byType(PokedexEntryView), findsNothing);

    useLandscapeSurface(tester);
    await settle(tester);
    expect(find.text(header!), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('girar a media trivia conserva la pregunta y los puntos', (
    tester,
  ) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(
      g.host(
        const TriviaScreen(),
        pool: [
          for (var i = 1; i <= 8; i++) g.mon(i, [fx.fire]),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byType(TriviaOption).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.text('Pregunta 2 de 8'), findsOneWidget);
    final points = tester.widget<Text>(find.textContaining(' pts')).data;
    final options = [
      for (final o in tester.widgetList<TriviaOption>(
        find.byType(TriviaOption),
      ))
        o.label,
    ];

    useLandscapeSurface(tester);
    await tester.pump();
    expect(find.text('Pregunta 2 de 8'), findsOneWidget);
    expect(find.text(points!), findsOneWidget);
    expect([
      for (final o in tester.widgetList<TriviaOption>(
        find.byType(TriviaOption),
      ))
        o.label,
    ], options);
    // La silueta y las respuestas quedan lado a lado.
    final stage = tester.getRect(find.byType(FittedBox).first);
    final first = tester.getRect(find.byType(TriviaOption).first);
    expect(first.left, greaterThan(stage.right));

    usePhoneSurface(tester);
    await tester.pump();
    expect(find.text('Pregunta 2 de 8'), findsOneWidget);
    expect(find.text(points), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('el rival sin ver es una Poké Ball hasta que sale al campo', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    useLandscapeSurface(tester);
    await tester.pumpWidget(
      g.host(
        const BattleArenaScreen(
          mode: BattleMode.team,
          difficulty: Difficulty.easy,
          team: [TeamMember(pokemonId: 1), TeamMember(pokemonId: 2)],
        ),
        pool: [
          g.mon(1, [fx.fire], stats: _strong),
          g.mon(2, [fx.water], stats: _strong),
          for (var id = 3; id <= 8; id++) g.mon(id, [fx.grass], hp: 10),
        ],
        disableAnimations: true,
      ),
    );
    Future<void> wait([int steps = 40]) async {
      for (var i = 0; i < steps; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    await wait();
    final rival = find.byType(BattleRoster).last;
    int hidden() => find
        .descendant(of: rival, matching: find.bySemanticsLabel(_unseen))
        .evaluate()
        .length;
    final size = tester.widget<BattleRoster>(rival).slots.length;
    expect(size, greaterThan(1));
    // Solo el que abrió el combate se ve; los demás son Poké Balls.
    expect(hidden(), size - 1);

    for (var i = 0; i < 200 && hidden() == size - 1; i++) {
      if (find.byType(BattleMoveTile).evaluate().isNotEmpty) {
        await tester.tap(find.byType(BattleMoveTile).first);
      } else if (find.text('Luchar').evaluate().isNotEmpty) {
        await tester.tap(find.text('Luchar'));
      }
      await wait(6);
    }
    expect(hidden(), size - 2);
    await tester.pumpWidget(const SizedBox());
    semantics.dispose();
  });
}
