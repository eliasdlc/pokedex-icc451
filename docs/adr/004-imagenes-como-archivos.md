# ADR-004: Imágenes como archivos con ruta en la base; sprite para el catálogo y arte oficial bajo demanda

* Estado: aceptada
* Fecha: 2026-11-06
* Decisores: Elías De La Cruz Jiménez

## Contexto

El catálogo, los favoritos, la trivia y las batallas deben mostrar imágenes sin
conexión (PA-10, PA-11). El enunciado no obliga a descargar todo en la primera
ejecución y pide uso responsable de memoria. Medido el 20 de octubre sobre los
números 1, 25 y 133: el arte oficial pesa entre 118 y 203 KB y el sprite entre
543 y 597 bytes. Estimado para 1025 Pokémon: unos 150 MB de arte contra menos de
1 MB de sprites.

## Decisión

* Guardar cada imagen como archivo en la carpeta de soporte de la app
  (`images/sprite/<id>.png`, `images/artwork/<id>.png`) y su ruta en
  `pokemon.sprite_file` y `pokemon.artwork_file`.
* El catálogo usa el sprite. Los sprites se bajan en segundo plano después de
  la sincronización del catálogo, de 40 en 40 y 4 en paralelo; si se pierde el
  servicio se detiene y continúa en la próxima reconexión.
* El arte oficial se descarga al abrir la ficha (online preference).
* `PokemonImage` elige: archivo del arte, archivo del sprite, red, y por último
  el marcador "Imagen no disponible sin conexión". Decodifica al tamaño pintado
  (`cacheWidth`).
* Escritura a `.part` y renombre: un corte a mitad no deja un PNG roto.

## Alternativas consideradas

* `cached_network_image`: caché por URL con expiración propia. La base no sabe
  qué imagen tiene cada Pokémon, el sistema puede purgar la caché y no hay
  forma de saber offline si la trivia tiene suficientes imágenes.
* Descargar todo el arte oficial al inicio: del orden de 150 MB (estimado) y
  minutos de descarga en la primera ejecución, justo lo que el enunciado deja fuera del
  alcance obligatorio.

## Consideraciones

* El profesor aceptó en clase justificar el uso del sprite en el catálogo.
* La trivia usa `playablePokemon()`: solo Pokémon con algún archivo de imagen;
  así su umbral se evalúa con datos locales.

## Consecuencias

* Positivas: imágenes consultables desde la base, catálogo completo con poco
  almacenamiento, trivia que sabe si puede jugarse offline.
* Negativas: el arte oficial offline solo existe para fichas abiertas con red;
  el vigilante de integridad no cubre las rutas de imagen; borrar los datos de
  la app borra también las imágenes (lo esperado).