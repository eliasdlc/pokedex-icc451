import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/database/app_database.dart';
import 'package:pokedex/features/games/data/drift_gamification_repository.dart';
import 'package:pokedex/features/games/domain/battle_items.dart';
import 'package:pokedex/features/games/domain/team.dart';

void main() {
  group('equipo y Ligas guardados', () {
    late AppDatabase db;
    late DriftGamificationRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = DriftGamificationRepository(db);
    });
    tearDown(() => db.close());

    test('sin equipo guardado la lista está vacía', () async {
      expect(await repo.watchTeam().first, isEmpty);
    });

    test('guarda el orden y el objeto de cada Pokémon', () async {
      await repo.saveTeam(const [
        TeamMember(pokemonId: 25, heldItem: HeldItem.leftovers),
        TeamMember(pokemonId: 6),
        TeamMember(pokemonId: 150, heldItem: HeldItem.focusSash),
      ]);
      final team = await repo.watchTeam().first;
      expect(team.map((m) => m.pokemonId), [25, 6, 150]);
      expect(team.map((m) => m.heldItem), [
        HeldItem.leftovers,
        null,
        HeldItem.focusSash,
      ]);
    });

    test('guardar de nuevo reemplaza el equipo entero', () async {
      await repo.saveTeam(const [TeamMember(pokemonId: 1)]);
      await repo.saveTeam(const [
        TeamMember(pokemonId: 7),
        TeamMember(pokemonId: 4),
      ]);
      expect((await repo.watchTeam().first).map((m) => m.pokemonId), [7, 4]);
      expect(await db.select(db.teamSlots).get(), hasLength(2));
    });

    test('nunca guarda más de seis', () async {
      await repo.saveTeam([
        for (var i = 1; i <= 9; i++) TeamMember(pokemonId: i),
      ]);
      expect(await repo.watchTeam().first, hasLength(6));
    });

    test('un objeto desconocido se lee como sin objeto', () async {
      await db
          .into(db.teamSlots)
          .insert(
            TeamSlotsCompanion.insert(
              slot: const Value(0),
              pokemonId: 25,
              heldItem: const Value('objetoQueYaNoExiste'),
            ),
          );
      expect((await repo.watchTeam().first).single.heldItem, isNull);
    });

    test('las Ligas ganadas se cuentan junto a las batallas', () async {
      expect((await repo.watchBattleStats().first).leagueWins, 0);
      await repo.saveLeagueWin();
      await repo.saveLeagueWin();
      await repo.saveBattle(playerId: 1, rivalId: 2, won: true, turns: 4);
      final stats = await repo.watchBattleStats().first;
      expect(stats.leagueWins, 2);
      expect(stats.played, 1);
      expect(stats.won, 1);
    });

    test('ganar una Liga avisa a quien escucha las estadísticas', () async {
      final seen = <int>[];
      final sub = repo.watchBattleStats().listen((s) => seen.add(s.leagueWins));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await repo.saveLeagueWin();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();
      expect(seen, containsAllInOrder([0, 1]));
    });
  });

  group('migración de la versión 3 a la 4', () {
    late Directory temp;
    late File file;

    setUp(() {
      temp = Directory.systemTemp.createTempSync('migracion_v4');
      file = File('${temp.path}/pokedex.sqlite');
    });
    tearDown(() => temp.deleteSync(recursive: true));

    Future<void> baseVersion3() async {
      final db = AppDatabase(NativeDatabase(file));
      await DriftGamificationRepository(db)
          .saveBattle(playerId: 25, rivalId: 6, won: true, turns: 5);
      await db.customStatement('DROP TABLE team_slots');
      await db.customStatement('DROP TABLE league_wins');
      await db.customStatement('PRAGMA user_version = 3');
      await db.close();
    }

    test('crea las tablas nuevas y conserva las batallas', () async {
      await baseVersion3();

      final db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);
      final repo = DriftGamificationRepository(db);

      expect(await repo.watchTeam().first, isEmpty);
      final before = await repo.watchBattleStats().first;
      expect(before.played, 1);
      expect(before.leagueWins, 0);

      await repo.saveTeam(const [TeamMember(pokemonId: 25)]);
      await repo.saveLeagueWin();
      expect((await repo.watchTeam().first).single.pokemonId, 25);
      expect((await repo.watchBattleStats().first).leagueWins, 1);
    });

    test('un esquema ya en 4 no se toca al reabrir', () async {
      final db = AppDatabase(NativeDatabase(file));
      await DriftGamificationRepository(db).saveTeam(const [
        TeamMember(pokemonId: 9, heldItem: HeldItem.choiceBand),
      ]);
      await db.close();

      final again = AppDatabase(NativeDatabase(file));
      addTearDown(again.close);
      final team = await DriftGamificationRepository(again).watchTeam().first;
      expect(team.single.heldItem, HeldItem.choiceBand);
    });
  });
}
