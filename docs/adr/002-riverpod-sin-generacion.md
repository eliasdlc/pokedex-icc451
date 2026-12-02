# ADR-002: Riverpod 3 sin generación de código para estado e inyección

* Estado: aceptada
* Fecha: 2026-11-07
* Decisores: Elías De La Cruz Jiménez

## Contexto

El enunciado exige gestión de estado estructurada, dependencias inyectadas y
sustituibles, y una presentación que no conozca el cliente GraphQL ni la base.
Las pantallas deben reaccionar a streams de la base (catálogo, detalle,
favoritos), a la conectividad y al estado de la sincronización, y las pruebas
deben poder cambiar la API real por una falsa.

## Decisión

Usar `flutter_riverpod` 3.4 con providers escritos a mano: `Provider` para
servicios, `NotifierProvider` para estado síncrono con acciones
(`CatalogController`), `AsyncNotifierProvider` para ajustes persistidos,
`StreamProvider` para lo que viene de Drift y del monitor, y
`StreamProvider.autoDispose.family` para la ficha de cada Pokémon. Toda la
composición vive en `lib/app/di/providers.dart`, el único archivo que nombra
clases concretas: cada provider de infraestructura se declara con el tipo del
contrato (`Provider<PokedexRepository>`, `Provider<SyncService>`,
`Provider<GamificationRepository>`, `Provider<DebugConsole>`) y devuelve la
implementación de la capa de datos.

## Alternativas consideradas

* Bloc/Cubit: patrón sólido y muy conocido, pero cada pantalla necesita su
  clase de eventos y estados, y la inyección se hace aparte (por ejemplo con
  `get_it` o `RepositoryProvider`). Más código para el mismo resultado.
* Provider: más simple, pero depende de `BuildContext` para leer, no detecta
  dependencias circulares en compilación y sus propios autores recomiendan
  Riverpod como sucesor.
* riverpod_generator: anotaciones `@riverpod` que generan los providers. Reduce
  algo de código, pero añade un segundo generador junto al de Drift, y oculta
  el tipo de provider, que es justo lo que hay que explicar en la defensa.

## Consideraciones

* `StateProvider` y `StateNotifierProvider` son legado en Riverpod 3; no se usan.
* Las pruebas sustituyen la infraestructura con `overrideWithValue`
  (`test/support/test_app.dart`): base en memoria, API falsa, conectividad
  controlable e imágenes falsas.
* `ref.watch` en `build` reconstruye; `ref.read` en callbacks no suscribe.
* Las pantallas importan `providers.dart`, pero nunca un archivo de `data/`:
  `test/architecture/layers_test.dart` lo comprueba en cada `flutter test`.

## Consecuencias

* Positivas: inyección y estado con la misma herramienta; la UI se repinta sola
  cuando Drift emite; pruebas de widgets sin red.
* Negativas: hay que entender cuándo un provider se destruye (`autoDispose`) y
  cuándo vive toda la app; un error de `ref.watch` dentro de callbacks provoca
  reconstrucciones innecesarias.