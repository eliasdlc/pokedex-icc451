# Guion de las 16 pruebas de aceptación

El docente elige al azar cuáles se ejecutan en vivo (§13); no se aceptan videos.
Este archivo es el guion para ensayarlas, no la evidencia: la evidencia es la
demostración.

Qué llevar (§15.2): el teléfono con datos ya sincronizados, el mecanismo de
PA-08 (Ajustes, Laboratorio, "Simular caída de la API") y el inspector de base
de datos (la consola SQL del Laboratorio). PA-01, PA-09 y PA-15 necesitan una
app sin datos: van en el emulador de la laptop, no en el teléfono preparado.

Paquete: `edu.pucmm.icc451.pokedex`.

## Qué hacer en cada una

| PA | Dispositivo | Qué hacer en vivo | Qué debe ver el profe | Prueba automática relacionada |
|---|---|---|---|---|
| PA-01 Primera ejecución con Internet | Emulador, datos borrados | Abrir la app con red, pasar el onboarding y navegar mientras carga | La lista aparece desde el primer lote; el indicador dice Sincronizando y luego En línea | `sync_engine_test.dart`: "PA-01 primera ejecución" |
| PA-02 Consulta de Pokémon online | Teléfono, con red | Abrir la ficha de un Pokémon que nunca se abrió | En consola `graphql: Detail {id: N}`; la ficha se llena desde la base | `test/live`: consulta `Detail` real |
| PA-03 Consulta sin Internet | Teléfono, modo avión | Abrir catálogo y fichas ya vistas | Sin conexión, origen local y la última sincronización en la hoja del indicador | Solo en vivo |
| PA-04 Reinicio completo offline | Teléfono, modo avión | Cerrar la app desde Recientes y volver a abrir | Arranca sin errores con datos, favoritos y preferencias | `settings_test.dart` (las preferencias se guardan en la base) |
| PA-05 Búsqueda y filtrado sin conexión | Teléfono, modo avión | Buscar por nombre, filtrar por tipo y generación, cambiar el orden | Resultados desde la base local | `sync_engine_test.dart`: "PA-05 tras reiniciar sin conexión el catálogo parcial se sigue indicando" |
| PA-06 Favoritos sin conexión | Teléfono, modo avión | Agregar y quitar favoritos, reiniciar | Persisten en catálogo, ficha y Favoritos | `favorites_test.dart` |
| PA-07 Recuperación automática | Teléfono | Quitar el modo avión sin tocar la app | Sincronizando y luego En línea, solo | Solo en vivo (`connectivity_monitor_test.dart` cubre el corte breve, IND-06) |
| PA-08 Fallo de GraphQL con red | Teléfono, Wi-Fi activo | Laboratorio, "Simular caída de la API"; luego "Sincronizar ahora" | Servicio no disponible, nunca En línea; en consola `sync: reintento N tras ...` y `sync: se rinde tras los reintentos` | `sync_engine_test.dart`: "PA-08 caída de la API con red" y "PA-08 con red y sin API, Actualizar reintenta con backoff" |
| PA-09 Interrupción durante la sincronización | Emulador, datos borrados | Cerrar la app a mitad de la primera carga y volver a abrir | `sync_meta` antes y después en la consola SQL; nada parcial | Solo en vivo; diseño en ADR-007 (cada lote en una transacción) |
| PA-10 Imágenes offline tras reinicio | Teléfono, modo avión | Reiniciar y recorrer el catálogo | Las guardadas se ven; las demás, el respaldo sin errores | Solo en vivo; diseño en ADR-004 |
| PA-11 Trivia offline | Teléfono, modo avión | Jugar una ronda completa | Partida, ranking y logros guardados | `trivia_engine_test.dart`: "con 3 Pokémon con imagen local no se puede jugar"; `unlock_test.dart` |
| PA-12 Indicador en sus cuatro estados | Teléfono | Provocar los 4 estados en dos pantallas | En línea, Sincronizando, Sin conexión y Servicio no disponible | `indicator_test.dart`: "nunca sincronizando sin servicio" |
| PA-13 Sin duplicados | Teléfono, con red | Contar filas en la consola SQL, sincronizar tres veces, volver a contar | El mismo conteo | `sync_engine_test.dart`: "PA-13 sincronizar tres veces no duplica registros ni repite descargas" |
| PA-14 Navegación durante la sincronización | Cualquiera, sincronización larga en curso | Hacer scroll, abrir fichas y cambiar de pestaña | Sin bloqueos | Diseño: SQLite en un isolate de fondo y lista perezosa (ADR-001) |
| PA-15 Estados vacíos | Emulador, datos borrados, sin red | Abrir catálogo, favoritos y trivia | Estado vacío con una acción sugerida | `catalog_test.dart`: "sin datos y sin conexión: dos acciones y controles apagados"; `favorites_test.dart` |
| PA-16 Restauración de datos alterados | Teléfono, red y API | `UPDATE pokemon SET name_es = 'Prueba' WHERE id = 25` en la consola SQL | Se ve el cambio y, al rato, PokéAPI lo restaura solo | `sync_engine_test.dart`: "PA-16 modificación en caliente" |

## Comandos de apoyo desde la laptop

```bash
adb devices
adb shell pm clear edu.pucmm.icc451.pokedex          # como recién instalada
adb shell cmd connectivity airplane-mode enable
adb shell cmd connectivity airplane-mode disable
adb shell am force-stop edu.pucmm.icc451.pokedex     # reinicio completo
adb logcat -s flutter | grep -E 'graphql:|sync:|conectividad:|integridad:'
```

Con el teléfono y el emulador conectados a la vez, agrega `-s <serial>` después
de `adb`.

## Ensayos

| Fecha | Dispositivo | PA | Resultado | Qué se vio |
|---|---|---|---|---|
| 2026-12-02 | Emulador Pixel 7, API 35, APK release | PA-01 | Pasa | La lista se usa desde el primer lote; "Sincronizando, 100 de 1025" y luego "En línea, 1025 de 1025" |
| 2026-12-02 | Emulador Pixel 7, API 35, APK release | PA-02 | Pasa | Al abrir Charizard, en consola `graphql: Detail {id: 6}` |
| 2026-12-02 | Emulador Pixel 7, API 35, APK release | PA-13 | Pasa | `SELECT COUNT(*) FROM pokemon` da 1028 (1025 más 3 formas de Charizard) antes y después de 3 veces "Sincronizar ahora" |
| 2026-12-02 | Emulador Pixel 7, API 35, APK release | PA-08 | Pasa | Con Wi-Fi y el simulador activo: "Servicio no disponible"; en consola `sync: reintento 1/2/3 tras Caída de la API simulada (Laboratorio)` y `sync: se rinde tras los reintentos` |
| 2026-12-02 | Emulador Pixel 7, API 35, APK release | PA-03 | Pasa | Modo avión: "Sin conexión"; la hoja dice "Origen: solo datos del dispositivo", "Última sincronización: hace un momento", "1025 de 1025" |
| 2026-12-02 | Emulador Pixel 7, API 35, APK release | PA-07 | Pasa | Al quitar el modo avión, sin tocar la app, vuelve a En línea en segundos; en consola `graphql: Health {}` y `CatalogIds {}` |
| 2026-12-02 | Emulador Pixel 7, API 35, APK release | PA-12 | Pasa | Los 4 estados capturados en `docs/capturas/` |

Falta ensayar en el teléfono: PA-04, 05, 06, 09, 10, 11, 14, 15 y 16.
