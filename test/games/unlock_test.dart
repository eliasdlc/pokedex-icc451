import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/database/app_database.dart';
import 'package:pokedex/features/games/data/drift_gamification_repository.dart';
import 'package:pokedex/features/games/domain/achievements.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('insertOrIgnore devuelve el mismo número inserte o no', () async {
    AchievementsCompanion row() =>
        AchievementsCompanion.insert(id: 'streak5', unlockedAt: DateTime(2026));
    final first = await db
        .into(db.achievements)
        .insert(row(), mode: InsertMode.insertOrIgnore);
    final second = await db
        .into(db.achievements)
        .insert(row(), mode: InsertMode.insertOrIgnore);
    // La segunda vez se ignoró, pero el valor devuelto no lo delata.
    expect(second, first);
    expect(await db.select(db.achievements).get(), hasLength(1));
  });

  test(
    'unlock dice true solo la primera vez, aun con dos llamadas a la vez',
    () async {
      final repo = DriftGamificationRepository(db);
      final results = await Future.wait([
        repo.unlock(Achievement.typeMaster),
        repo.unlock(Achievement.typeMaster),
      ]);
      expect(results, [true, false]);
      expect(await repo.unlock(Achievement.typeMaster), isFalse);
    },
  );
}
