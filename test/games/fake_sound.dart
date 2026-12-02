import 'dart:io';

import 'package:pokedex/core/audio/sound_effects.dart';

/// Anota lo que sonaría; las pruebas no tocan audio real.
class FakeSound implements SoundEffects {
  final played = <Sfx>[];
  final cries = <File>[];

  @override
  Future<void> play(Sfx sfx) async => played.add(sfx);

  @override
  Future<void> playCry(File file) async => cries.add(file);

  @override
  Future<void> dispose() async {}
}
