import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/l10n_x.dart';
import '../domain/region_info.dart';

/// Mapa oficial empaquetado con la app: se ve igual sin red.
String regionMapAsset(RegionInfo region) =>
    'assets/regions/${region.name.toLowerCase()}.jpg';

/// Cabecera de la región: el mapa recortado a 16:10; tocarlo lo abre entero.
class RegionMapHeader extends StatelessWidget {
  const RegionMapHeader({super.key, required this.region});

  final RegionInfo region;

  static const aspectRatio = 16 / 10;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final label = context.l10n.regionMapOpen(region.name);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: t.sf2,
        borderRadius: BorderRadius.circular(Radii.surface),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => RegionMapViewer.open(context, region),
          child: AspectRatio(
            aspectRatio: aspectRatio,
            child: LayoutBuilder(
              builder: (context, box) => Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: _heroTag(region),
                    child: Image.asset(
                      regionMapAsset(region),
                      fit: BoxFit.cover,
                      // Se decodifica al tamaño de la cabecera, no a los 1000 px del archivo.
                      cacheWidth:
                          (box.maxWidth *
                                  MediaQuery.devicePixelRatioOf(context))
                              .round(),
                      excludeFromSemantics: true,
                    ),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        shape: BoxShape.circle,
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(
                          Icons.open_in_full_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Object _heroTag(RegionInfo region) => 'region-map-${region.generationId}';

/// El mapa entero sobre negro, con pellizco para acercar y arrastrar.
class RegionMapViewer extends StatelessWidget {
  const RegionMapViewer({super.key, required this.region});

  final RegionInfo region;

  static Future<void> open(BuildContext context, RegionInfo region) =>
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => RegionMapViewer(region: region),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: Colors.black,
      // Con todos los hijos posicionados, la pila toma la pantalla entera y no
      // el tamaño de la tecla de cerrar.
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: InteractiveViewer(
              maxScale: 6,
              child: Hero(
                tag: _heroTag(region),
                child: Image.asset(
                  regionMapAsset(region),
                  fit: BoxFit.contain,
                  semanticLabel: l10n.regionMapLabel(region.name),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton.filled(
                  tooltip: l10n.regionMapClose,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black.withValues(alpha: 0.55),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.square(48),
                  ),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
