# Arquitectura

Diagramas de la solución implementada en este repositorio (ENT-06, ENT-07 y ENT-08). GitHub los dibuja a partir del código Mermaid.

## 1. Arquitectura por capas

```mermaid
flowchart TB
  subgraph P["Presentación (Flutter + Riverpod)"]
    direction TB
    APP["shared/widgets<br/>PokedexHeader (luces y LCD), connection_sheet"]
    DI["app/di/providers.dart<br/>raíz de composición"]
    CAT["pokedex/presentation/catalog<br/>catalog_screen, catalog_controller, filter_sheet"]
    DET["pokedex/presentation/detail<br/>detail_screen, detail_providers, share_card"]
    FAV["pokedex/presentation/favorites<br/>favorites_screen"]
    GAMES["games/presentation<br/>play, trivia, battle, games_providers"]
    SET["settings/presentation<br/>settings_screen, lab_screen"]
    PROF["profile/presentation<br/>profile_screen, trainer_card, achievement_tile"]
    REG["regions/presentation<br/>regions_screen, region_screen"]
  end
  subgraph D["Dominio (Dart puro)"]
    direction TB
    ENT["pokedex/domain/entities<br/>PokemonSummary, PokemonDetail, PokeType, CatalogQuery"]
    CONTR["pokedex/domain/repositories<br/>PokedexRepository (typeEfficacy), SyncService"]
    UC["pokedex/domain/usecases<br/>ToggleFavorite, computeMatchups"]
    GDOM["games/domain<br/>TriviaEngine, BattleEngine, Achievement"]
    GCONTR["games/domain/gamification_repository.dart<br/>GamificationRepository, TriviaScore, BattleStats"]
    SDOM["settings/domain/debug_console.dart<br/>DebugConsole, SyncRecord"]
    PDOM["profile/domain y regions/domain<br/>TrainerProfile, RegionInfo"]
    CS["core/connectivity/connectivity_state.dart<br/>ConnectivityService, composeIndicator"]
    FAIL["core/error/failures.dart<br/>Failure sellada"]
  end
  subgraph DA["Datos"]
    direction TB
    REPO["data/repositories<br/>PokedexRepositoryImpl"]
    SYNC["data/sync/sync_engine.dart<br/>SyncEngine"]
    LOCAL["data/local<br/>PokedexLocalDataSource"]
    REMOTE["data/remote<br/>GraphQLPokeApiRemoteDataSource, dtos, queries"]
    MAP["data/mappers<br/>entity_mappers, record_hashes"]
    IMG["data/images/image_store.dart<br/>FileImageStore"]
    GREPO["games/data/drift_gamification_repository.dart<br/>DriftGamificationRepository"]
    SDATA["settings/data/drift_debug_console.dart<br/>DriftDebugConsole"]
    MON["core/network<br/>ConnectivityMonitor, retry, ApiFailureSimulator"]
    DB["core/database<br/>AppDatabase Drift, tables.dart"]
  end
  subgraph EXT["Fuera de la app"]
    API[("PokéAPI GraphQL v1beta2")]
    SQL[("SQLite pokedex.sqlite")]
    FS[("Archivos images/sprite, images/artwork")]
  end
  CAT --> CONTR
  DET --> CONTR
  FAV --> CONTR
  GAMES --> GDOM
  GAMES --> GCONTR
  GAMES --> CONTR
  SET --> SDOM
  SET --> CONTR
  PROF --> PDOM
  PROF --> GCONTR
  REG --> PDOM
  REG --> CONTR
  APP --> CS
  DI --> REPO
  DI --> SYNC
  DI --> MON
  DI --> GREPO
  DI --> SDATA
  REPO -. implementa .-> CONTR
  SYNC -. implementa .-> CONTR
  MON -. implementa .-> CS
  GREPO -. implementa .-> GCONTR
  SDATA -. implementa .-> SDOM
  REPO --> LOCAL
  REPO --> MAP
  REPO --> ENT
  SYNC --> LOCAL
  SYNC --> REMOTE
  SYNC --> IMG
  SYNC --> CS
  SYNC --> FAIL
  REMOTE --> FAIL
  LOCAL --> DB
  GREPO --> DB
  SDATA --> DB
  DB --> SQL
  REMOTE --> API
  MON --> API
  IMG --> FS
  UC --> CONTR
```

## 2. Modelo de datos local

```mermaid
erDiagram
  POKEMON {
    int id PK
    text name
    text name_es
    text name_en
    text name_ja
    int species_id
    bool is_default
    text form_name_es
    text form_name_en
    int generation_id
    int evolution_chain_id
    int hp
    int attack
    int defense
    int special_attack
    int special_defense
    int speed
    int stat_total
    text sprite_url
    text artwork_url
    text shiny_artwork_url
    text sprite_file
    text artwork_file
    bool has_detail
    int height
    int weight
    text flavor_es
    text flavor_en
    text egg_groups
    int capture_rate
    bool is_legendary
    bool is_mythical
  }
  POKE_TYPES {
    int id PK
    text name
    text name_es
    text name_en
  }
  POKEMON_TYPES {
    int pokemon_id PK
    int slot PK
    int type_id
  }
  TYPE_EFFICACY {
    int attack_type_id PK
    int target_type_id PK
    int factor
  }
  GENERATIONS {
    int id PK
    text name
    text region_name
  }
  VERSION_GROUPS {
    int id PK
    text name
    int generation_id
    int sort_order
  }
  ABILITIES {
    int id PK
    text name
    text name_es
    text name_en
    text effect_es
    text effect_en
  }
  POKEMON_ABILITIES {
    int pokemon_id PK
    int ability_id PK
    bool is_hidden
  }
  MOVES {
    int id PK
    text name
    int power
    int accuracy
    int pp
    int type_id
    int damage_class_id
  }
  POKEMON_MOVES {
    int pokemon_id PK
    int move_id PK
    int version_group_id PK
    int method_id PK
    int level PK
  }
  EVOLUTIONS {
    int species_id PK
    int chain_id
    int from_species_id
    text name
    text trigger
    int min_level
    text item
    int min_happiness
    text time_of_day
  }
  FAVORITES {
    int pokemon_id PK
    datetime added_at
  }
  TRIVIA_SCORES {
    int id PK
    int score
    int correct
    int total
    int best_streak
    int duration_ms
    datetime played_at
  }
  ACHIEVEMENTS {
    text id PK
    datetime unlocked_at
  }
  BATTLE_RECORDS {
    int id PK
    int player_id
    int rival_id
    bool won
    int turns
    datetime played_at
  }
  SYNC_META {
    text resource PK
    datetime last_synced_at
    text content_hash
    text status
    int attempts
    text last_error
  }
  APP_SETTINGS {
    text key PK
    text value
  }
  GENERATIONS ||--o{ POKEMON : "generation_id"
  POKEMON ||--o{ POKEMON : "species_id: formas (is_default = 0)"
  POKEMON ||--|{ POKEMON_TYPES : "1 o 2 tipos"
  POKE_TYPES ||--o{ POKEMON_TYPES : "type_id"
  POKE_TYPES ||--o{ TYPE_EFFICACY : "atacante y defensor"
  POKEMON ||--o{ POKEMON_ABILITIES : "pokemon_id"
  ABILITIES ||--o{ POKEMON_ABILITIES : "ability_id"
  POKEMON ||--o{ POKEMON_MOVES : "pokemon_id"
  MOVES ||--o{ POKEMON_MOVES : "move_id"
  VERSION_GROUPS ||--o{ POKEMON_MOVES : "version_group_id"
  GENERATIONS ||--o{ VERSION_GROUPS : "generation_id"
  POKE_TYPES ||--o{ MOVES : "type_id"
  POKEMON }o--o{ EVOLUTIONS : "evolution_chain_id = chain_id"
  POKEMON ||--o| FAVORITES : "dato del usuario"
  POKEMON ||--o{ BATTLE_RECORDS : "player_id, rival_id"
  POKEMON ||--o{ SYNC_META : "pokemon:id y detail:id"
```

## 3. Flujo de sincronización

```mermaid
sequenceDiagram
  autonumber
  participant UI as CatalogScreen
  participant ST as catalogItemsProvider
  participant RE as PokedexRepositoryImpl
  participant DB as Drift (SQLite)
  participant SE as SyncEngine
  participant CM as ConnectivityMonitor
  participant API as PokéAPI GraphQL
  participant IMG as Imágenes (raw.githubusercontent.com)
  UI->>ST: ref.watch
  ST->>RE: watchCatalog(query, limit 60)
  RE->>DB: SELECT ... WHERE is_default = 1 LIMIT 60 (watch)
  DB-->>UI: filas locales (o lista vacía)
  CM->>API: query Health (timeout 5 s)
  API-->>CM: ok
  CM-->>SE: watch() emite online
  SE->>SE: _once('refresh') y checkIntegrity() (OF-20, al recuperar la conectividad)
  SE-->>UI: SyncState syncing (indicador)
  opt datos estáticos con más de 7 días o borrados por la migración
    SE->>API: StaticData con versiongroup (timeout 12 s, hasta 4 intentos, esperas 0.5, 1 y 2 s)
    SE->>DB: upsertStatic en transacción
  end
  SE->>API: CatalogIds (1025 ids, is_default = true)
  SE->>DB: localIds()
  loop faltantes en lotes de 100
    SE->>API: CatalogByIds(_in: lote)
    API-->>SE: DTO validados (descarta incompletos)
    SE->>DB: upsertSummaries en transacción (hash sha1 por fila)
    DB-->>RE: Drift notifica tablas cambiadas
    RE-->>UI: nueva lista desde la base
  end
  SE->>DB: resourcesNeedingRefresh (stale, error o TTL vencido)
  opt hay vencidos o alterados
    SE->>API: CatalogByIds y Detail
    SE->>DB: reescribe solo si el hash cambió
  end
  SE->>DB: touchCatalog (sync_meta catalog)
  SE-->>UI: SyncState idle, lastSyncedAt
  SE-)IMG: sprites por HTTP en segundo plano (4 en paralelo)
  IMG--)SE: PNG guardados como archivo, ruta a la base
  alt la API falla con red
    API--xSE: 5xx, timeout o 429 (sync: reintento N tras ...)
    SE->>CM: reportServiceFailure()
    SE->>DB: recordFailure(catalog)
    CM-->>UI: servicio no disponible, sondeo cada 15 s
  end
```

## 4. Máquina de estados del indicador

```mermaid
stateDiagram-v2
  direction LR
  state "Comprobando (se pinta Sin conexión)" as Checking
  state "En línea" as Online
  state "Sincronizando" as Syncing
  state "Sin conexión" as Offline
  state "Servicio no disponible" as Unavailable
  [*] --> Checking: arranque
  Checking --> Online: hay red y la sonda responde en 5 s
  Checking --> Offline: ninguna red
  Checking --> Unavailable: red pero la sonda falla o tarda
  Online --> Syncing: refresh() emite syncing
  Syncing --> Online: refresh() termina, idle
  Syncing --> Unavailable: fallo transitorio, reportServiceFailure
  Syncing --> Offline: se pierde la red
  Online --> Offline: connectivity_plus sin red
  Online --> Unavailable: simulador activo o sonda falla
  Offline --> Online: vuelve la red y la sonda responde
  Offline --> Unavailable: vuelve la red, la API no
  Unavailable --> Online: sonda cada 15 s, cambio de red o Reintentar
  Unavailable --> Offline: se pierde la red
```
