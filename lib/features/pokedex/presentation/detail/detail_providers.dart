import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/connectivity/connectivity_state.dart';
import '../../domain/entities/pokemon_detail.dart';
import 'cry_player.dart';

final detailProvider = StreamProvider.autoDispose.family<PokemonDetail?, int>((
  ref,
  id,
) {
  final sync = ref.read(syncServiceProvider);
  unawaited(sync.ensureDetail(id));
  // Una ficha abierta sin servicio se completa sola cuando vuelve, sin salir y entrar.
  ref.listen(availabilityProvider, (previous, next) {
    if (next.value == ServiceAvailability.online &&
        previous?.value != ServiceAvailability.online) {
      unawaited(sync.ensureDetail(id));
    }
  });
  return ref.watch(pokedexRepositoryProvider).watchDetail(id);
});

/// Solo la base: la rueda de la entrada pasa por muchos Pokémon y no pide red por cada uno.
final localDetailProvider = StreamProvider.autoDispose
    .family<PokemonDetail?, int>(
      (ref, id) => ref.watch(pokedexRepositoryProvider).watchDetail(id),
    );

final cryPlayerProvider = Provider.autoDispose<CryPlayer>((ref) {
  final player = AudioplayersCryPlayer();
  ref.onDispose(player.dispose);
  return player;
});

bool reducedMotion(BuildContext context, WidgetRef ref) =>
    MediaQuery.disableAnimationsOf(context) ||
    (ref.watch(settingsProvider).value?.reduceMotion ?? false);
