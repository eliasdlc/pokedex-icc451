import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/database/app_database.dart';
import 'package:pokedex/features/games/data/drift_gamification_repository.dart';
import 'package:pokedex/features/games/domain/battle_items.dart';
import 'package:pokedex/features/games/domain/team.dart';
import 'package:pokedex/features/pokedex/data/local/pokedex_local_data_source.dart';

import '../support/fakes.dart';

/// Migración 3 a 4: el equipo de batalla y las Ligas ganadas llegan como
/// tablas nuevas y vacías, sin tocar el catálogo ni los datos del usuario.
void main() {
  late Directory temp;
  late File file;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('migracion_v4');
    file = File('${temp.path}/pokedex.sqlite');
  });
  tearDown(() => temp.deleteSync(recursive: true));

  /// Arma una base como la dejaba la versión 3: la actual sin `team_slots`
  /// ni `league_wins` y con `user_version = 3`.
  Future<void> baseVersion3() async {
    final db = AppDatabase(NativeDatabase(file));
    final local = PokedexLocalDataSource(db);
    await local.upsertSummaries([fakeSummary(25, nameJa: 'ピカチュウ')]);
    await db
        .into(db.favorites)
        .insert(
          FavoritesCompanion.insert(
            pokemonId: const Value(25),
            addedAt: DateTime(2026, 11, 1),
          ),
        );
    await db.customStatement('DROP TABLE team_slots');
    await db.customStatement('DROP TABLE league_wins');
    await db.customStatement('PRAGMA user_version = 3');
    await db.close();
  }

  Future<List<String>> tables(AppDatabase db) async {
    final rows = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    return [for (final r in rows) r.read<String>('name')];
  }

  test('crea las dos tablas vacías y conserva lo que había', () async {
    await baseVersion3();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final local = PokedexLocalDataSource(db);

    expect(await tables(db), containsAll(['team_slots', 'league_wins']));
    expect(await db.select(db.teamSlots).get(), isEmpty);
    expect(await db.select(db.leagueWins).get(), isEmpty);

    final row = await local.pokemonById(25);
    expect(row, isNotNull, reason: 'el catálogo no se toca');
    expect(row!.nameJa, 'ピカチュウ');
    expect(await db.select(db.favorites).get(), hasLength(1));
  });

  test('después de migrar, el equipo y la Liga se guardan', () async {
    await baseVersion3();

    final db = AppDatabase(NativeDatabase(file));
    addTearDown(db.close);
    final games = DriftGamificationRepository(db);

    const team = [
      TeamMember(pokemonId: 25, heldItem: HeldItem.oranBerry),
      TeamMember(pokemonId: 6),
    ];
    await games.saveTeam(team);
    await games.saveLeagueWin();

    expect(await games.watchTeam().first, team);
    expect((await games.watchBattleStats().first).leagueWins, 1);
  });
}
