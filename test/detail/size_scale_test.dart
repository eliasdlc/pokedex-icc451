import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/di/providers.dart';
import 'package:pokedex/features/pokedex/presentation/detail/moves_section.dart';
import 'package:pokedex/features/pokedex/presentation/detail/size_scale.dart';
import 'package:pokedex/features/profile/domain/trainer_identity.dart';
import 'package:pokedex/features/profile/presentation/trainer_sprites.dart';

import 'detail_fixtures.dart';

Future<Rect?> _measure(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  final image = (await codec.getNextFrame()).image;
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  return opaqueBounds(data!.buffer.asUint8List(), image.width, image.height);
}

void main() {
  group('opaqueBounds', () {
    test('encuentra la caja de los pixeles no transparentes', () {
      // 4x2 con un solo pixel opaco en (2,1): centrado en un cuadrado de 4, baja una fila.
      final rgba = Uint8List(4 * 2 * 4);
      rgba[(1 * 4 + 2) * 4 + 3] = 255;
      expect(
        opaqueBounds(rgba, 4, 2),
        const Rect.fromLTRB(0.5, 0.5, 0.75, 0.75),
      );
    });

    test('una imagen vacía no tiene caja', () {
      expect(opaqueBounds(Uint8List(16), 2, 2), isNull);
    });
  });

  test('la caja guardada de cada entrenador coincide con su archivo', () async {
    for (final c in TrainerCharacter.values) {
      final measured = await _measure(trainerAsset(c));
      expect(measured, trainerVisibleFraction(c), reason: c.name);
    }
  });

  group('escala real contra un entrenador de 1.6 m', () {
    const ground = 138.0;
    const maxHeight = 112.0;
    // Artes con márgenes distintos, como los de PokéAPI.
    const wide = Rect.fromLTRB(0.05, 0.3, 0.95, 0.75);
    const tall = Rect.fromLTRB(0.3, 0.05, 0.7, 0.95);
    const small = Rect.fromLTRB(0.25, 0.4, 0.75, 0.9);
    final trainer = trainerVisibleFraction(TrainerCharacter.red);

    double visibleHeight(Rect image, Rect box) => image.height * box.height;
    double visibleBottom(Rect image, Rect box) =>
        image.top + image.height * box.bottom;

    for (final (name, meters, box) in [
      ('Pikachu', 0.4, small),
      ('Onix', 8.8, tall),
      ('Joltik', 0.1, small),
      ('Wailord', 14.5, wide),
    ]) {
      test('$name de $meters m', () {
        final layout = layoutSizes(
          trainerMeters: 1.6,
          trainerBox: trainer,
          pokemonMeters: meters,
          pokemonBox: box,
          maxHeight: maxHeight,
          width: 361,
          ground: ground,
        );
        final trainerPx = visibleHeight(layout.trainer, trainer);
        final pokemonPx = visibleHeight(layout.pokemon, box);
        expect(trainerPx / pokemonPx, closeTo(1.6 / meters, 1e-9));
        expect(trainerPx, closeTo(1.6 * layout.pixelsPerMeter, 1e-9));
        // El más alto llena el área y los dos pisan el mismo suelo.
        expect(
          trainerPx > pokemonPx ? trainerPx : pokemonPx,
          closeTo(maxHeight, 1e-9),
        );
        expect(visibleBottom(layout.trainer, trainer), closeTo(ground, 1e-9));
        expect(visibleBottom(layout.pokemon, box), closeTo(ground, 1e-9));
        // Las partes visibles no se tocan.
        expect(
          layout.trainer.left + layout.trainer.width * trainer.right,
          lessThan(layout.pokemon.left + layout.pokemon.width * box.left),
        );
      });
    }

    test('Joltik mide 7 px y Wailord deja al entrenador en 12 px', () {
      final joltik = layoutSizes(
        trainerMeters: 1.6,
        trainerBox: trainer,
        pokemonMeters: 0.1,
        pokemonBox: small,
        maxHeight: maxHeight,
        width: 361,
        ground: ground,
      );
      expect(visibleHeight(joltik.pokemon, small), closeTo(7, 1e-9));
      final wailord = layoutSizes(
        trainerMeters: 1.6,
        trainerBox: trainer,
        pokemonMeters: 14.5,
        pokemonBox: wide,
        maxHeight: maxHeight,
        width: 361,
        ground: ground,
      );
      expect(visibleHeight(wailord.trainer, trainer), closeTo(12.36, 0.01));
    });

    test('si no caben a lo ancho se reducen los dos por igual', () {
      const veryWide = Rect.fromLTRB(0, 0.45, 1, 0.55);
      final layout = layoutSizes(
        trainerMeters: 1.6,
        trainerBox: trainer,
        pokemonMeters: 1.6,
        pokemonBox: veryWide,
        maxHeight: maxHeight,
        width: 200,
        ground: ground,
      );
      final trainerPx = visibleHeight(layout.trainer, trainer);
      expect(trainerPx, lessThan(maxHeight));
      expect(trainerPx, closeTo(visibleHeight(layout.pokemon, veryWide), 1e-9));
      final right = layout.pokemon.left + layout.pokemon.width * veryWide.right;
      expect(right, lessThanOrEqualTo(200 + 1e-9));
    });
  });

  group('sección Tamaño', () {
    // Arte de prueba con la parte visible en la mitad de abajo.
    const art = Rect.fromLTRB(0.2, 0.5, 0.8, 1);

    Future<void> pump(WidgetTester tester, int decimeters) async {
      phoneScreen(tester);
      await tester.pumpWidget(
        host(
          Brightness.light,
          Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: SizeSection(detail: bulbasaur(height: decimeters)),
            ),
          ),
          trainer: const TrainerIdentity(character: TrainerCharacter.hilda),
          overrides: [
            mediaFileProvider.overrideWith(
              (ref, req) async => File('/fake/art.png'),
            ),
            visibleBoxProvider.overrideWith((ref, path) async => art),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    for (final (name, decimeters) in [
      ('Pikachu', 4),
      ('Onix', 88),
      ('Joltik', 1),
      ('Wailord', 145),
    ]) {
      testWidgets('$name: el sprite elegido y el arte a escala real', (
        tester,
      ) async {
        await pump(tester, decimeters);
        final trainerBox = trainerVisibleFraction(TrainerCharacter.hilda);
        final trainer = tester.getRect(find.byKey(SizeSection.trainerKey));
        final pokemon = tester.getRect(find.byKey(SizeSection.pokemonKey));
        final ratio =
            (trainer.height * trainerBox.height) /
            (pokemon.height * art.height);
        expect(ratio, closeTo(1.6 / (decimeters / 10), 1e-6));
        expect(
          trainer.top + trainer.height * trainerBox.bottom,
          closeTo(pokemon.bottom, 1e-6),
        );
        expect(
          find.descendant(
            of: find.byKey(SizeSection.trainerKey),
            matching: find.byType(Image),
          ),
          findsOneWidget,
        );
        final image = tester.widget<Image>(
          find.descendant(
            of: find.byKey(SizeSection.trainerKey),
            matching: find.byType(Image),
          ),
        );
        expect(
          (image.image as AssetImage).assetName,
          'assets/trainers/hilda.png',
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  test('el nombre se recorta y mide de 1 a 12 caracteres', () {
    expect(validTrainerName('  Elías  '), 'Elías');
    expect(validTrainerName('   '), isNull);
    expect(validTrainerName(''), isNull);
    expect(validTrainerName('Doce letras!'), 'Doce letras!');
    expect(validTrainerName('Trece letras!'), isNull);
  });
}
