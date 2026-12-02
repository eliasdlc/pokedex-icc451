import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../../app/di/trainer_providers.dart';
import '../../games/presentation/games_providers.dart';
import '../domain/trainer_identity.dart';
import '../domain/trainer_profile.dart';

class TrainerController extends AsyncNotifier<TrainerIdentity> {
  @override
  Future<TrainerIdentity> build() => ref.read(trainerRepositoryProvider).read();

  Future<void> save(TrainerIdentity identity) async {
    await ref.read(trainerRepositoryProvider).save(identity);
    state = AsyncData(identity);
  }
}

final trainerProvider =
    AsyncNotifierProvider<TrainerController, TrainerIdentity>(
      TrainerController.new,
    );

final trainerProfileProvider = Provider<TrainerProfile>((ref) {
  final saved = ref.watch(indicatorProvider.select((i) => i.localCount));
  final ranking = ref.watch(rankingProvider).value ?? const [];
  final battles = ref.watch(battleStatsProvider).value;
  final achievements = ref.watch(achievementsProvider).value ?? const [];
  final trainer = ref.watch(trainerProvider).value ?? const TrainerIdentity();
  return TrainerProfile(
    name: trainer.name,
    character: trainer.character,
    pokedexSaved: saved,
    // El ranking viene ordenado: la primera es la mejor.
    bestTrivia: ranking.isEmpty ? null : ranking.first.score,
    battlesWon: battles?.won ?? 0,
    medals: [for (final a in achievements) a.unlocked],
  );
});
