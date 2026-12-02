import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../shared/l10n_x.dart';
import '../../domain/battle_engine.dart';
import 'battle_hp_box.dart';
import 'battle_sprite.dart';
import 'grass_platform.dart';

/// Posiciones del diseño (393 de ancho): lo de la izquierda se ancla a la izquierda
/// y lo de la derecha a la derecha, así en pantallas anchas el centro se abre.
class BattleScene extends StatelessWidget {
  const BattleScene({
    super.key,
    required this.player,
    required this.rival,
    this.playerHits = 0,
    this.rivalHits = 0,
    this.reduceMotion = false,
    this.playerHp,
    this.rivalHp,
  });

  final Battler player;
  final Battler rival;

  /// Al subir, el sprite tiembla.
  final int playerHits;
  final int rivalHits;
  final bool reduceMotion;

  /// Vida que se muestra mientras se cuenta el turno; sin ella, la real.
  final int? playerHp;
  final int? rivalHp;

  static const _designHeight = 540.0;

  /// El lienzo del diseño medía desde la pantalla; ahora la escena empieza bajo la
  /// cabecera, así que todo sube hasta dejar la caja del rival a 12 de su borde.
  static const dy = -91.0;

  /// Alto fijo de la escena; en horizontal se escala completa a lo que haya.
  static const height = _designHeight + dy;

  /// Ancho del diseño: más angosta, las cajas de PS chocan con los sprites.
  static const designWidth = 393.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final lang = context.languageCode;
    final playerName = player.detail.summary.localizedName(lang);
    final rivalName = rival.detail.summary.localizedName(lang);
    final shownPlayerHp = playerHp ?? player.hp;
    final shownRivalHp = rivalHp ?? rival.hp;

    return SizedBox(
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Arte de pixeles sin filtro; `cover` lo escala al alto y recorta los lados.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: height,
            child: Image.asset(
              'assets/battle/bg-meadow.png',
              fit: BoxFit.cover,
              filterQuality: FilterQuality.none,
              isAntiAlias: false,
              excludeFromSemantics: true,
            ),
          ),
          // 210 de alto hasta el color EXACTO del fondo (opaco, no un token translúcido).
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 210,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    t.bg.withValues(alpha: 0),
                    t.bg.withValues(alpha: 0.55),
                    t.bg.withValues(alpha: 0.93),
                    t.bg,
                  ],
                  stops: const [0, 0.5, 0.8, 1],
                ),
              ),
            ),
          ),
          const Positioned(
            right: 24,
            top: 249 + dy,
            child: GrassPlatform(width: 170, height: 42),
          ),
          const Positioned(
            left: 5,
            top: 445 + dy,
            child: GrassPlatform(width: 214, height: 50),
          ),
          Positioned(
            right: 32,
            top: 125 + dy,
            child: BattleSprite(
              pokemon: rival.detail.summary,
              back: false,
              width: 150,
              height: 140,
              hits: rivalHits,
              fainted: shownRivalHp <= 0,
              reduceMotion: reduceMotion,
            ),
          ),
          Positioned(
            left: 3,
            top: 272 + dy,
            child: BattleSprite(
              pokemon: player.detail.summary,
              back: true,
              width: 200,
              height: 200,
              hits: playerHits,
              fainted: shownPlayerHp <= 0,
              reduceMotion: reduceMotion,
            ),
          ),
          Positioned(
            left: Gaps.screen,
            top: 103 + dy,
            child: BattleHpBox(
              name: rivalName,
              level: rival.level,
              hp: shownRivalHp,
              maxHp: rival.maxHp,
              reduceMotion: reduceMotion,
            ),
          ),
          Positioned(
            right: 17,
            top: 383 + dy,
            child: BattleHpBox(
              name: playerName,
              level: player.level,
              hp: shownPlayerHp,
              maxHp: player.maxHp,
              showNumbers: true,
              reduceMotion: reduceMotion,
            ),
          ),
        ],
      ),
    );
  }
}
