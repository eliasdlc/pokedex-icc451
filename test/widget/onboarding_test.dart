import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/di/providers.dart';
import 'package:pokedex/app/di/trainer_providers.dart';
import 'package:pokedex/app/onboarding_screen.dart';
import 'package:pokedex/features/profile/domain/trainer_identity.dart';
import 'package:pokedex/shared/widgets/pokedex_key.dart';

import '../support/phone_host.dart';
import '../support/test_app.dart';

PokedexKey _key(WidgetTester tester) =>
    tester.widget<PokedexKey>(find.byType(PokedexKey));

Future<void> _toTrainerPage(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.tap(find.text('Continuar'));
    await settle(tester);
  }
}

void main() {
  setUpAll(loadAppFonts);

  for (final brightness in Brightness.values) {
    testWidgets('cuatro páginas, un botón y Saltar solo antes de la última '
        '(${brightness.name})', (tester) async {
      usePhoneSurface(tester);
      final env = testOverrides();
      await tester.pumpWidget(
        phoneHost(
          const OnboardingScreen(),
          brightness: brightness,
          overrides: env.overrides,
        ),
      );
      await settle(tester);

      expect(find.text('Todos los Pokémon en un solo lugar'), findsOneWidget);
      expect(find.byType(PokedexKey), findsOneWidget);
      expect(find.text('Continuar'), findsOneWidget);
      expect(find.text('Saltar'), findsOneWidget);

      await tester.tap(find.text('Continuar'));
      await settle(tester);
      await tester.tap(find.text('Continuar'));
      await settle(tester);
      expect(find.text('¿Listo para la aventura?'), findsOneWidget);
      expect(find.text('Saltar'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await settle(tester);

      expect(find.text('¿Cómo te llamas?'), findsOneWidget);
      expect(find.text('Empezar'), findsOneWidget);
      final skip = find.ancestor(
        of: find.text('Saltar'),
        matching: find.byType(Visibility),
      );
      expect(tester.widget<Visibility>(skip.first).visible, isFalse);
      expect(tester.takeException(), isNull);
      await unmount(tester);
    });
  }

  testWidgets('Saltar en la primera página termina la bienvenida', (
    tester,
  ) async {
    usePhoneSurface(tester);
    final env = testOverrides();
    await tester.pumpWidget(
      phoneHost(const OnboardingScreen(), overrides: env.overrides),
    );
    await settle(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(OnboardingScreen)),
    );
    expect((await container.read(settingsProvider.future)).onboarded, isFalse);

    await tester.tap(find.text('Saltar'));
    await settle(tester);
    expect((await container.read(settingsProvider.future)).onboarded, isTrue);
    await unmount(tester);
  });

  testWidgets('Empezar pide un nombre de 1 a 12 caracteres y guarda nombre y '
      'personaje', (tester) async {
    usePhoneSurface(tester);
    final env = testOverrides();
    await tester.pumpWidget(
      phoneHost(const OnboardingScreen(), overrides: env.overrides),
    );
    await settle(tester);
    await _toTrainerPage(tester);

    expect(_key(tester).onPressed, isNull, reason: 'sin nombre');
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(_key(tester).onPressed, isNull, reason: 'solo espacios');

    // El campo no deja pasar de 12: lo que sobra se corta al escribir.
    await tester.enterText(find.byType(TextField), 'Entrenadora Elías');
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Entrenadora ',
    );
    await tester.enterText(find.byType(TextField), '  Elías ');
    await tester.pump();
    expect(_key(tester).onPressed, isNotNull);

    await tester.tap(find.bySemanticsLabel('Liza'));
    await tester.pump();
    await tester.tap(find.text('Empezar'));
    await settle(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(OnboardingScreen)),
    );
    final saved = await tester.runAsync(
      () => container.read(trainerRepositoryProvider).read(),
    );
    expect(saved!.name, 'Elías');
    expect(saved.character, TrainerCharacter.hilda);
    expect((await container.read(settingsProvider.future)).onboarded, isTrue);
    await unmount(tester);
  });
}
