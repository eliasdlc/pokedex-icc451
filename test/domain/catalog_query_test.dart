import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokedex/domain/entities/catalog_query.dart';

void main() {
  test('la búsqueda sola no cuenta como filtro activo', () {
    expect(const CatalogQuery(search: 'pika').activeCount, 0);
  });

  test('cuenta cada tipo, cada filtro y un orden distinto al de número', () {
    const query = CatalogQuery(
      typeIds: {10, 11},
      generationId: 1,
      abilityId: 65,
      favoritesOnly: true,
      sort: CatalogSort.name,
    );
    expect(query.activeCount, 6);
    expect(const CatalogQuery(ascending: false).activeCount, 1);
  });
}
