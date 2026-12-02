import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/di/providers.dart';
import 'package:pokedex/app/theme/app_theme.dart';
import 'package:pokedex/core/connectivity/connectivity_state.dart';
import 'package:pokedex/core/database/app_database.dart';
import 'package:pokedex/features/pokedex/data/local/pokedex_local_data_source.dart';
import 'package:pokedex/features/pokedex/data/sync/sync_engine.dart';
import 'package:pokedex/features/pokedex/domain/entities/art_sources.dart';
import 'package:pokedex/features/profile/domain/trainer_profile.dart';
import 'package:pokedex/features/profile/presentation/profile_screen.dart';
import 'package:pokedex/features/profile/presentation/trainer_card.dart';
import 'package:pokedex/features/regions/presentation/region_card.dart';
import 'package:pokedex/features/regions/presentation/region_map.dart';
import 'package:pokedex/features/regions/presentation/region_screen.dart';
import 'package:pokedex/features/regions/presentation/regions_screen.dart';
import 'package:pokedex/features/regions/domain/region_info.dart';
import 'package:pokedex/features/settings/presentation/lab_screen.dart';
import 'package:pokedex/features/settings/presentation/settings_screen.dart';
import 'package:pokedex/l10n/gen/app_localizations.dart';
import 'package:pokedex/shared/widgets/pokedex_key.dart';

import '../support/fakes.dart';

const _indicator = IndicatorView(
  status: IndicatorStatus.online,
  origin: DataOrigin.liveAndLocal,
  lastSyncedAt: null,
  isPartial: false,
  localCount: 12,
  remoteTotal: 1025,
);

/// El indicador va falso para no arrancar la sincronización real.
Future<AppDatabase> _pump(
  WidgetTester tester,
  Widget screen, {
  Brightness brightness = Brightness.light,
  bool seed = false,
}) async {
  // Pantalla alta: así se construyen todas las filas de la lista.
  tester.view.physicalSize = const Size(393, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  if (seed) {
    await tester.runAsync(() async {
      final engine = SyncEngine(
        remote: FakeRemote(30),
        local: PokedexLocalDataSource(db),
        connectivity: FakeConnectivity(ServiceAvailability.online),
        images: FakeImages(),
        sleep: (_) async {},
      );
      await engine.refresh();
      await engine.dispose();
    });
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        indicatorProvider.overrideWithValue(_indicator),
        // Las imágenes escuchan la disponibilidad: sin esto arrancaría el monitor real.
        connectivityServiceProvider.overrideWithValue(
          FakeConnectivity(ServiceAvailability.online),
        ),
      ],
      child: MaterialApp(
        theme: buildTheme(brightness),
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: screen,
      ),
    ),
  );
  await _settle(tester);
  return db;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Desmonta y deja correr los temporizadores de Drift: sin eso falla con "Timer is still pending".
void _test(String name, Future<void> Function(WidgetTester) body) {
  testWidgets(name, (tester) async {
    await body(tester);
    await tester.pumpWidget(const SizedBox());
    await _settle(tester);
  });
}

void main() {
  for (final brightness in Brightness.values) {
    _test('la Ficha mide 360x216 y muestra sus datos (${brightness.name})', (
      tester,
    ) async {
      await _pump(
        tester,
        const Scaffold(
          body: Center(
            child: TrainerCard(
              profile: TrainerProfile(
                name: 'Elías',
                pokedexSaved: 23,
                bestTrivia: 1250,
                battlesWon: 3,
                medals: [true, true, true, false, false, false, false, false],
              ),
            ),
          ),
        ),
        brightness: brightness,
      );
      expect(
        tester.getSize(find.byType(TrainerCard)),
        const Size(TrainerCard.width, TrainerCard.height),
      );
      expect(find.text('FICHA DE ENTRENADOR'), findsOneWidget);
      expect(find.text('ELÍAS'), findsOneWidget);
      expect(find.text('23'), findsOneWidget);
      expect(find.text('1250'), findsOneWidget);
      expect(find.text('3/8'), findsOneWidget);
      final name = tester.widget<Text>(find.text('ELÍAS'));
      expect(name.style?.fontFamily, 'Tiny5');
      expect(name.style?.shadows?.single.blurRadius, 0);
    });
  }

  _test('sin nombre guardado la Ficha dice "Entrenador"', (tester) async {
    await _pump(tester, const ProfileScreen());
    expect(find.text('ENTRENADOR'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
  });

  _test('la Ficha edita nombre y personaje y los guarda en los ajustes', (
    tester,
  ) async {
    Finder sprite(String name) => find.byWidgetPredicate(
      (w) =>
          w is Image &&
          w.image is AssetImage &&
          (w.image as AssetImage).assetName == 'assets/trainers/$name.png',
    );
    final db = await _pump(tester, const ProfileScreen());
    expect(sprite('red'), findsOneWidget);

    await tester.tap(find.text('Editar entrenador'));
    await _settle(tester);
    expect(find.text('Tu entrenador'), findsOneWidget);
    final save = find.widgetWithText(PokedexKey, 'Guardar');
    expect(tester.widget<PokedexKey>(save).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'Elías');
    await tester.tap(find.bySemanticsLabel('Maya'));
    await tester.pump();
    await tester.tap(save);
    await _settle(tester);

    expect(find.text('Tu entrenador'), findsNothing);
    expect(find.text('ELÍAS'), findsOneWidget);
    expect(sprite('dawn'), findsOneWidget);
    final local = PokedexLocalDataSource(db);
    final (name, character) = (await tester.runAsync(
      () async => (
        await local.readSetting('trainer_name'),
        await local.readSetting('trainer_character'),
      ),
    ))!;
    expect((name, character), ('Elías', 'dawn'));
  });

  _test('el Perfil lista los logros y marca el conseguido', (tester) async {
    final db = await _pump(tester, const ProfileScreen());
    expect(find.text('Logros'), findsOneWidget);
    expect(find.text('Pendiente'), findsWidgets);
    await tester.runAsync(
      () => db
          .into(db.achievements)
          .insert(
            AchievementsCompanion.insert(
              id: 'streak5',
              unlockedAt: DateTime(2026, 11, 2),
            ),
          ),
    );
    await _settle(tester);
    expect(find.text('Conseguido'), findsOneWidget);
    expect(find.text('5 respuestas seguidas en la trivia'), findsOneWidget);
  });

  _test('el engranaje del Perfil mide 48 y abre Ajustes', (tester) async {
    await _pump(tester, const ProfileScreen());
    final gear = find.byTooltip('Ajustes');
    expect(tester.getSize(gear), const Size(48, 48));
    await tester.tap(gear);
    await _settle(tester);
    expect(find.text('Grito al abrir el detalle'), findsOneWidget);
  });

  group('Ajustes', () {
    _test('los interruptores guardan y comparten la columna derecha', (
      tester,
    ) async {
      final db = await _pump(tester, const SettingsScreen());
      final cry = find.text('Grito al abrir el detalle');
      final motion = find.text('Reducir movimiento');
      expect(cry, findsOneWidget);
      final switches = find.byType(AnimatedContainer);
      expect(
        tester.getTopRight(switches.at(0)).dx,
        tester.getTopRight(switches.at(1)).dx,
      );

      await tester.tap(cry);
      await _settle(tester);
      await tester.tap(motion);
      await _settle(tester);
      final local = PokedexLocalDataSource(db);
      expect(
        await tester.runAsync(() => local.readSetting('cry_on_open')),
        'false',
      );
      expect(
        await tester.runAsync(() => local.readSetting('reduce_motion')),
        'true',
      );
    });

    _test('Tema y Arte abren una hoja y guardan la elección', (tester) async {
      final db = await _pump(tester, const SettingsScreen());
      await tester.tap(find.text('Tema'));
      await _settle(tester);
      expect(find.text('Automático'), findsWidgets);
      await tester.tap(find.text('Oscuro'));
      await _settle(tester);

      await tester.tap(find.text('Arte de los Pokémon'));
      await _settle(tester);
      await tester.tap(find.text('Ilustración'));
      await _settle(tester);
      await _settle(tester);

      final local = PokedexLocalDataSource(db);
      expect(
        await tester.runAsync(() => local.readSetting('theme_mode')),
        'dark',
      );
      expect(
        await tester.runAsync(() => local.readSetting('art_mode')),
        ArtMode.illustration.name,
      );
    });

    _test('volver a "Por generación" guarda el valor sin modo', (tester) async {
      final db = await _pump(tester, const SettingsScreen());
      await tester.tap(find.text('Arte de los Pokémon'));
      await _settle(tester);
      await tester.tap(find.text('Pixel'));
      await _settle(tester);
      await tester.tap(find.text('Arte de los Pokémon'));
      await _settle(tester);
      await tester.tap(find.text('Por generación'));
      await _settle(tester);
      await _settle(tester);
      final settings = await tester.runAsync(
        () => ProviderScope.containerOf(
          tester.element(find.byType(SettingsScreen)),
        ).read(settingsProvider.future),
      );
      expect(settings!.artMode, isNull);
      expect(db, isNotNull);
    });

    _test('el Laboratorio se abre desde Ajustes', (tester) async {
      await _pump(tester, const SettingsScreen());
      await tester.tap(find.text('Laboratorio'));
      await _settle(tester);
      expect(find.text('Simular caída de la API'), findsOneWidget);
    });
  });

  group('Laboratorio', () {
    for (final brightness in Brightness.values) {
      _test(
        'sus acciones miden 48 y la consola usa Roboto Mono (${brightness.name})',
        (tester) async {
          await _pump(tester, const LabScreen(), brightness: brightness);
          for (final label in [
            'Sincronizar ahora',
            'Verificar integridad ahora',
            'Contar filas',
            'Alterar dato',
            'Ejecutar',
          ]) {
            final button = find.ancestor(
              of: find.text(label),
              matching: find.byWidgetPredicate(
                (w) => w is PokedexKey || w is ButtonStyleButton,
              ),
            );
            expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
          }
          final sql = tester.widget<Text>(
            find.text('SELECT COUNT(*) FROM pokemon;'),
          );
          expect(sql.style?.fontFamily, 'RobotoMono');
        },
      );
    }

    _test('"Contar filas" ejecuta el SELECT y lo anota en la consola', (
      tester,
    ) async {
      await _pump(tester, const LabScreen(), seed: true);
      await tester.tap(find.text('Contar filas'));
      await _settle(tester);
      expect(find.textContaining('[sql] SELECT COUNT(*)'), findsOneWidget);
      expect(find.textContaining('30'), findsWidgets);
    });

    _test('el interruptor activa la caída simulada y lo anota', (tester) async {
      await _pump(tester, const LabScreen());
      final container = ProviderScope.containerOf(
        tester.element(find.byType(LabScreen)),
      );
      expect(container.read(apiSimulatorProvider).isApiDown, isFalse);
      await tester.tap(find.text('Simular caída de la API'));
      await tester.pump();
      expect(container.read(apiSimulatorProvider).isApiDown, isTrue);
      expect(find.textContaining('[api] caída simulada'), findsOneWidget);
    });
  });

  group('Regiones', () {
    _test('la pestaña lista las regiones con su avance guardado', (
      tester,
    ) async {
      await _pump(tester, const RegionsScreen(), seed: true);
      expect(find.text('Regiones'), findsOneWidget);
      expect(find.text('Kanto'), findsOneWidget);
      expect(find.text('Johto'), findsOneWidget);
      // 30 Pokémon sembrados: la Gen 1 tiene los de id 1 + id % 3 == 1.
      expect(find.textContaining('1.ª GENERACIÓN'), findsOneWidget);
    });

    _test('tocar Kanto abre su lista, que se puede buscar', (tester) async {
      await _pump(tester, const RegionsScreen(), seed: true);
      await tester.tap(find.text('Kanto'));
      await _settle(tester);
      expect(find.byType(RegionScreen), findsOneWidget);
      expect(find.textContaining('guardados'), findsOneWidget);
      // Poke 3 es de la Gen 1 (1 + 3 % 3 = 1); Poke 1 es de la Gen 2.
      expect(find.text('Poke 3'), findsOneWidget);
      expect(find.text('Poke 1'), findsNothing);

      await tester.enterText(find.byType(TextField), 'poke 6');
      await tester.pump(const Duration(milliseconds: 400));
      await _settle(tester);
      expect(find.text('Poke 6'), findsOneWidget);
      expect(find.text('Poke 3'), findsNothing);
    });

    _test('el mapa encabeza la región y se abre a pantalla completa', (
      tester,
    ) async {
      await _pump(tester, RegionScreen(region: regions[0]));
      final header = find.byType(RegionMapHeader);
      expect(header, findsOneWidget);
      expect(
        tester.getTopLeft(header).dy,
        lessThan(tester.getTopLeft(find.byType(RegionCard)).dy),
      );
      expect(
        find.bySemanticsLabel('Ver el mapa de Kanto a pantalla completa'),
        findsOneWidget,
      );

      await tester.tap(header);
      await _settle(tester);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      // El visor ocupa la pantalla, no el tamaño de la tecla de cerrar.
      expect(
        tester.getSize(find.byType(InteractiveViewer)),
        const Size(393, 1400),
      );
      expect(find.bySemanticsLabel('Mapa de Kanto'), findsOneWidget);

      await tester.tap(find.byTooltip('Cerrar mapa'));
      await _settle(tester);
      expect(find.byType(InteractiveViewer), findsNothing);
      expect(find.byType(RegionScreen), findsOneWidget);
    });

    _test('sin Pokémon guardados la región lo dice', (tester) async {
      await _pump(tester, RegionScreen(region: regions[8]));
      expect(find.text('Aún no hay Pokémon de esta región'), findsOneWidget);
    });
  });
}
