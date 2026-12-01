import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../games/presentation/games_providers.dart';
import '../domain/trainer_profile.dart';

final trainerProfileProvider = Provider<TrainerProfile>((ref) {
  final saved = ref.watch(indicatorProvider.select((i) => i.localCount));
  final ranking = ref.watch(rankingProvider).value ?? const [];
  final battles = ref.watch(battleStatsProvider).value;
  final achievements = ref.watch(achievementsProvider).value ?? const [];
  return TrainerProfile(
    // Sin ajuste de nombre todavía: la ficha muestra "Entrenador".
    name: null,
    pokedexSaved: saved,
    // El ranking viene ordenado: la primera es la mejor.
    bestTrivia: ranking.isEmpty ? null : ranking.first.score,
    battlesWon: battles?.won ?? 0,
    medals: [for (final a in achievements) a.unlocked],
  );
});
