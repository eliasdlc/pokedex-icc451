# Calidad, 2026-12-02

Flutter 3.47.9, Dart 3.13.7, en la laptop (Linux), sobre `main` más esta
rama.

| Puerta | Comando | Resultado |
|---|---|---|
| Análisis (RNF-CAL-01) | `flutter analyze` | `No issues found!` |
| Formato (RNF-CAL-02) | `dart format --output=none --set-exit-if-changed lib test` | `Formatted 166 files (0 changed)` |
| Pruebas | `flutter test --exclude-tags live --coverage` | `+255: All tests passed!` |
| Regla de capas | `test/architecture/layers_test.dart` | 2 de 2 en verde |

Las 7 pruebas de `test/live` usan PokéAPI real y se corren aparte:
`flutter test --tags live --run-skipped test/live`.

## Cobertura de líneas

Calculada desde `coverage/lcov.info`, sumando líneas por carpeta:

```
Todo lib/          : 7658/12477 lineas = 61.4 %
Sin codigo generado: 6000/7014 lineas = 85.5 %
Capa de datos      : 888/1169 lineas = 76.0 %
Capa de dominio    : 264/281 lineas = 94.0 %
Presentacion       : 4711/5260 lineas = 89.6 %
core/              : 137/304 lineas = 45.1 %
```

"Sin código generado" excluye `app_database.g.dart` y `lib/l10n/gen/`, que
escriben drift_dev y gen-l10n. Lo menos cubierto es `core/` (monitor de
conectividad real, caché de medios, simulador): son fronteras con la red y el
sistema de archivos, que las pruebas sustituyen por dobles.
