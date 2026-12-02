import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/regions/domain/region_info.dart';
import 'package:pokedex/features/regions/presentation/region_map.dart';

void main() {
  test(
    'cada región tiene su mapa empaquetado, de 1000 px y menos de 400 KB',
    () async {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('- assets/regions/'));
      for (final region in regions) {
        final file = File(regionMapAsset(region));
        expect(file.existsSync(), isTrue, reason: region.name);
        expect(file.lengthSync(), lessThan(400 * 1024), reason: region.name);
        final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
        final image = (await codec.getNextFrame()).image;
        expect(image.width, 1000, reason: region.name);
        image.dispose();
      }
    },
  );
}
