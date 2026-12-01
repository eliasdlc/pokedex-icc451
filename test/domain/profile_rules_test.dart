import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/profile/domain/trainer_profile.dart';
import 'package:pokedex/features/regions/domain/region_info.dart';

void main() {
  group('rango del entrenador', () {
    test('las estrellas reparten los logros en tres tramos', () {
      expect(trainerStars(0, 8), 0);
      expect(trainerStars(2, 8), 0);
      expect(trainerStars(3, 8), 1);
      expect(trainerStars(6, 8), 2);
      expect(trainerStars(8, 8), 3);
    });

    test('sin logros definidos no hay estrellas', () {
      expect(trainerStars(0, 0), 0);
    });

    test('el perfil cuenta las medallas conseguidas', () {
      const profile = TrainerProfile(
        pokedexSaved: 10,
        battlesWon: 1,
        medals: [true, false, true, true, false, false, false, false],
      );
      expect(profile.medalsEarned, 3);
      expect(profile.stars, 1);
      expect(profile.name, isNull);
      expect(profile.bestTrivia, isNull);
    });
  });

  group('regiones', () {
    test('son nueve, de Kanto a Paldea, y suman los 1025 Pokémon', () {
      expect(regions, hasLength(9));
      expect(regions.first.name, 'Kanto');
      expect(regions.last.name, 'Paldea');
      expect(regions.fold<int>(0, (sum, r) => sum + r.size), 1025);
    });

    test('los rangos son contiguos y las generaciones van de 1 a 9', () {
      for (final (i, region) in regions.indexed) {
        expect(region.generationId, i + 1);
        if (i > 0) expect(region.firstId, regions[i - 1].lastId + 1);
      }
    });

    test('cada región tiene tres iniciales dentro de su rango', () {
      for (final region in regions) {
        expect(region.starterIds, hasLength(3));
        for (final id in region.starterIds) {
          expect(id, inInclusiveRange(region.firstId, region.lastId));
        }
      }
    });

    test('el porcentaje guardado solo llega a 100 cuando está completa', () {
      final kanto = regions.first;
      expect(kanto.savedPercent(0), 0);
      expect(kanto.savedPercent(23), 15);
      expect(kanto.savedPercent(150), 99);
      expect(kanto.savedPercent(151), 100);
    });
  });
}
