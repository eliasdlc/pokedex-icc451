import 'dart:io';

import 'package:audioplayers/audioplayers.dart';

/// Efectos cortos del juego; [asset] es el nombre del archivo en assets/sounds.
enum Sfx {
  tap('tap'),
  correct('correct'),
  wrong('wrong'),
  tick('tick'),
  streak('streak'),
  reveal('reveal'),
  hit('hit'),
  hitSuper('hit_super'),
  hitWeak('hit_weak'),
  faint('faint'),
  heal('heal'),
  item('item'),
  victory('victory'),
  defeat('defeat'),
  levelUp('level_up'),
  medal('medal');

  const Sfx(this.asset);
  final String asset;
}

/// Las pruebas de widget ponen un doble de esta interfaz y no tocan audio real.
abstract interface class SoundEffects {
  /// Nunca lanza: un sonido que no suena no debe romper el juego.
  Future<void> play(Sfx sfx);

  /// Grito de un archivo ya descargado; con los efectos apagados no suena.
  Future<void> playCry(File file);

  Future<void> dispose();
}

class AudioplayersSoundEffects implements SoundEffects {
  AudioplayersSoundEffects({required bool Function() enabled})
    : _enabled = enabled;

  /// Un pool pequeño: dos efectos seguidos suenan a la vez en vez de cortarse.
  static const _poolSize = 4;

  final bool Function() _enabled;
  final _pool = <AudioPlayer>[];
  AudioPlayer? _cryPlayer;
  var _next = 0;

  /// Se crean al primer uso: abrir la app no inicia el motor de audio.
  AudioPlayer _nextPlayer() {
    if (_pool.length < _poolSize) {
      final player = _create();
      _pool.add(player);
      return player;
    }
    return _pool[_next++ % _poolSize];
  }

  /// Mezclar con otras apps: un efecto no debe pausar la música del usuario.
  AudioPlayer _create() {
    final player = AudioPlayer();
    player
        .setAudioContext(
          AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
              .build(),
        )
        .ignore();
    return player;
  }

  @override
  Future<void> play(Sfx sfx) async {
    if (!_enabled()) return;
    try {
      await _nextPlayer().play(AssetSource('sounds/${sfx.asset}.wav'));
    } on Object {
      // Sin salida de audio o sin plugin: silencio, no error.
    }
  }

  @override
  Future<void> playCry(File file) async {
    if (!_enabled()) return;
    try {
      final player = _cryPlayer ??= _create();
      await player.stop();
      await player.play(DeviceFileSource(file.path));
    } on Object {
      // Sin códec .ogg (iOS) o sin salida de audio: silencio, no error.
    }
  }

  @override
  Future<void> dispose() async {
    for (final player in [..._pool, ?_cryPlayer]) {
      try {
        await player.dispose();
      } on Object {
        // Ya estaba liberado.
      }
    }
    _pool.clear();
    _cryPlayer = null;
  }
}
