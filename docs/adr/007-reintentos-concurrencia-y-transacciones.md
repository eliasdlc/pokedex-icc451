# ADR-007: Reintentos con backoff, un trabajo por llave y escrituras transaccionales por lote

* Estado: aceptada
* Fecha: 2026-10-30
* Decisores: Elías De La Cruz Jiménez

## Contexto

La sincronización corre en segundo plano sobre una red móvil que se cae, se
pone lenta o devuelve 429 o 5xx. El enunciado exige timeout explícito
(RNF-RES-01), reintentos con backoff exponencial y límite (RNF-RES-02),
prevenir sincronizaciones concurrentes duplicadas sobre el mismo recurso
(RNF-RES-03) y escrituras transaccionales que no dejen datos parciales
visibles (RNF-RES-04). La rúbrica pide, para el nivel Excelente de offline
first, que estos tres mecanismos estén demostrados y documentados en ADR.

## Decisión

1. Timeout de 12 s por consulta y 5 s para la sonda de salud
   (`AppConfig.requestTimeout`, `AppConfig.healthProbeTimeout`).
2. `retryWithBackoff` (`lib/core/network/retry.dart`): hasta 4 intentos;
   entre ellos espera 0.5, 1 y 2 s, cada una multiplicada por un jitter entre
   0.8 y 1.2; con 429 la espera se duplica. Solo se reintentan fallos
   transitorios (sin conexión, servicio no disponible, 429); un error GraphQL
   de consulta inválida no. Cada reintento se registra en consola
   (`sync: reintento N tras <motivo>`) y también la rendición
   (`sync: se rinde tras los reintentos: <motivo>`). Con red y sin API,
   solo un pedido manual lo intenta; los automáticos esperan al monitor.
3. Un trabajo por llave: `_once(key, job)` guarda el `Future` en curso en
   `_inFlight`; una segunda llamada con la misma llave (`refresh`,
   `detail:<id>`, `sprites`) recibe el mismo `Future`. El monitor hace lo
   mismo con sus sondas.
4. Cada lote de 100 resúmenes y cada detalle (con sus formas, tipos,
   habilidades, movimientos y evoluciones) se escribe dentro de
   `db.transaction`. La base corre en modo WAL: las pantallas leen mientras el
   motor escribe.

## Alternativas consideradas

* Reintento a intervalo fijo: muchos clientes reintentan al mismo tiempo y una
  API saturada no se recupera.
* Reintentos sin límite: una consulta que siempre falla bloquea la cola para
  siempre y gasta batería.
* Un paquete de reintentos o de exclusión mutua: resolvería lo mismo con una
  dependencia más que justificar; la función propia cabe en 30 líneas y se
  prueba con un `sleep` falso.
* Una sola transacción para todo el catálogo: una interrupción al final
  desharía 1025 filas y la interfaz no vería nada hasta el último lote.

## Consideraciones

* Peor caso de una consulta que siempre agota el tiempo: 4 x 12 s + 3.5 s de
  esperas, unos 51.5 s (cálculo, sin jitter).
* La prueba `reintenta fallos transitorios con espera exponencial y se rinde`
  verifica 4 intentos y 3 esperas; `dos refresh simultáneos comparten el mismo
  trabajo` verifica la concurrencia; `PA-13 sincronizar tres veces no duplica
  registros ni repite descargas`, la idempotencia.
* El callback de `whenComplete` es un bloque: `() => _inFlight.remove(key)`
  devolvería el propio `Future` y se quedaría esperándose para siempre.

## Consecuencias

* Positivas: una caída breve se absorbe sin que el usuario la note; tres toques
  a "Sincronizar ahora" no lanzan tres descargas; una interrupción deja la base
  en el último lote completo y el delta sigue desde ahí.
* Negativas: con la API caída, una sincronización en curso o un pedido manual
  tarda unos 3.5 s en rendirse (las tres esperas); el trabajo compartido devuelve el resultado
  del primero aunque el segundo pidiera "manual".