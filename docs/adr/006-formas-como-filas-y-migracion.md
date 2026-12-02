# ADR-006: Formas como filas de pokemon, movimientos por versión y método, y migraciones del esquema 1 al 3

* Estado: aceptada
* Fecha: 2026-11-03
* Decisores: Elías De La Cruz Jiménez

## Contexto

El enunciado publicado el 28 de octubre hizo obligatorios RF-DET-05
(movimientos: por defecto la versión seleccionada y el método level-up, filtros
por método level-up, MT, Tutor y Huevo, orden por nivel o nombre, lista
virtualizada de al menos 20 elementos) y RF-DET-08 (selector de variantes y
formas que actualiza sprite, tipos y movimientos). El esquema 1 no podía
representarlos: `pokemon_moves` tenía como llave {pokemon_id, move_id} con un
solo nivel y solo guardaba level-up, y no había formas ni versiones de los
juegos. Además, una instalación con un esquema anterior guarda favoritos y
partidas que no tienen copia remota, y PS-10 pide documentar las migraciones
del esquema local. Después, el nombre japonés del Pokémon (ficha y trivia)
pidió una columna más.

## Decisión

1. Las formas (Raichu de Alola, Mega Charizard X) son filas de la misma tabla
   `pokemon`, con `is_default = 0`, su `species_id` y `form_name_es` y
   `form_name_en`. El catálogo, el conteo y la trivia filtran `is_default = 1`.
   La ficha muestra el número nacional de la especie (Raichu de Alola es #0026
   aunque su id sea 10100).
2. Las formas llegan con el detalle: la consulta `Detail` trae
   `varieties: pokemons { ...SummaryFields }` dentro de la especie, y
   `upsertDetail` las guarda en la misma transacción que el detalle.
3. Tabla nueva `version_groups` (id, nombre, generación, orden), que llega con
   los datos estáticos. `pokemon_moves` pasa a tener la llave {pokemon_id,
   move_id, version_group_id, method_id, level} y el índice
   `idx_pokemon_moves_version`.
4. `Detail` pide `pokemonmoves` solo como ids (movimiento, versión, método 1 a 4
   y nivel) y cada movimiento una sola vez en la raíz `move`: la respuesta de
   Charizard baja de 237 KB a unos 117 KB (medido el 28 de octubre).
5. `schemaVersion` sube a 2. `onUpgrade` (de 1 a 2): agrega las columnas
   nuevas a `pokemon`, rellena `species_id = id` (en el esquema 1 toda fila era
   la forma por defecto), recrea `pokemon_moves` con la llave nueva, crea
   `version_groups`, borra la meta `static` y vence los `detail:%`
   (`last_synced_at = 0`), para que los datos estáticos y los detalles se
   vuelvan a pedir por la política de vigencia. No los marca `stale`: eso
   significa "alterado a mano" y sacaría el aviso de datos alterados en cada
   ficha vieja. No toca favoritos, trivia, logros ni batallas.
6. `schemaVersion` sube a 3. `onUpgrade` (de 2 a 3): agrega `name_ja` a
   `pokemon`, vacía la huella y vence los `pokemon:%` (`content_hash = NULL`,
   `last_synced_at = 0`). La revalidación siguiente vuelve a pedir cada
   Pokémon y, como la huella ya no coincide, reescribe la fila con su nombre
   japonés. El vigilante de integridad ignora un recurso sin huella, así que no
   lo toma por alterado.

## Alternativas consideradas

* Tabla aparte `pokemon_forms`: duplica tipos, estadísticas, imágenes y huella;
  el almacén de imágenes, el vigilante de integridad y las consultas
  necesitarían dos caminos para lo mismo.
* Descargar todas las formas con el catálogo: más datos en la primera ejecución
  para algo que solo se ve al abrir una ficha; `CatalogIds` seguiría pidiendo
  solo las formas por defecto.
* Migración destructiva (borrar la base y crearla de nuevo): el código más
  simple, pero pierde favoritos, partidas y logros, que no tienen copia remota
  (OF-21, PS-11).
* Movimientos con la forma de la v1 (cada fila con nombre, poder y tipo): la
  respuesta de Charizard pesaría el doble.

## Consideraciones

* La migración de 2 a 3 tiene prueba automática en
  `test/data/name_ja_test.dart` (grupo "migración de la versión 2 a la 3"):
  arma una base con `user_version = 2` y un favorito, la abre con la versión
  actual y comprueba que la fila y el favorito se conservan, que `name_ja`
  queda vacía y que la revalidación siguiente la llena.
* `species_id` es nullable porque `addColumn` no puede exigir un valor a filas
  que ya existen; el `UPDATE` lo rellena en la misma migración.
* Quien instala por primera vez no pasa por `onUpgrade`: `onCreate` crea el
  esquema 3 directamente.

## Consecuencias

* Positivas: las formas reutilizan todo lo que ya tenía un Pokémon (tipos,
  imágenes, huella, sincronización); el selector y los filtros de movimientos
  leen la base local y funcionan offline para fichas ya abiertas; los datos del
  usuario sobreviven a la actualización.
* Negativas: `COUNT(*) FROM pokemon` incluye formas, así que todo conteo del
  catálogo debe filtrar `is_default = 1`; después de actualizar y hasta que
  vuelva la red, las fichas viejas no tienen movimientos (la sincronización
  los vuelve a pedir sola); la migración de 1 a 2 no tiene prueba automática
  (la de 2 a 3 sí); la huella no cubre las columnas de forma ni los
  movimientos.