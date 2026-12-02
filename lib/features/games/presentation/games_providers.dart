import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../../core/audio/sound_effects.dart';
import '../../../core/media/media_cache.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../pokedex/domain/entities/art_sources.dart';
import '../../pokedex/domain/entities/pokemon_summary.dart';
import '../domain/achievements.dart';
import '../domain/battle_engine.dart';
import '../domain/battle_setup.dart';
import '../domain/gamification_repository.dart';
import '../domain/team.dart';

final rankingProvider = StreamProvider<List<TriviaScore>>(
  (ref) => ref.watch(gamificationRepositoryProvider).watchRanking(),
);

final achievementsProvider = StreamProvider<List<AchievementProgress>>(
  (ref) => ref.watch(gamificationRepositoryProvider).watchAchievements(),
);

final battleStatsProvider = StreamProvider<BattleStats>(
  (ref) => ref.watch(gamificationRepositoryProvider).watchBattleStats(),
);

/// Vive toda la app: un reproductor que se destruye al final del frame
/// cortaría el sonido que acaba de empezar.
final soundEffectsProvider = Provider<SoundEffects>((ref) {
  final effects = AudioplayersSoundEffects(
    enabled: () => ref.read(settingsProvider).value?.soundEffects ?? true,
  );
  ref.onDispose(effects.dispose);
  return effects;
});

void playSfx(WidgetRef ref, Sfx sfx) =>
    unawaited(ref.read(soundEffectsProvider).play(sfx));

({Uri url, MediaKind kind}) _cryRequest(PokemonSummary pokemon) => (
  url: ArtSources(
    pokemonId: pokemon.id,
    generationId: pokemon.generationId,
  ).cry,
  kind: MediaKind.cries,
);

/// Empieza a descargar el grito (o lo lee del disco) sin esperarlo.
void prefetchCry(WidgetRef ref, PokemonSummary pokemon) =>
    ref.read(mediaFileProvider(_cryRequest(pokemon)));

/// Suena si el archivo ya está listo; sin red ni descarga previa, silencio.
void playCryIfReady(WidgetRef ref, PokemonSummary pokemon) {
  final file = ref.read(mediaFileProvider(_cryRequest(pokemon))).value;
  if (file != null) unawaited(ref.read(soundEffectsProvider).playCry(file));
}

/// Espera un poco la descarga: un grito que llega tarde en un combate estorba.
Future<void> playCry(
  WidgetRef ref,
  PokemonSummary pokemon, {
  Duration wait = const Duration(seconds: 2),
}) async {
  final effects = ref.read(soundEffectsProvider);
  final file = await ref
      .read(mediaFileProvider(_cryRequest(pokemon)).future)
      .timeout(wait, onTimeout: () => null);
  if (file != null) await effects.playCry(file);
}

/// Lo que las tarjetas de Jugar muestran de la base: Pokémon al azar y cuántos alcanzan.
class PlayShowcase {
  const PlayShowcase({
    required this.picks,
    required this.saved,
    required this.withDetail,
  });
  static const empty = PlayShowcase(picks: [], saved: 0, withDetail: 0);

  /// Hasta tres Pokémon guardados, distintos, que cambian cada vez que se calcula.
  final List<PokemonSummary> picks;
  final int saved;
  final int withDetail;
}

/// Lee solo la base: sin red ni Pokémon guardados la tarjeta dice qué falta.
final playShowcaseProvider = FutureProvider.autoDispose<PlayShowcase>((
  ref,
) async {
  // Guardar un Pokémon nuevo cambia el conteo y vuelve a calcular.
  ref.watch(indicatorProvider.select((i) => i.localCount));
  final repository = ref.watch(pokedexRepositoryProvider);
  final saved = await repository.playablePokemon();
  final detailed = await repository.playablePokemon(requireDetail: true);
  return PlayShowcase(
    picks: ([...saved]..shuffle()).take(3).toList(),
    saved: saved.length,
    withDetail: detailed.length,
  );
});

final reduceMotionSettingProvider = Provider<bool>(
  (ref) =>
      ref.watch(settingsProvider.select((s) => s.value?.reduceMotion ?? false)),
);

/// Adornos de movimiento apagados si el sistema o el ajuste de la app lo piden.
bool shouldReduceMotion(BuildContext context, WidgetRef ref) =>
    MediaQuery.disableAnimationsOf(context) ||
    ref.watch(reduceMotionSettingProvider);

String achievementName(AppLocalizations l10n, Achievement a) => switch (a) {
  Achievement.firstCorrect => l10n.ach_firstCorrect,
  Achievement.streak5 => l10n.ach_streak5,
  Achievement.perfectRound => l10n.ach_perfectRound,
  Achievement.score1000 => l10n.ach_score1000,
  Achievement.firstBattleWin => l10n.ach_firstBattleWin,
  Achievement.fiveBattleWins => l10n.ach_fiveBattleWins,
  Achievement.collector10 => l10n.ach_collector10,
  Achievement.typeMaster => l10n.ach_typeMaster,
};

IconData achievementIcon(Achievement a) => switch (a) {
  Achievement.firstCorrect => Icons.check_circle_outline,
  Achievement.streak5 => Icons.local_fire_department_outlined,
  Achievement.perfectRound => Icons.military_tech_outlined,
  Achievement.score1000 => Icons.emoji_events_outlined,
  Achievement.firstBattleWin => Icons.sports_kabaddi_outlined,
  Achievement.fiveBattleWins => Icons.shield_outlined,
  Achievement.collector10 => Icons.favorite_border,
  Achievement.typeMaster => Icons.bolt_outlined,
};

/// Devuelve true si el logro era nuevo.
Future<bool> unlockAndAnnounce(
  WidgetRef ref,
  ScaffoldMessengerState messenger,
  AppLocalizations l10n,
  Achievement a,
) async {
  final isNew = await ref.read(gamificationRepositoryProvider).unlock(a);
  if (isNew) {
    playSfx(ref, Sfx.levelUp);
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.newAchievement(achievementName(l10n, a)))),
    );
  }
  return isNew;
}

/// Mi equipo de batalla, del más a la izquierda al último.
final teamProvider = StreamProvider<List<TeamMember>>(
  (ref) => ref.watch(gamificationRepositoryProvider).watchTeam(),
);

/// Los Pokémon que ya pelean sin red; el selector pone una nube a los demás.
final detailedIdsProvider = StreamProvider<Set<int>>(
  (ref) => ref.watch(pokedexRepositoryProvider).watchDetailedIds(),
);

/// Quiénes pueden pelear sin red, por número: el combate rápido elige aquí.
final detailedPoolProvider = FutureProvider.autoDispose<List<PokemonSummary>>((
  ref,
) async {
  ref.watch(detailedIdsProvider);
  final pool = await ref
      .watch(pokedexRepositoryProvider)
      .playablePokemon(requireDetail: true);
  return [...pool]..sort((a, b) => a.id.compareTo(b.id));
});

/// Todo lo guardado en la base, por número: el selector del equipo filtra aquí.
final pickerCatalogProvider = FutureProvider.autoDispose<List<PokemonSummary>>((
  ref,
) async {
  ref.watch(indicatorProvider.select((i) => i.localCount));
  final all = await ref.watch(pokedexRepositoryProvider).playablePokemon();
  return [...all]..sort((a, b) => a.id.compareTo(b.id));
});

/// Las pruebas ponen una semilla para repetir un combate.
final battleRandomProvider = Provider<Random>((ref) => Random());

/// Lee tipos y efectividades de la base; pedir el detalle que falta es opcional.
Future<BattleSetup> createBattleSetup(WidgetRef ref) {
  final random = ref.read(battleRandomProvider);
  return BattleSetup.create(
    repository: ref.read(pokedexRepositoryProvider),
    engineFor: (efficacy) => BattleEngine(efficacy: efficacy, random: random),
    requestDetail: (id) => ref.read(syncServiceProvider).ensureDetail(id),
    random: random,
  );
}
