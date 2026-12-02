import 'dart:typed_data';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/di/providers.dart';
import 'package:pokedex/core/audio/sound_effects.dart';
import 'package:pokedex/features/games/presentation/trivia_screen.dart';
import 'package:pokedex/features/games/presentation/widgets/trivia_option.dart';
import 'package:pokedex/features/settings/presentation/settings_screen.dart';
import 'package:pokedex/features/settings/presentation/settings_row.dart';

import '../support/test_app.dart';
import 'fake_sound.dart';
import 'game_fixtures.dart' as fx;
import 'games_host.dart';

void main() {
  group('archivos de sonido', () {
    test('cada efecto tiene su .wav mono de 22050 Hz y menos de 60 KB', () {
      for (final sfx in Sfx.values) {
        final file = File('assets/sounds/${sfx.asset}.wav');
        expect(file.existsSync(), isTrue, reason: sfx.asset);
        final bytes = file.readAsBytesSync();
        expect(bytes.length, lessThan(60 * 1024), reason: sfx.asset);
        final header = ByteData.sublistView(bytes);
        expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
        expect(header.getUint16(22, Endian.little), 1, reason: 'mono');
        expect(header.getUint32(24, Endian.little), 22050, reason: 'Hz');
        expect(header.getUint16(34, Endian.little), 16, reason: 'bits');
      }
    });
  });

  group('ajuste de efectos', () {
    test('viene activado y se guarda al apagarlo', () async {
      final env = testOverrides();
      final container = ProviderContainer(overrides: env.overrides);
      addTearDown(() async {
        container.dispose();
        await env.db.close();
      });
      expect(
        (await container.read(settingsProvider.future)).soundEffects,
        isTrue,
      );
      await container.read(settingsProvider.notifier).setSoundEffects(false);
      expect(
        (await container.read(settingsProvider.future)).soundEffects,
        isFalse,
      );
    });

    testWidgets('Ajustes muestra la fila y su interruptor', (tester) async {
      await tester.pumpWidget(host(const SettingsScreen()));
      await tester.pump();
      await tester.pump();
      expect(find.text('Efectos de sonido'), findsOneWidget);
      expect(find.byType(SettingsSwitchRow), findsNWidgets(3));
    });
  });

  group('sonidos de la trivia', () {
    final pool = [
      for (var i = 1; i <= 8; i++) mon(i, [fx.fire]),
    ];

    testWidgets('responder suena, revela y no deja temporizadores', (
      tester,
    ) async {
      final sound = FakeSound();
      await tester.pumpWidget(
        host(const TriviaScreen(), pool: pool, sound: sound),
      );
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byType(TriviaOption).first);
      await tester.pump();
      // Si la opción al azar es la correcta, el logro nuevo suena justo después.
      expect(sound.played.first, anyOf(Sfx.correct, Sfx.wrong));
      await tester.pump(const Duration(milliseconds: 400));
      expect(sound.played, contains(Sfx.reveal));
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('suena un tic por cada uno de los últimos tres segundos', (
      tester,
    ) async {
      final sound = FakeSound();
      await tester.pumpWidget(
        host(const TriviaScreen(), pool: pool, sound: sound),
      );
      await tester.pump();
      await tester.pump();
      for (var i = 0; i < 150; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(sound.played.where((s) => s == Sfx.tick), hasLength(3));
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpWidget(const SizedBox());
    });
  });
}
