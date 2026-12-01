import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/di/providers.dart';
import 'package:pokedex/app/theme/app_theme.dart';
import 'package:pokedex/app/theme/app_tokens.dart';
import 'package:pokedex/app/theme/type_palette.dart';
import 'package:pokedex/core/connectivity/connectivity_state.dart';
import 'package:pokedex/features/games/domain/achievements.dart';
import 'package:pokedex/features/games/domain/battle_engine.dart';
import 'package:pokedex/features/games/domain/gamification_repository.dart';
import 'package:pokedex/features/games/presentation/battle_screen.dart';
import 'package:pokedex/features/games/presentation/play_screen.dart';
import 'package:pokedex/features/games/presentation/trivia_screen.dart';
import 'package:pokedex/features/games/presentation/widgets/battle_dialog.dart';
import 'package:pokedex/features/games/presentation/widgets/battle_picker.dart';
import 'package:pokedex/features/games/presentation/widgets/battle_hp_box.dart';
import 'package:pokedex/features/games/presentation/widgets/battle_move_tile.dart';
import 'package:pokedex/features/games/presentation/widgets/battle_scene.dart';
import 'package:pokedex/features/games/presentation/widgets/battle_sprite.dart';
import 'package:pokedex/features/games/presentation/widgets/hit_flash.dart';
import 'package:pokedex/features/games/presentation/widgets/hp_bar.dart';
import 'package:pokedex/features/games/presentation/widgets/silhouette_stage.dart';
import 'package:pokedex/features/games/presentation/widgets/trivia_no_data.dart';
import 'package:pokedex/features/games/presentation/widgets/trivia_option.dart';
import 'package:pokedex/features/games/presentation/widgets/trivia_result.dart';
import 'package:pokedex/features/pokedex/domain/entities/poke_type.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/repositories/pokedex_repository.dart';
import 'package:pokedex/features/pokedex/presentation/favorites/favorites_screen.dart';
import 'package:pokedex/shared/widgets/pokedex_key.dart';
import 'package:pokedex/shared/widgets/pokemon_image.dart';
import 'package:pokedex/l10n/gen/app_localizations.dart';

import '../support/test_app.dart';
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
}) {
  final env = testOverrides();
  final List<Override> overrides = [
    ...env.overrides,
    indicatorProvider.overrideWithValue(_indicator),
    pokedexRepositoryProvider.overrideWithValue(FakeRepo(pool)),
    gamificationRepositoryProvider.overrideWithValue(game ?? FakeGame()),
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

void _both(String name, Future<void> Function(WidgetTester, Brightness) body) {
  for (final b in Brightness.values) {
    testWidgets('$name (${b.name})', (tester) => body(tester, b));
  }
}

double _contrast(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final hi = l1 > l2 ? l1 : l2;
  final lo = l1 > l2 ? l2 : l1;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('hub Jugar', () {
    _both('muestra el progreso y los dos juegos, sin regiones ni cartas', (
      tester,
      b,
    ) async {
      await tester.pumpWidget(host(const PlayScreen(), brightness: b));
      await tester.pump();
      expect(find.text('Jugar'), findsOneWidget);
      expect(find.text('Tu Pokédex'), findsOneWidget);
      expect(find.text('23 de 1025 guardados'), findsOneWidget);
      expect(find.text('Trivia'), findsOneWidget);
      expect(find.text('Batalla'), findsOneWidget);
      expect(find.text('Regiones'), findsNothing);
      expect(find.text('Cartas'), findsNothing);
      expect(find.text('1 victorias en 2 batallas'), findsOneWidget);
    });

    testWidgets('la fila de progreso llena la fracción guardada', (
      tester,
    ) async {
      await tester.pumpWidget(host(const PlayScreen()));
      await tester.pump();
      final row = tester.getRect(find.byType(ClipRRect).first);
      final fill = tester.getSize(
        find
            .descendant(
              of: find.byType(ClipRRect).first,
              matching: find.byType(ColoredBox),
            )
            .last,
      );
      expect(fill.width, closeTo(row.width * 23 / 1025, 0.5));
    });

    test('la tinta de las tarjetas da contraste legible sobre cada tipo', () {
      // Agua con blanco da 3.3:1; con tinta oscura, más de 4.5:1.
      expect(inkOn(typeColor('water')), const Color(0xFF111118));
      expect(inkOn(typeColor('dark')), const Color(0xFFFFFFFF));
      for (final slug in allTypeSlugs) {
        final color = typeColor(slug);
        expect(
          _contrast(color, inkOn(color)),
          greaterThanOrEqualTo(3.5),
          reason: slug,
        );
      }
    });
  });

  group('trivia', () {
    _both('con pocos Pokémon dice que faltan, en español e inglés', (
      tester,
      b,
    ) async {
      await tester.pumpWidget(
        host(
          const TriviaScreen(),
          brightness: b,
          pool: [
            for (var i = 1; i <= 2; i++) mon(i, [fx.fire]),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Faltan Pokémon para jugar'), findsOneWidget);
      expect(find.textContaining('tienes 2'), findsOneWidget);
      expect(find.textContaining('Not enough saved Pokémon'), findsOneWidget);
      expect(find.text('Reintentar la descarga'), findsOneWidget);
      expect(find.text('Ver mi Pokédex'), findsOneWidget);
    });

    testWidgets('en inglés el aviso principal es inglés y el otro, español', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          TriviaNoDataView(
            have: 1,
            needed: 4,
            onRetry: () {},
            onOpenPokedex: () {},
          ),
          language: 'en',
        ),
      );
      expect(find.text('Not enough Pokémon to play'), findsOneWidget);
      expect(find.textContaining('I need at least 4 saved'), findsOneWidget);
      expect(find.textContaining('Faltan Pokémon guardados'), findsOneWidget);
    });

    _both('una ronda muestra tiempo, puntos, contador y cuatro opciones', (
      tester,
      b,
    ) async {
      await tester.pumpWidget(
        host(
          const TriviaScreen(),
          brightness: b,
          pool: [
            for (var i = 1; i <= 8; i++) mon(i, [fx.fire]),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('¿Quién es ese Pokémon?'), findsOneWidget);
      expect(find.text('0:15'), findsOneWidget);
      expect(find.text('0 pts'), findsOneWidget);
      expect(find.text('Pregunta 1 de 8'), findsOneWidget);
      final options = find.byType(TriviaOption);
      expect(options, findsNWidgets(4));
      final a = tester.getRect(options.at(0));
      final c = tester.getRect(options.at(1));
      final d = tester.getRect(options.at(2));
      expect(c.left - a.right, 12);
      expect(d.top - a.bottom, 12);
      expect(a.height, greaterThanOrEqualTo(48));
      await tester.tap(options.first);
      await tester.pump();
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('al terminar guarda la ronda y muestra el resultado', (
      tester,
    ) async {
      final game = FakeGame();
      await tester.pumpWidget(
        host(
          const TriviaScreen(),
          game: game,
          pool: [
            for (var i = 1; i <= 4; i++) mon(i, [fx.water]),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();
      // Se acaba el tiempo en las 4 preguntas: también es un resultado válido.
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(seconds: 16));
        await tester.pump(const Duration(milliseconds: 1500));
      }
      await tester.pump();
      expect(find.text('Ronda terminada'), findsOneWidget);
      expect(find.text('0 puntos'), findsOneWidget);
      expect(find.text('Ranking en este teléfono'), findsOneWidget);
      expect(game.saved, hasLength(1));
      expect(game.saved.single.correct, 0);
      await tester.pumpWidget(const SizedBox());
    });

    _both('el resultado lista logros nuevos y resalta la ronda', (
      tester,
      b,
    ) async {
      final now = DateTime(2026, 11, 2, 10);
      TriviaScore score(int points, DateTime at) => TriviaScore(
        score: points,
        correct: 8,
        total: 10,
        bestStreak: 5,
        duration: Duration.zero,
        playedAt: at,
      );
      await tester.pumpWidget(
        host(
          Scaffold(
            body: TriviaResultView(
              lastPokemon: mon(25, [fx.water]),
              score: 820,
              correct: 8,
              total: 10,
              newAchievements: const [
                Achievement.streak5,
                Achievement.perfectRound,
              ],
              ranking: [
                score(820, now),
                score(760, now.subtract(const Duration(days: 1))),
              ],
              playedAt: now,
              onPlayAgain: () {},
              onExit: () {},
            ),
          ),
          brightness: b,
        ),
      );
      await tester.pump();
      expect(find.text('Logros nuevos'), findsOneWidget);
      expect(find.text('Racha de 5'), findsOneWidget);
      expect(find.text('Ronda perfecta'), findsOneWidget);
      expect(find.text('820 puntos'), findsOneWidget);
      expect(find.text('Jugar otra vez'), findsOneWidget);
      expect(find.text('Volver'), findsOneWidget);
      final rows = find.byWidgetPredicate(
        (w) => w is Container && w.constraints?.maxHeight == 32,
      );
      expect(rows, findsNWidgets(2));
      final decorations = tester
          .widgetList<Container>(rows)
          .map((c) => (c.decoration as BoxDecoration).color)
          .toList();
      final tokens = b == Brightness.dark ? AppTokens.dark : AppTokens.light;
      expect(decorations, [tokens.acTinte, isNull]);
    });

    testWidgets('sin logros nuevos la sección no aparece', (tester) async {
      await tester.pumpWidget(
        host(
          Scaffold(
            body: TriviaResultView(
              lastPokemon: mon(25, [fx.water]),
              score: 100,
              correct: 1,
              total: 10,
              newAchievements: const [],
              ranking: const [],
              playedAt: null,
              onPlayAgain: () {},
              onExit: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Logros nuevos'), findsNothing);
      expect(find.text('Ranking en este teléfono'), findsNothing);
    });

    testWidgets('cada estado de opción lleva texto y, si aplica, un icono', (
      tester,
    ) async {
      Future<void> pump(TriviaOptionState s) => tester.pumpWidget(
        host(
          Scaffold(
            body: TriviaOption(label: 'Pikachu', state: s, onTap: null),
          ),
        ),
      );
      await pump(TriviaOptionState.correct);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      await pump(TriviaOptionState.wrong);
      expect(find.byIcon(Icons.cancel), findsOneWidget);
      await pump(TriviaOptionState.idle);
      expect(find.byType(Icon), findsNothing);
      expect(find.text('Pikachu'), findsOneWidget);
    });
  });

  group('batalla: piezas', () {
    test('la barra de PS cambia de color por porcentaje', () {
      const t = AppTokens.light;
      expect(hpColor(t, 1), t.success);
      expect(hpColor(t, 0.51), t.success);
      expect(hpColor(t, 0.5), const Color(0xFFE8A417));
      expect(hpColor(t, 0.21), const Color(0xFFE8A417));
      expect(hpColor(t, 0.2), t.danger);
      expect(hpColor(t, 0), t.danger);
    });

    testWidgets('la barra rellena la fracción de ancho que le toca', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const Scaffold(
            body: Center(child: SizedBox(width: 100, child: HpBar(ratio: 0.5))),
          ),
        ),
      );
      final fills = find.descendant(
        of: find.byType(HpBar),
        matching: find.byType(ColoredBox),
      );
      expect(tester.getSize(fills.last).width, 50);
      expect(tester.getSize(fills.last).height, 6);
    });

    Widget box({required int hp, required bool reduce}) => host(
      Scaffold(
        body: Center(
          child: BattleHpBox(
            name: 'Charizard',
            level: 50,
            hp: hp,
            maxHp: 100,
            showNumbers: true,
            reduceMotion: reduce,
          ),
        ),
      ),
    );

    testWidgets('los PS bajan poco a poco hasta el valor nuevo', (
      tester,
    ) async {
      await tester.pumpWidget(box(hp: 100, reduce: false));
      expect(find.text('PS 100 / 100'), findsOneWidget);
      await tester.pumpWidget(box(hp: 40, reduce: false));
      await tester.pump(const Duration(milliseconds: 200));
      final mid = tester
          .widgetList<Text>(find.textContaining('PS '))
          .single
          .data!;
      expect(mid, isNot('PS 100 / 100'));
      expect(mid, isNot('PS 40 / 100'));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('PS 40 / 100'), findsOneWidget);
    });

    testWidgets('con movimiento reducido los PS cambian de golpe', (
      tester,
    ) async {
      await tester.pumpWidget(box(hp: 100, reduce: true));
      await tester.pumpWidget(box(hp: 40, reduce: true));
      await tester.pump();
      expect(find.text('PS 40 / 100'), findsOneWidget);
    });

    testWidgets('el diálogo escribe palabra por palabra', (tester) async {
      Widget dialog({required bool reduce}) => host(
        Scaffold(
          body: BattleDialog(
            message: 'Charizard usó Lanzallamas.',
            reduceMotion: reduce,
          ),
        ),
      );
      await tester.pumpWidget(dialog(reduce: false));
      expect(find.text('Charizard'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Charizard usó'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Charizard usó Lanzallamas.'), findsOneWidget);
    });

    testWidgets('con movimiento reducido el diálogo sale completo', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const Scaffold(
            body: BattleDialog(
              message: 'Charizard usó Lanzallamas.',
              reduceMotion: true,
            ),
          ),
        ),
      );
      expect(find.text('Charizard usó Lanzallamas.'), findsOneWidget);
    });

    Future<Offset> childOffset(WidgetTester tester) async =>
        tester.getTopLeft(find.byKey(const Key('hit-child')));

    Widget flash({required int hits, required bool reduce}) => host(
      Scaffold(
        body: Center(
          child: HitFlash(
            hits: hits,
            reduceMotion: reduce,
            child: const SizedBox(key: Key('hit-child'), width: 40, height: 40),
          ),
        ),
      ),
    );

    testWidgets('un golpe sacude el sprite y luego lo deja en su sitio', (
      tester,
    ) async {
      await tester.pumpWidget(flash(hits: 0, reduce: false));
      final rest = await childOffset(tester);
      await tester.pumpWidget(flash(hits: 1, reduce: false));
      await tester.pump(const Duration(milliseconds: 40));
      expect(await childOffset(tester), isNot(rest));
      await tester.pump(const Duration(milliseconds: 600));
      expect(await childOffset(tester), rest);
    });

    testWidgets('con movimiento reducido el sprite no se mueve', (
      tester,
    ) async {
      await tester.pumpWidget(flash(hits: 0, reduce: true));
      final rest = await childOffset(tester);
      await tester.pumpWidget(flash(hits: 1, reduce: true));
      await tester.pump(const Duration(milliseconds: 40));
      expect(await childOffset(tester), rest);
    });
  });

  group('batalla: escena', () {
    Battler battler(int id, PokeType type) {
      final s = mon(id, [type]);
      return Battler(detail: fx.detail(s), moves: const []);
    }

    _both('los cuadros de PS no tapan a los sprites', (tester, b) async {
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        host(
          Scaffold(
            body: BattleScene(
              player: battler(1, fx.fire),
              rival: battler(2, fx.ghost),
            ),
          ),
          brightness: b,
        ),
      );
      await tester.pump();
      final sprites = find.byType(BattleSprite);
      final boxes = find.byType(BattleHpBox);
      final rivalSprite = tester.getRect(sprites.first);
      final ownSprite = tester.getRect(sprites.last);
      final rivalBox = tester.getRect(boxes.first);
      final ownBox = tester.getRect(boxes.last);
      expect(rivalBox.overlaps(rivalSprite), isFalse);
      expect(ownBox.overlaps(ownSprite), isFalse);
      expect(rivalBox.width, 170);
      expect(ownBox.width, 170);
      expect(find.text('Nv. 50'), findsNWidgets(2));
      expect(find.textContaining('PS '), findsOneWidget);
    });
  });

  group('batalla: pantalla', () {
    final pool = [
      mon(1, [fx.fire]),
      mon(2, [fx.water]),
      mon(3, [fx.grass]),
    ];

    testWidgets('elige Pokémon, juega un turno con movimiento reducido', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(393 * 3, 900 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        host(const BattleScreen(), pool: pool, disableAnimations: true),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Elige tu Pokémon'), findsOneWidget);
      await tester.tap(find.text('Poke 1'));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(find.text('¿Qué hará Poke 1?'), findsOneWidget);
      expect(find.text('Flamethrower'), findsOneWidget);
      expect(find.text('Surf'), findsOneWidget);
      final tiles = find.ancestor(
        of: find.text('Flamethrower'),
        matching: find.byType(PokedexKey),
      );
      expect(tiles, findsOneWidget);
      expect(find.text('Poder 90'), findsWidgets);

      await tester.tap(find.text('Flamethrower'));
      await tester.pump();
      expect(find.textContaining('usó'), findsOneWidget);
      expect(find.text('PP 34/35'), findsOneWidget);
      for (var i = 0; i < 80; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
      final backToPrompt = find.text('¿Qué hará Poke 1?').evaluate().isNotEmpty;
      final finished =
          find.text('¡Ganaste!').evaluate().isNotEmpty ||
          find.text('Perdiste').evaluate().isNotEmpty;
      expect(backToPrompt || finished, isTrue);
      await tester.pumpWidget(const SizedBox());
    });

    // A 2x el sprite mide 48 y la ranura 56: antes el OverflowBox heredaba un mínimo mayor que su máximo.
    testWidgets('el selector de batalla se dibuja a 2x', (tester) async {
      tester.view.physicalSize = const Size(393 * 2, 900 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        host(const BattleScreen(), pool: pool, disableAnimations: true),
      );
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Elige tu Pokémon'), findsOneWidget);
      expect(find.text('Poke 1'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    for (final immune in [false, true]) {
      testWidgets('tecla de ataque ${immune ? 'inmune' : 'normal'}: '
          'nombre en Tiny5, PP y etiqueta', (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          host(
            Scaffold(
              body: Center(
                child: SizedBox(
                  width: 180,
                  child: BattleMoveTile(
                    move: const BattleMove(
                      name: 'Lanzallamas',
                      power: 90,
                      accuracy: 100,
                      type: fx.fire,
                      isSpecial: true,
                      pp: 15,
                    ),
                    ppLeft: 12,
                    immune: immune,
                    enabled: true,
                    onTap: () => taps++,
                  ),
                ),
              ),
            ),
          ),
        );
        final handle = tester.ensureSemantics();
        final name = tester.widget<Text>(find.text('Lanzallamas'));
        expect(name.style?.fontFamily, 'Tiny5');
        expect(name.style?.fontSize, 18);
        expect(find.text('PP 12/15'), findsOneWidget);
        expect(find.text(immune ? 'No afecta' : 'Poder 90'), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            immune
                ? 'Lanzallamas, tipo Fuego, no afecta al rival'
                : RegExp('^Lanzallamas, tipo Fuego, poder 90'),
          ),
          findsOneWidget,
        );
        // Inmune no la bloquea: elegir un ataque inútil es una decisión del jugador.
        await tester.tap(find.byType(BattleMoveTile));
        expect(taps, 1);
        handle.dispose();
      });
    }

    testWidgets('con menos de dos Pokémon con detalle lo explica', (
      tester,
    ) async {
      await tester.pumpWidget(host(const BattleScreen(), pool: [pool.first]));
      await tester.pump();
      await tester.pump();
      expect(
        find.textContaining('Abre la ficha de al menos 2'),
        findsOneWidget,
      );
    });
  });

  group('sprites de píxeles a tamaño legible', () {
    // Un Pixel 7: 393 dp a 2.75 de densidad.
    void usePixel7(WidgetTester tester) {
      tester.view.physicalSize = const Size(393 * 2.75, 852 * 2.75);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
    }

    /// Entero para que el escalado no deje filas desiguales.
    double factor(double logical) => logical * 2.75 / 96;

    testWidgets('la silueta de la trivia llena el círculo y escala entero', (
      tester,
    ) async {
      usePixel7(tester);
      await tester.pumpWidget(
        host(
          Scaffold(
            body: Center(
              child: SilhouetteStage(
                pokemon: mon(1, [fx.grass]),
                revealed: false,
              ),
            ),
          ),
        ),
      );
      final circle = tester.getSize(find.byType(SilhouetteStage));
      expect(circle, const Size(250, 250));
      final image = tester.widget<PokemonImage>(find.byType(PokemonImage));
      // El dibujo con su margen transparente queda cerca del 70 % del diseño.
      expect(image.size, greaterThanOrEqualTo(circle.width * 0.8));
      expect(image.size, lessThanOrEqualTo(circle.width * 0.95));
      expect(
        factor(image.size),
        closeTo(factor(image.size).roundToDouble(), 1e-9),
      );
      expect(image.pixelArt, isTrue);
      expect(image.silhouette, isTrue);
      expect(tester.takeException(), isNull);
    });

    for (final b in Brightness.values) {
      testWidgets(
        'selector de batalla: sprite de 48 a 64 en filas de 64 (${b.name})',
        (tester) async {
          usePixel7(tester);
          await tester.pumpWidget(
            host(
              brightness: b,
              Scaffold(
                body: BattlePicker(
                  pool: [
                    mon(1, [fx.grass, fx.fire]),
                    mon(2, [fx.water]),
                  ],
                  onPick: (_) {},
                ),
              ),
            ),
          );
          final images = find.byType(PokemonImage);
          expect(images, findsNWidgets(2));
          for (final element in images.evaluate()) {
            final image = element.widget as PokemonImage;
            expect(image.size, inInclusiveRange(48, 72));
            expect(
              factor(image.size),
              closeTo(factor(image.size).roundToDouble(), 1e-9),
            );
            expect(image.pixelArt, isTrue);
          }
          final rows = find.ancestor(
            of: find.text('Poke 1'),
            matching: find.byType(InkWell),
          );
          expect(
            tester.getSize(rows.first).height,
            lessThanOrEqualTo(BattlePicker.rowHeight),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
