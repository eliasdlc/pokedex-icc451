import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../pokedex/domain/entities/catalog_query.dart';
import '../../pokedex/domain/entities/pokemon_summary.dart';

/// El avance es lo ya descargado: la app no registra "vistos".
final regionSavedCountProvider = StreamProvider.autoDispose.family<int, int>(
  (ref, generationId) => ref
      .watch(pokedexRepositoryProvider)
      .watchCatalogCount(CatalogQuery(generationId: generationId)),
);

/// Independiente del catálogo: no toca sus filtros. Un tramo de 200 cubre cualquier generación.
final regionPokemonProvider = StreamProvider.autoDispose
    .family<List<PokemonSummary>, ({int generationId, String search})>((
      ref,
      request,
    ) {
      // Reconsulta al cambiar el idioma: el orden por nombre depende de él.
      ref.watch(languageCodeProvider);
      return ref
          .watch(pokedexRepositoryProvider)
          .watchCatalog(
            CatalogQuery(
              generationId: request.generationId,
              search: request.search,
            ),
            limit: 200,
          );
    });
