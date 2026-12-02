import 'dart:math';

import '../../pokedex/domain/entities/pokemon_summary.dart';

/// Elige quién forma el equipo rival entre los Pokémon con detalle guardado.
class RivalTeamBuilder {
  RivalTeamBuilder({Random? random}) : _random = random ?? Random();

  final Random _random;

  /// Con [balancedTo] cada rival tiene un total de estadísticas parecido al de
  /// uno de tus Pokémon; sin él, el equipo sale completamente al azar.
  /// [typeSlug] pide un tipo temático: si no alcanzan, completa con otros.
  List<PokemonSummary> pick({
    required List<PokemonSummary> pool,
    required int size,
    String? typeSlug,
    List<PokemonSummary>? balancedTo,
    Set<int> exclude = const {},
  }) {
    var candidates = [
      for (final p in pool)
        if (!exclude.contains(p.id)) p,
    ];
    // Con muy pocos Pokémon se permite repetir los de tu equipo antes que quedarse sin rival.
    if (candidates.isEmpty) candidates = [...pool];
    candidates.shuffle(_random);
    var themed = const <PokemonSummary>[];
    if (typeSlug != null) {
      themed = [
        for (final p in candidates)
          if (p.types.any((t) => t.slug == typeSlug)) p,
      ];
      // Estable: los del tipo van primero y conservan su orden al azar.
      candidates = [
        ...themed,
        for (final p in candidates)
          if (!themed.contains(p)) p,
      ];
    }
    final count = min(size, candidates.length);
    if (balancedTo == null || balancedTo.isEmpty) {
      return candidates.take(count).toList();
    }
    return _balanced(candidates, count, balancedTo, themed: themed);
  }

  /// Para cada uno de tus Pokémon, el rival con el total de estadísticas más
  /// cercano; con tema, solo entre los del tipo mientras alcancen.
  List<PokemonSummary> _balanced(
    List<PokemonSummary> candidates,
    int count,
    List<PokemonSummary> mine, {
    required List<PokemonSummary> themed,
  }) {
    final chosen = <PokemonSummary>[];
    for (var i = 0; i < count; i++) {
      final target = mine[i % mine.length].stats.total;
      final options = [
        for (final p
            in (themed.length - chosen.length > 0 ? themed : candidates))
          if (!chosen.contains(p)) p,
      ];
      options.sort(
        (a, b) => (a.stats.total - target).abs().compareTo(
          (b.stats.total - target).abs(),
        ),
      );
      chosen.add(options.first);
    }
    return chosen;
  }
}
