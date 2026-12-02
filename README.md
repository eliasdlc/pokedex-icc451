# Pokédex offline first

Proyecto final de ICC-451 Desarrollo de Aplicaciones Móviles, PUCMM, profesor
Freddy Peña.

| Integrante | Matrícula | Responsabilidad principal |
|---|---|---|
| Elías De La Cruz Jiménez | 1015-5971 | Todo el proyecto (único integrante) |

## 1. Descripción del proyecto

Pokédex para Android construida con Flutter, GraphQL (PokéAPI v1beta2) y una base
SQLite local (Drift) que es la fuente de verdad de la interfaz. La app funciona
igual con o sin Internet: la red solo actualiza la base; las pantallas nunca
consumen una respuesta remota directamente. Incluye catálogo con búsqueda,
filtros y orden, ficha completa con formas y movimientos por versión,
favoritos, trivia "¿Quién es este Pokémon?" y batallas, todo disponible sin
conexión con los datos guardados.

## 2. Requisitos de ejecución

* Flutter 3.47 (canal stable) con Dart 3.13. Probado con Flutter 3.47.9 y Dart 3.13.7.
* Android SDK con un dispositivo o emulador Android (`minSdk` y `targetSdk` los
  define Flutter: `flutter.minSdkVersion`, `flutter.targetSdkVersion`).
* JDK 17 (el proyecto Android compila con Java 17).
* Internet en la primera ejecución. Después, la app funciona sin conexión.

## 3. Instalación

```bash
git clone git@github.com:eliasdlc/pokedex-icc451.git pokedex
cd pokedex
flutter pub get
# Los archivos generados (app_database.g.dart y lib/l10n/gen) están en el
# repositorio. Si cambias tables.dart, regenera:
dart run build_runner build --delete-conflicting-outputs
flutter run
```

Variantes útiles:

```bash
# Arrancar con la API "caída" desde el primer segundo (prueba PA-08)
flutter run --dart-define=SIMULATE_API_DOWN=true

# Medir rendimiento (compilación AOT, como en producción)
flutter run --profile

# APK de entrega
flutter build apk --release
```

Identificador de la app: `edu.pucmm.icc451.pokedex`.

Pruebas y calidad:

```bash
flutter analyze                                    # No issues found!
dart format --output=none --set-exit-if-changed lib test
flutter test --exclude-tags live                   # 383 pruebas: dominio, datos, widgets, juegos, perfil, horizontal y capas
flutter test --exclude-tags live --coverage        # genera coverage/lcov.info
flutter test --tags live --run-skipped test/live   # 7 pruebas contra PokéAPI real
```

Las pruebas de `test/live` usan la red y por eso están marcadas con la etiqueta
`live` y se saltan por defecto (`dart_test.yaml`). `test/architecture/layers_test.dart`
comprueba la regla de dependencia en cada corrida: falla si el dominio importa
Flutter, Drift, GraphQL o la capa de datos, o si la presentación importa datos o
la base.

## 4. Tecnologías y justificación de dependencias

| Paquete | Versión | Para qué | Por qué este y no otro |
|---|---|---|---|
| flutter_riverpod | ^3.4.3 | Gestión de estado e inyección de dependencias | Providers sin `BuildContext`, sustituibles en pruebas con `overrideWithValue`; sin generación de código (ADR-002) |
| drift | ^2.35.2 | Persistencia estructurada sobre SQLite | Tablas tipadas, transacciones, consultas reactivas (`watch`), índices declarados y migraciones (ADR-001, ADR-006) |
| drift_flutter | ^0.3.1 | Abre la base en el dispositivo | Ubica `pokedex.sqlite` y corre SQLite en un isolate de fondo |
| graphql | ^5.2.4 | Cliente GraphQL | `HttpLink` con encabezados propios; se usa con `FetchPolicy.noCache` porque la caché no es la fuente de verdad |
| http | ^1.6.0 | Transporte HTTP del cliente GraphQL y descarga de imágenes | Cliente inyectable en pruebas |
| connectivity_plus | ^7.3.2 | Saber si el dispositivo tiene red | Solo es la primera señal: la disponibilidad real se confirma con una sonda GraphQL |
| path_provider, path | ^2.1.6, ^1.9.1 | Carpeta de la app para guardar imágenes | Rutas portables por plataforma |
| crypto | ^3.0.7 | sha1 de cada registro | Huella para el delta y para detectar datos alterados (ADR-003) |
| collection | ^1.19.1 | `slices` para partir los ids en lotes | Evita reescribir utilidades de listas |
| share_plus | ^13.3.1 | Compartir la Pokémon Card | API multiplataforma de compartir archivos |
| audioplayers | ^6.8.1 | El grito del Pokémon en la ficha | Reproduce un archivo local o una URL con la misma API; el grito descargado se guarda en el dispositivo y suena sin red |
| intl, flutter_localizations | ^0.20.3, SDK | Textos en español e inglés | Requerido por el generador de `gen-l10n` |
| flutter_lints | ^6.0.0 (dev) | Reglas del analizador | Base oficial, ampliada en `analysis_options.yaml` |
| drift_dev, build_runner | ^2.35.1, ^2.16.2 (dev) | Generan `app_database.g.dart` | Requeridos por Drift |

## 5. Arquitectura

Tres capas por funcionalidad. Todas las dependencias apuntan al dominio; el
dominio no importa Flutter, Drift ni GraphQL.

* Presentación: widgets y providers. Observa streams del repositorio; nunca toca
  el cliente GraphQL ni la base.
* Dominio: `PokemonSummary`, `PokemonDetail` (con `movesFor` para filtrar
  movimientos por versión, método y orden), `CatalogQuery`, los contratos
  `PokedexRepository` (con `typeEfficacy()` para las batallas), `SyncService`,
  `GamificationRepository` y `DebugConsole`, y reglas puras (`ToggleFavorite`,
  `computeMatchups`, `TriviaEngine`, `BattleEngine`).
* Datos: `PokedexRepositoryImpl` (solo lee y escribe la base),
  `SyncEngine` (única pieza que habla con la red), fuentes local y remota, DTO
  y mapeadores, `DriftGamificationRepository` y `DriftDebugConsole`. Toda
  excepción de infraestructura se traduce a un `Failure` del dominio.
* Ninguna pantalla importa la capa de datos ni la base: hasta la batalla y el
  Laboratorio pasan por contratos del dominio. Lo verifica
  `test/architecture/layers_test.dart`.

Los siete diagramas están en `docs/arquitectura.md` (capas, modelo de datos,
flujo de sincronización, las máquinas de estado del indicador y de la
sincronización, el arranque y los datos alterados), con su fuente Mermaid en
`docs/diagramas/`. Las decisiones, en `docs/adr/` (ADR-001 a ADR-007).

## 6. Estructura del proyecto

```
lib/
  main.dart                       ProviderScope + PokedexApp
  app/                            MaterialApp, navegación, tema, onboarding
    di/providers.dart             raíz de composición: el único lugar con clases concretas
    home_tab.dart                 pestaña visible (la ficha puede llevar al catálogo)
    theme/                        AppTokens (roles de color), tipografías, paleta de tipos
  core/
    audio/                        SoundEffects: efectos 8-bit de la trivia y las batallas
    config/app_config.dart        todos los tiempos y límites citables
    connectivity/                 ServiceAvailability, SyncState, composeIndicator
    database/                     AppDatabase (Drift, esquema 4 y sus migraciones) y tables.dart
    error/failures.dart           fallos de dominio (clase sellada)
    media/                        MediaCache: gritos guardados en el dispositivo
    network/                      ConnectivityMonitor, retryWithBackoff, ApiFailureSimulator
    utils/                        contentHash (sha1), Debouncer
  features/
    pokedex/
      domain/                     entidades, contratos (PokedexRepository, SyncService), casos de uso
      data/                       remote (GraphQL, DTO, consultas), local (Drift), mappers,
                                  images (FileImageStore), sync (SyncEngine), repositories
      presentation/               catálogo, detalle, favoritos
    games/
      domain/                     TriviaEngine, BattleEngine, BattleSession, equipo, objetos,
                                  modos (torneo y Liga), logros, contrato GamificationRepository
      data/                       DriftGamificationRepository
      presentation/               jugar, trivia, batalla, arena, mi equipo y su selector
    profile/
      domain/                     TrainerProfile (rango por logros), TrainerIdentity (nombre y personaje)
      presentation/               Perfil, Ficha de entrenador y logros
    regions/
      domain/                     RegionInfo
      presentation/               lista de regiones y pantalla de cada región
    settings/
      domain/                     contrato DebugConsole (consola SQL del Laboratorio)
      data/                       DriftDebugConsole
      presentation/               ajustes y Laboratorio
  shared/                         cabecera con luces de conexión, teclas, barra Pokébola, imagen con respaldo, chips de tipo,
                                  layout/ para el modo horizontal
```

## 7. Estrategia offline first

1. La interfaz se suscribe a consultas de Drift (`watch`). Cuando el motor de
   sincronización escribe, Drift notifica y la pantalla se repinta sola.
2. La respuesta GraphQL solo se valida y se guarda; nunca se usa como estado
   de pantalla.
3. Primera ejecución (carga inicial): datos estáticos (18 tipos, 324
   efectividades, 9 generaciones con su región, versiones de los juegos,
   habilidades) y el catálogo ligero completo (1025 Pokémon) en lotes de 100,
   en segundo plano. La interfaz aparece de inmediato y es usable desde el
   primer lote.
4. Bajo demanda: al abrir una ficha se pide su detalle (habilidades con efecto,
   formas de la especie, movimientos por versión y método, cadena evolutiva,
   descripción) y el arte oficial.
5. Datos del usuario (favoritos, puntuaciones, logros, batallas, ajustes) viven
   solo en local: PokéAPI es de solo lectura y la sincronización nunca los toca.
6. Online preference: con servicio, la app prefiere datos frescos sin bloquear
   la navegación. La interfaz sigue leyendo solo de Drift; lo que cambia es
   cuándo se refresca la base: al abrir la app, al volver la red (sin tocar
   nada), al abrir una ficha guardada hace más de una hora y cuando un registro
   vence su vigencia de 7 días. Sin servicio no se pide nada y se muestra la
   copia local con su origen y su última sincronización en el indicador.

## 8. Uso de GraphQL y estrategia de paginación

Todas las consultas están en `lib/features/pokedex/data/remote/queries.dart`,
contra `https://graphql.pokeapi.co/v1beta2`, con `User-Agent` ASCII (sin él,
PokéAPI responde 403). Cada una pide solo los campos que la base guarda.

| Consulta | Qué trae | Cuándo |
|---|---|---|
| `Health` | `generation(limit: 1) { id }` | Sonda de disponibilidad, timeout 5 s |
| `StaticData` | tipos, `typeefficacy`, generaciones con región, `versiongroup`, habilidades de la serie principal | Arranque, si tienen más de 7 días |
| `CatalogIds` | ids de `pokemon` con `is_default = true` | Cada sincronización (delta) |
| `CatalogByIds` + fragmento `SummaryFields` | nombre es/en, especie, si es la forma por defecto y el nombre de la forma, generación, cadena evolutiva, tipos, 6 estadísticas, habilidades, URL del sprite y del arte oficial | Lotes de 100 ids faltantes, y revalidación |
| `Detail` | altura, peso, shiny, habilidades con efecto, las formas de la especie (`varieties`, con `SummaryFields`), movimientos solo como ids (`pokemonmoves`: movimiento, versión, método 1 a 4 y nivel) más la raíz `move` con cada movimiento una sola vez, grupos huevo, descripción, cadena evolutiva con sus condiciones | Al abrir la ficha, o si su detalle venció o fue alterado |

Los nombres y textos se piden con `language_id` 7 (español) y 9 (inglés).
Pedir los movimientos como ids y cada movimiento una vez hace que la respuesta
de Charizard pese unos 117 KB en vez de 237 KB (medido el 28 de octubre).

Paginación (RF-CAT-02): PokéAPI no ofrece cursor de cambios ni fecha de
modificación, así que la descarga no pagina por offset: pide la lista de ids
remotos, la resta de los locales y trae solo los faltantes en lotes de 100 con
`id: {_in: [...]}` (ADR-003). La pantalla pagina sobre la base local: `LIMIT`
creciente de 60 en 60. La lista de movimientos de la ficha es perezosa
(`SliverList.builder`).

## 9. Estrategia de sincronización

Unidireccional (PokéAPI a la base local), en segundo plano, en
`lib/features/pokedex/data/sync/sync_engine.dart`.

* Disparadores: el servicio pasa a `online` (arranque, vuelta de la red, fin de
  la caída simulada), deslizar para actualizar, botón "Reintentar ahora" del
  indicador, "Sincronizar ahora" del Laboratorio, y el vigilante de integridad
  cuando hay registros alterados.
* Delta por conjunto de ids: ids remotos menos ids locales = lo que falta.
  Recupera también una fila borrada a mano.
* Huella por recurso: `sync_meta` guarda un sha1 por `pokemon:<id>` y
  `detail:<id>`. Si la huella remota coincide con la guardada, la fila existe y
  su estado es `ok`, no se reescribe.
* Vigencia (TTL): 7 días. Lo vencido se revalida por lotes comparando huellas.
* Prevención de duplicados: upsert por clave primaria dentro de transacciones;
  repetir la sincronización no crea filas nuevas.
* Concurrencia: un trabajo por llave (`refresh`, `detail:<id>`, `sprites`); una
  segunda petición igual reutiliza el `Future` en curso.
* Resiliencia: timeout de 12 s por consulta y 5 s para la sonda; hasta 4
  intentos con backoff exponencial (esperas de 0.5, 1 y 2 s, con jitter de más o
  menos 20 %; el doble si la API responde 429). Solo se reintentan fallos
  transitorios (sin red, servicio no disponible, 429). Cada reintento se
  registra en consola: `sync: reintento N tras <motivo>`, y la rendición,
  `sync: se rinde tras los reintentos: <motivo>`. Con red y sin API, un
  pedido manual (Sincronizar ahora, deslizar para actualizar, Reintentar)
  igual intenta con backoff; uno automático espera a que vuelva el servicio.
* Respuestas parciales: si GraphQL devuelve datos y errores, se aceptan los
  datos y la validación de los DTO descarta los registros incompletos.
* Interrupción: cada lote se escribe en una transacción; si la app muere a
  mitad, SQLite deshace ese lote. Las imágenes se escriben a un `.part` y se
  renombran.
* Restauración de datos alterados (OF-19 a OF-21): la huella de cada fila se
  recalcula en otro isolate (`Isolate.run`) y se compara con la guardada al
  iniciar la app, al recuperar la conectividad, al abrir la ficha (solo ese
  Pokémon), cada 20 s, al volver a primer plano y desde el Laboratorio. Lo
  alterado se marca `stale`; con servicio se corrige desde la API, que siempre
  prevalece; sin servicio la ficha muestra un aviso y se corrige al reconectar.
  Solo toca datos del catálogo: favoritos, puntuaciones y logros no tienen
  equivalente remoto y no se sobrescriben.
* Registro de última sincronización: `sync_meta` con `resource = 'catalog'`;
  el indicador lo muestra como "hace N min".

## 10. Persistencia local

SQLite con Drift, archivo `pokedex.sqlite`, modo WAL (se lee mientras la
sincronización escribe). 19 tablas:

| Grupo | Tablas |
|---|---|
| Catálogo y detalle (de la API) | `pokemon`, `poke_types`, `pokemon_types`, `type_efficacy`, `generations`, `version_groups`, `abilities`, `pokemon_abilities`, `moves`, `pokemon_moves`, `evolutions` |
| Datos del usuario (solo locales) | `favorites`, `trivia_scores`, `achievements`, `battle_records`, `team_slots`, `league_wins`, `app_settings` |
| Metadatos | `sync_meta` (recurso, última sincronización, hash, estado `ok`/`stale`/`error`, intentos, último error) |

Las formas de una especie (Raichu de Alola, Mega Charizard X) son filas de
`pokemon` con `is_default = 0` y su `species_id`; el catálogo muestra solo las
filas por defecto. `pokemon_moves` tiene como llave {pokemon_id, move_id,
version_group_id, method_id, level}, porque el mismo movimiento se aprende
distinto en cada juego.

Índices declarados (`@TableIndex`):

| Índice | Columnas | Consulta que atiende |
|---|---|---|
| `idx_pokemon_name` | `name_es, name_en` | búsqueda y orden por nombre |
| `idx_pokemon_generation` | `generation_id` | filtro por generación o región |
| `idx_pokemon_total` | `stat_total` | orden por total de estadísticas |
| `idx_pokemon_species` | `species_id` | formas de una especie en la ficha |
| `idx_pokemon_types_type` | `type_id` | filtro por tipo |
| `idx_pokemon_abilities_ability` | `ability_id` | filtro por habilidad |
| `idx_pokemon_moves_version` | `pokemon_id, version_group_id` | movimientos de la versión elegida |
| `idx_evolutions_chain` | `chain_id` | cadena evolutiva de la ficha |

Migraciones del esquema local (PS-10): `schemaVersion` es 4. Quien instala por
primera vez pasa por `onCreate`; quien tenía una versión anterior pasa por
`onUpgrade`, paso a paso (ADR-006):

* De 1 a 2: agrega `species_id`, `is_default` y los nombres de forma a
  `pokemon`, rellena `species_id = id`, recrea `pokemon_moves` con su nueva
  llave, crea `version_groups`, borra la meta `static` y vence los `detail:%`
  (`last_synced_at = 0`) para que la política de vigencia los vuelva a pedir.
  No los marca `stale`, porque `stale` significa "alterado a mano" y sacaría el
  aviso de datos alterados en cada ficha vieja.
* De 2 a 3: agrega `name_ja` y vence los `pokemon:%` sin huella, para que la
  revalidación siguiente llene el nombre japonés sin que el vigilante los tome
  por alterados.
* De 3 a 4: crea `team_slots` (mi equipo de batalla, hasta 6 lugares con su
  objeto) y `league_wins` (una fila por Liga ganada), las dos vacías.

Ninguna toca favoritos, trivia, logros ni batallas. La migración de 2 a 3 tiene
prueba automática (`test/data/name_ja_test.dart`): conserva la fila y el
favorito y la revalidación llena la columna nueva. La de 3 a 4 también
(`test/data/schema_v4_test.dart`): crea las dos tablas vacías, conserva el
catálogo y el favorito, y después guarda el equipo y la Liga.

Imágenes: archivos en la carpeta de soporte de la app (`images/sprite/<id>.png`,
`images/artwork/<id>.png`) con su ruta en `pokemon.sprite_file` y
`pokemon.artwork_file`. Los sprites del catálogo se bajan en segundo plano, 4 en
paralelo; el arte oficial, al abrir la ficha (ADR-004).

## 11. Gestión de conectividad e indicador global

`ConnectivityMonitor` combina `connectivity_plus` con una sonda GraphQL:

| Situación | Estado |
|---|---|
| Sin ninguna red | `offline` (Sin conexión) |
| Red y la sonda responde en 5 s | `online` (En línea) |
| Red pero la sonda falla, tarda o la caída está simulada | `serviceUnavailable` (Servicio no disponible) |

Mientras no esté en línea, vuelve a sondear cada 15 s y lo registra en consola
(`conectividad: serviceUnavailable, nueva sonda en 15 s`). Si estaba en línea y
la red desaparece, espera 2 s (`AppConfig.offlineGrace`) y vuelve a mirar antes
de anunciar "Sin conexión": un corte breve no hace parpadear el indicador
(IND-06). La sincronización es una
segunda dimensión (`idle`/`syncing`); `composeIndicator` combina ambas y nunca
muestra "Sincronizando" sin servicio. El indicador son las tres luces y la
pantalla LCD de `PokedexHeader`, arriba en las pantallas principales, con
texto y etiqueta semántica (no depende solo del color). Al tocar las luces abre
`showConnectionSheet`, una hoja con el origen de los datos, la última
sincronización, cuántos Pokémon hay en el dispositivo y los registros alterados
pendientes.

Simular la caída de la API (PA-08):

* En caliente: Ajustes, Laboratorio, interruptor "Simular caída de la API". La
  fuente remota y la sonda fallan como un 503 aunque haya red.
* Al compilar: `flutter run --dart-define=SIMULATE_API_DOWN=true`.

El Laboratorio también tiene la consola SQL que sirve de inspector de base de
datos (PA-13 y PA-16), "Sincronizar ahora", "Verificar integridad ahora" y la
lista de `sync_meta`. Después de un `UPDATE` o `DELETE` en la consola, el
vigilante de integridad corre de inmediato y muestra cuántos registros
alterados encontró.

## 12. Funcionalidades adicionales implementadas

Del enunciado, además del catálogo, la ficha básica y los favoritos:

* Ficha: tabla de daño x4, x2, x0.5, x0.25 y x0; peso, altura y grupos huevo;
  shiny; selector de formas (Normal, Alola, Galar...) que cambia imagen, tipos y
  movimientos; movimientos por versión del juego, método (Nivel, MT, Tutor,
  Huevo) y orden por nivel o nombre, en lista perezosa; el dato "Región" abre
  el catálogo filtrado por esa generación; favorito animado y Hero desde el
  catálogo.
* Pokémon Card compartible como imagen generada en el dispositivo.
* Filtros por tipo, generación y habilidad; orden por nombre, número y
  estadísticas; búsqueda, filtros y orden conservados entre sesiones.
* Trivia "¿Quién es este Pokémon?": 10 preguntas, 15 s cada una, 4 opciones;
  100 puntos por acierto más hasta 100 por rapidez más 10 por racha; ranking
  local de las 10 mejores; en español e inglés; offline con al menos 4 Pokémon
  con imagen guardada (si no, aviso en los dos idiomas).
* Logros (RF-TRV-04), con sus umbrales:

| Logro | Se desbloquea cuando |
|---|---|
| Primer acierto | aciertas una pregunta de trivia |
| Racha de 5 | aciertas 5 preguntas seguidas |
| Ronda perfecta | aciertas todas las preguntas de una ronda |
| 1000 puntos | terminas una ronda con 1000 puntos o más |
| Primera victoria | ganas una batalla |
| Cinco victorias | llevas 5 batallas ganadas en total |
| Coleccionista | tienes 10 favoritos |
| Maestro de tipos | tu Pokémon acierta un ataque súper eficaz x4 en batalla |

Propias (creatividad):

* Batallas por turnos con datos locales: combate rápido, de equipo (hasta 6),
  torneo de 3 rondas y Liga Pokémon (Alto Mando de 4 y Campeón, sin curación
  entre combates). Dificultad Fácil, Normal y Difícil: el rival va del nivel 45
  al 55, y en Difícil cambia de Pokémon y usa Hiperpoción. Mochila (Poción,
  Superpoción, Hiperpoción, Revivir, Restaurar todo) y objetos equipables
  (Baya Aranja, Baya Zidra, Restos, Banda Focus, Banda Elección). Fórmula de
  daño de la serie principal a cualquier nivel, STAB, efectividad desde la
  base y crítico 1/24. Motor en Dart puro, probado con semilla fija.
* Mi equipo: se guarda en la base (esquema 4). El selector busca y filtra por
  tipo y generación entre todos los Pokémon del catálogo local; elegir uno sin
  detalle lo descarga a la base con servicio, y sin servicio se avisa.
* Regiones con el mapa de cada región como cabecera, empaquetado en la app
  (se ve sin red) y ampliable a pantalla completa.
* Entrenador: nombre y personaje elegidos en el onboarding y editables en
  Perfil; la Ficha y la comparación de tamaño usan el sprite elegido, a escala
  real (1,6 m contra la altura del Pokémon).
* Sonido: efectos 8-bit originales generados por un script propio y gritos de
  PokéAPI cacheados en el dispositivo, en la trivia y las batallas, con su
  ajuste para apagarlos.
* Filtros y orden en una sola hoja, abierta por un botón junto a la búsqueda.
* Modo horizontal: la Pokédex acostada, con la rueda de entradas, el Pokémon en
  su hábitat, las secciones como teclas en la cabecera, la cadena de evolución
  a lo ancho y combates a pantalla completa donde el rival se revela al salir.
* Perfil: Ficha de entrenador con rango en estrellas según los logros (con 8
  logros, 3 dan una estrella, 6 dos y 8 tres), logros con su fecha y progreso
  por región.
* Onboarding de 3 pantallas, temas claro y oscuro, español e inglés en toda la
  app, fuentes Poppins, Tiny5, Roboto Mono y Noto Sans JP empaquetadas
  (funcionan sin red).

## 13. Limitaciones conocidas

* La huella de `pokemon:<id>` cubre id, nombre, nombres es/en, generación, las 6
  estadísticas y los tipos; la de `detail:<id>` cubre altura, peso,
  descripciones, grupos huevo, tasa de captura, legendario y mítico. Una edición
  manual de otras columnas (`stat_total`, rutas o URL de imagen, habilidades,
  movimientos, evoluciones, formas) no la detecta el vigilante.
* Una fila borrada a mano la detecta el vigilante porque `sync_meta` la da
  por guardada y no existe; se vuelve a descargar como un registro alterado.
* Si la base se edita fuera de la app (por ejemplo con un inspector externo),
  Drift no se entera: las pantallas se actualizan cuando el vigilante o la
  ficha detectan el registro alterado (máximo 20 s, al volver a primer plano o
  al abrir esa ficha).
* La consola SQL del Laboratorio es una herramienta de depuración para la
  defensa: ejecuta SQL arbitrario sobre la base y no debería existir en una
  versión publicada.
* El detalle offline (y sus formas y movimientos) solo existe para los Pokémon
  cuya ficha se abrió antes con servicio. Sin él, la ficha muestra el resumen y
  un aviso.
* El arte oficial offline solo existe para fichas abiertas con red; en el resto
  se muestra el sprite.
* La trivia exige al menos 4 Pokémon con imagen guardada (umbral bajo, elegido
  para que funcione temprano). Las batallas exigen al menos 2 Pokémon con
  detalle descargado.
* La búsqueda por texto usa `lower(name) LIKE '%texto%'`, que SQLite no puede
  resolver con `idx_pokemon_name`; con 1025 filas el recorrido completo es
  barato, pero no escala igual a catálogos grandes.
* Los nombres de los objetos en las condiciones de evolución salen en inglés,
  tal como los devuelve la API (por ejemplo "water stone"): no se traducen.
* La huella del resumen no incluye las columnas de forma (`species_id`,
  `is_default`, `form_name_es`, `form_name_en`): una edición a mano de esas
  columnas no la detecta el vigilante.
* El inspector principal es la consola SQL del Laboratorio. El respaldo
  probado (copiar la base con `run-as` y consultarla con `sqlite3` en la
  laptop) es de solo lectura.
* Para combatir con un Pokémon hace falta su detalle (movimientos) en la base.
  Sin servicio, el selector de equipo solo deja elegir los que ya lo tienen.
* Los mapas de regiones y los sprites de entrenador son arte de Nintendo y Game
  Freak, usado con fines académicos (ver créditos).

## 14. Código de terceros y uso de IA

Declaración que pide el §17.6 del enunciado.

* Inteligencia artificial: algunas partes del código, de las pruebas y de esta
  documentación se generaron con Claude Code
  (Anthropic) a partir de mis instrucciones. Revisé cada cambio, lo ejecuté con
  `flutter analyze`, `flutter test` y en el emulador, y respondo por todo el
  código del repositorio.
* Código generado por herramientas del proyecto: `lib/core/database/app_database.g.dart`
  (drift_dev con build_runner) y `lib/l10n/gen/` (gen-l10n de Flutter).
* Paquetes: las dependencias de `pubspec.yaml` (sección 4), cada una bajo su
  licencia.
* Fuentes Poppins, Tiny5, Noto Sans JP y Roboto Mono (SIL Open Font License):
  cada una trae su licencia en `assets/fonts/OFL-*.txt`.
* Íconos de la barra (`assets/icons`): pixel art dibujado para esta app; no son
  sprites de los juegos.
* Sprites, arte oficial, renders de HOME y gritos: PokéAPI (repositorios
  `PokeAPI/sprites` y `PokeAPI/cries`). Pokémon es marca de Nintendo, Game Freak
  y The Pokémon Company; este es un proyecto académico sin fines de lucro.
* Fondo de batalla: Pokémon Showdown (`play.pokemonshowdown.com/fx/bg-meadow.png`).
* Sprites de entrenador (`assets/trainers`: Rojo, Lucho, Liza y Maya): sprites
  de Quinta generación de Pokémon Showdown
  (`play.pokemonshowdown.com/sprites/trainers/`), sin cambios.
* Mapas de región (`assets/regions`): arte oficial de cada región tomado de
  Bulbagarden Archives (`archives.bulbagarden.net`), reducido a 1000 px de
  ancho y guardado como JPEG de calidad 82.
* Iconos de tipo: trazos convertidos de duiker101/pokemon-type-svg-icons.
* Inspiración visual: "Pokedex | Pokemon App" de Junior Saraiva (Behance).

El autor puede explicar cualquier parte del código entregado.

## 15. Documentación y evidencia

* `docs/arquitectura.md`: diagramas en Mermaid (ENT-06, ENT-07, ENT-08).
* `docs/adr/`: ADR-001 a ADR-007 (ENT-10).
* `docs/capturas/`: pantallas principales y el indicador en sus 4 estados
  (ENT-11).
* `docs/evidencia/calidad.md`: análisis, formato, pruebas y cobertura.
* `docs/evidencia/pruebas-aceptacion.md`: guion de las 16 pruebas de
  aceptación y los ensayos hechos.

### Indicador en sus cuatro estados

| En línea | Sincronizando | Sin conexión | Servicio no disponible |
|---|---|---|---|
| ![En línea](docs/capturas/catalogo-en-linea.png) | ![Sincronizando](docs/capturas/indicador-sincronizando.png) | ![Sin conexión](docs/capturas/indicador-sin-conexion.png) | ![Servicio no disponible](docs/capturas/indicador-servicio-no-disponible.png) |

### Pantallas principales

| Ficha | Favoritos | Regiones |
|---|---|---|
| ![Ficha de Charizard](docs/capturas/ficha.png) | ![Favoritos](docs/capturas/favoritos.png) | ![Regiones](docs/capturas/regiones.png) |

| Jugar | Perfil | Hoja de conexión |
|---|---|---|
| ![Jugar](docs/capturas/jugar.png) | ![Perfil](docs/capturas/perfil.png) | ![Hoja de conexión](docs/capturas/hoja-de-conexion.png) |
