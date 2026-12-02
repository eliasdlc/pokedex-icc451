# ADR-005: Simulador de caída de la API y Laboratorio con consola SQL para la demostración

* Estado: aceptada
* Fecha: 2026-11-15
* Decisores: Elías De La Cruz Jiménez

## Contexto

El enunciado (§13) exige un mecanismo documentado para simular la caída de la
API con red disponible (PA-08) y un inspector de base de datos accesible
durante la demostración (PA-13 cuenta registros por entidad; PA-16 altera un
dato del catálogo y la app debe restaurarlo desde PokéAPI). Todo se demuestra
en vivo, en un aula, y conviene que funcione sin computadora conectada al
teléfono.

## Decisión

* `ApiFailureSimulator` (un `ValueNotifier<bool>`): cuando está activo, la
  fuente remota lanza `ServiceUnavailableFailure` y la sonda falla, como un 503.
  Se activa con `--dart-define=SIMULATE_API_DOWN=true` o en caliente desde la
  pantalla Laboratorio (Ajustes). Al cambiar, el monitor vuelve a sondear al
  instante.
* Laboratorio (`lib/features/settings/presentation/lab_screen.dart`):
  interruptor de caída, "Sincronizar ahora", "Verificar integridad ahora",
  consola SQL y la lista de `sync_meta` con su estado.
* La consola va detrás de un contrato del dominio: `DebugConsole` y
  `SyncRecord` en `lib/features/settings/domain/debug_console.dart`. La
  implementación es `DriftDebugConsole`, en
  `lib/features/settings/data/drift_debug_console.dart`: SELECT muestra hasta
  20 filas; UPDATE, DELETE e INSERT notifican a Drift las tablas `pokemon`,
  `pokemon_types`, `favorites` y `sync_meta`. La pantalla la recibe por
  `debugConsoleProvider` y no sabe que hay Drift.
* Después de un UPDATE o DELETE, la pantalla llama a `restartIntegrityTimer()`
  del `SyncService`: el vigilante vuelve a contar sus 20 s, así el dato
  alterado se ve antes de que se restaure.

## Alternativas consideradas

* Endpoint configurable (apuntar a una URL inexistente): demuestra un fallo de
  red, pero obliga a recompilar o a una pantalla para escribir URL, y el error
  es de DNS (parece "sin conexión") en lugar de "servicio no disponible".
* Proxy (por ejemplo mitmproxy o Charles) que corte las respuestas: realista,
  pero exige computadora, certificados y red controlada durante la defensa.
* Editar la base con `adb shell` y `sqlite3`: requiere build debuggable,
  `run-as`, un binario `sqlite3` en el dispositivo y deja a Drift sin enterarse
  del cambio.
* Database Inspector de Android Studio: se engancha al SQLite del framework
  de Android y Drift usa su propia biblioteca sqlite3 nativa, así que lo más
  probable es que no vea la base (no probado). El respaldo probado es copiar
  la base con `run-as` y consultarla con `sqlite3` en la laptop, de solo
  lectura.

## Consideraciones

* El simulador actúa en la frontera (fuente remota y sonda): el resto de la app
  sigue el mismo camino que con una caída real.
* La consola SQL es de depuración: ejecuta SQL arbitrario. Es aceptable en una
  app académica de demostración y se documenta como limitación.
* Ser una herramienta de depuración no la exime de la regla de dependencia: si
  la pantalla tocara `AppDatabase` directamente, la presentación dependería de
  la persistencia. El contrato `DebugConsole` mantiene la pantalla en la capa de
  presentación y deja a Drift en la de datos.

## Consecuencias

* Positivas: PA-08, PA-13 y PA-16 se demuestran en segundos, en el teléfono,
  sin cables, y la detección es inmediata; la prueba en vivo `con
  la caída simulada falla como servicio no disponible` cubre el simulador.
* Negativas: una versión publicada debería ocultar el Laboratorio (por ejemplo
  con `kDebugMode` o un `--dart-define`); hoy está visible en Ajustes.