import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/games/domain/trivia_engine.dart';

import 'game_fixtures.dart';

void main() {
  final pool = [for (var id = 1; id <= 20; id++) summary(id)];

  group('canPlay: el umbral de la trivia offline', () {
    test('con 3 Pokémon con imagen local no se puede jugar', () {
      expect(TriviaEngine().canPlay(pool.take(3).toList()), isFalse);
    });

    test('con 4 ya se puede: una respuesta y tres distractores', () {
      expect(TriviaEngine().canPlay(pool.take(4).toList()), isTrue);
    });
  });

  group('buildRound con semilla fija', () {
    final round = TriviaEngine(random: Random(42)).buildRound(pool);

    test('una ronda tiene 10 preguntas y no repite respuestas', () {
      expect(round, hasLength(TriviaEngine.questionsPerRound));
      final answerIds = round.map((q) => q.answer.id).toSet();
      expect(answerIds, hasLength(round.length));
    });

    test(
      'cada pregunta trae 4 opciones distintas que incluyen la correcta',
      () {
        for (final q in round) {
          expect(q.options, hasLength(TriviaEngine.optionsPerQuestion));
          expect(q.options.map((o) => o.id).toSet(), hasLength(4));
          expect(q.options.map((o) => o.id), contains(q.answer.id));
        }
      },
    );

    test('con solo 4 Pokémon la ronda se acorta a 4 preguntas', () {
      final small = TriviaEngine(random: Random(1))
          .buildRound(pool.take(4).toList());
      expect(small, hasLength(4));
      expect(small.map((q) => q.answer.id).toSet(), hasLength(4));
    });

    test('la misma semilla produce la misma ronda', () {
      final again = TriviaEngine(random: Random(42)).buildRound(pool);
      expect(again.map((q) => q.answer.id), round.map((q) => q.answer.id));
    });
  });

  group('pointsFor', () {
    final engine = TriviaEngine();

    test('fallar vale 0 aunque haya racha y tiempo', () {
      expect(
        engine.pointsFor(
          correct: false,
          remaining: const Duration(seconds: 15),
          streak: 4,
        ),
        0,
      );
    });

    test('acierto instantáneo sin racha: 100 base + 100 de rapidez', () {
      expect(
        engine.pointsFor(
          correct: true,
          remaining: const Duration(seconds: 15),
          streak: 0,
        ),
        200,
      );
    });

    test('a mitad de tiempo la rapidez vale la mitad', () {
      expect(
        engine.pointsFor(
          correct: true,
          remaining: const Duration(milliseconds: 7500),
          streak: 0,
        ),
        150,
      );
    });

    test('la racha suma 10 por cada acierto seguido previo', () {
      expect(
        engine.pointsFor(correct: true, remaining: Duration.zero, streak: 3),
        130,
      );
    });

    test('el bono de rapidez nunca pasa de 100', () {
      expect(
        engine.pointsFor(
          correct: true,
          remaining: const Duration(seconds: 30),
          streak: 0,
        ),
        200,
      );
    });
  });
}
