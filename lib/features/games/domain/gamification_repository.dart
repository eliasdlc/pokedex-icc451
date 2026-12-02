import 'achievements.dart';
import 'team.dart';

class TriviaScore {
  const TriviaScore({
    required this.score,
    required this.correct,
    required this.total,
    required this.bestStreak,
    required this.duration,
    required this.playedAt,
  });
  final int score;
  final int correct;
  final int total;
  final int bestStreak;
  final Duration duration;
  final DateTime playedAt;
}

class BattleStats {
  const BattleStats({
    required this.played,
    required this.won,
    this.leagueWins = 0,
  });
  final int played;
  final int won;

  /// Veces que completaste la Liga Pokémon.
  final int leagueWins;
}

/// Datos propios del usuario: nunca viajan a la API.
abstract interface class GamificationRepository {
  Future<void> saveTriviaScore(TriviaScore score);
  Stream<List<TriviaScore>> watchRanking({int limit = 10});
  Stream<List<AchievementProgress>> watchAchievements();

  /// Devuelve true si el logro era nuevo.
  Future<bool> unlock(Achievement achievement);
  Future<void> saveBattle({
    required int playerId,
    required int rivalId,
    required bool won,
    required int turns,
  });
  Stream<BattleStats> watchBattleStats();

  /// Mi equipo en el orden guardado, hasta [TeamMember.maxSize].
  Stream<List<TeamMember>> watchTeam();
  Future<void> saveTeam(List<TeamMember> team);
  Future<void> saveLeagueWin();
}
