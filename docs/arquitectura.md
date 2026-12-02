# Arquitectura

Siete diagramas de la solución implementada en este repositorio: arquitectura
(ENT-06), modelo de datos (ENT-07), sincronización (ENT-08), las dos máquinas
de estado (indicador y sincronización), el arranque y la detección de datos
alterados. Cada nombre, número y flecha sale del código de `lib/`.

El código fuente de cada diagrama es un archivo Mermaid en `docs/diagramas/`
(`.mmd`), y la imagen es el SVG que se genera de él con el tema
`docs/diagramas/mermaid.json`. Si cambia el código, se edita el `.mmd` y se
vuelve a generar el SVG en el mismo commit:

```bash
cd docs/diagramas
for f in *.mmd; do npx -y @mermaid-js/mermaid-cli -c mermaid.json -i "$f" -o "${f%.mmd}.svg" -b white; done
```

| # | Diagrama | Requisito |
|---|---|---|
| 1 | [Arquitectura por capas](#1-arquitectura-por-capas) | ENT-06, RNF-MAN-01 |
| 2 | [Modelo de datos local](#2-modelo-de-datos-local) | ENT-07, PS-01 |
| 3 | [Flujo de sincronización](#3-flujo-de-sincronización) | ENT-08, PS-04 |
| 4 | [Máquina de estados del indicador](#4-máquina-de-estados-del-indicador) | Diagrama 3, IND-01 a IND-07 |
| 5 | [Máquina de estados de la sincronización](#5-máquina-de-estados-de-la-sincronización) | Diagrama 3, PS-10 |
| 6 | [Al abrir la app](#6-al-abrir-la-app) | OF-03 |
| 7 | [Datos alterados](#7-datos-alterados) | OF-19, OF-20, OF-21 |

## 1. Arquitectura por capas

![Arquitectura por capas: presentación, dominio, datos y servicios externos](diagramas/01-capas.svg)

Qué mirar: ninguna flecha sale del dominio hacia datos o presentación, y ninguna
pantalla apunta a una clase de `data/`. Las flechas punteadas son las
implementaciones de los contratos del dominio, que `app/di/providers.dart` crea
y expone. La excepción a la vista es `MediaCache` (`core/media`): la ficha, la
batalla y las regiones la usan para el arte y los gritos guardados en disco.
Fuente: [`diagramas/01-capas.mmd`](diagramas/01-capas.mmd).

## 2. Modelo de datos local

![Modelo entidad relación con las 17 tablas del esquema 3](diagramas/02-modelo-datos.svg)

Qué mirar: las relaciones son lógicas, porque `tables.dart` no declara
`FOREIGN KEY`. La integridad la dan las claves primarias compuestas y los upsert
dentro de transacciones. Las formas son filas de `pokemon` con `is_default = 0`
que apuntan a su especie por `species_id`. Los datos del usuario (`favorites`,
`trivia_scores`, `achievements`, `battle_records`, `app_settings`) viven en
tablas propias que la sincronización no toca. Fuente:
[`diagramas/02-modelo-datos.mmd`](diagramas/02-modelo-datos.mmd).

## 3. Flujo de sincronización

![Diagrama de secuencia de la sincronización, de la pantalla a PokéAPI](diagramas/03-sincronizacion.svg)

Qué mirar: los pasos 1 a 3 (la pantalla lee la base) ocurren antes de cualquier
red. Los datos que ve la pantalla salen siempre de la base; las otras flechas
hacia la pantalla solo avisan el estado (`SyncState` y el indicador), nunca
traen datos de la API. Solo se piden los ids que faltan, en lotes de 100, cada
lote en una transacción.
Fuente: [`diagramas/03-sincronizacion.mmd`](diagramas/03-sincronizacion.mmd).

## 4. Máquina de estados del indicador

![Máquina de estados del indicador con sus cuatro estados visibles](diagramas/04-indicador.svg)

Qué mirar: `composeIndicator` combina la disponibilidad del servicio con la
actividad de la sincronización. Sincronizando solo existe estando en línea.
Una pérdida de red se confirma durante 2 s antes de pintar Sin conexión
(IND-06). Fuente: [`diagramas/04-indicador.mmd`](diagramas/04-indicador.mmd).

## 5. Máquina de estados de la sincronización

![Máquina de estados de la sincronización: inactiva, sincronizando, completada y fallida](diagramas/05-estado-sincronizacion.svg)

Qué mirar: el Diagrama 3 del enunciado nombra Inactiva, Sincronizando,
Completada, Fallida y EsperandoReintento. En el código, `SyncActivity` tiene dos
valores (idle y syncing): Completada y Fallida son idle con `lastSyncedAt` o con
`lastError`, y EsperandoReintento ocurre dentro de `retryWithBackoff`, sin salir
de syncing. Fuente:
[`diagramas/05-estado-sincronizacion.mmd`](diagramas/05-estado-sincronizacion.mmd).

## 6. Al abrir la app

![Flujo de arranque: la pantalla y el segundo plano en paralelo](diagramas/06-arranque.svg)

Qué mirar: la pantalla y la red avanzan en paralelo. El catálogo se pinta con
lo que hay en la base aunque no haya red, y lo que llega de la API aparece
porque Drift avisa del cambio. Fuente: [`diagramas/06-arranque.mmd`](diagramas/06-arranque.mmd).

## 7. Datos alterados

![Detección y restauración de datos alterados en la base local](diagramas/07-integridad.svg)

Qué mirar: los cuatro momentos de OF-20, más el regreso a la app y el botón del
Laboratorio. Una fila alterada queda `stale` y se restaura con la versión de
PokéAPI. Las tablas del usuario nunca se sobrescriben. Fuente:
[`diagramas/07-integridad.mmd`](diagramas/07-integridad.mmd).
