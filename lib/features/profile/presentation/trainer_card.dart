import 'package:flutter/material.dart';

import '../../../shared/l10n_x.dart';
import '../domain/trainer_profile.dart';
import 'pixel_art.dart';
import 'trainer_card_art.dart';
import 'trainer_sprites.dart';

/// Objeto del juego: colores fijos y 360x216 sin escalar; solo se reduce con `FittedBox` si no cabe.
class TrainerCard extends StatelessWidget {
  const TrainerCard({super.key, required this.profile});

  final TrainerProfile profile;

  static const width = 360.0;
  static const height = 216.0;

  // Paleta fija: no cambia con el tema.
  static const _border = Color(0xFF233A73);
  static const _body = Color(0xFF5C8CE8);
  static const _stripes = Color(0xFF6E9BF0);
  static const _header = Color(0xFF2F57B8);
  static const _headerLine = Color(0xFF9DBDF6);
  static const _headerShadow = Color(0xFF1B2D5E);
  static const _dataFrame = Color(0xFF8C9AC0);
  static const _paper = Color(0xFFF8F8F8);
  static const _ink = Color(0xFF404048);
  static const _inkShadow = Color(0xFFD0D0C8);
  static const _dots = Color(0xFFC8CEDC);
  static const _sky = Color(0xFFB8D0F8);
  static const _ground = Color(0xFF98B8F0);
  static const _groundLine = Color(0xFF7FA2E6);
  static const _medalsBar = Color(0xFF233A73);
  static const _medalsText = Color(0xFF9DBDF6);
  static const _medalsShadow = Color(0xFF14224A);
  static const _emptyMedal = Color(0xFF2F4A8C);
  static const _emptyMedalRing = Color(0xFF4A66A8);

  static TextStyle _style(double size, Color color, Color shadow) => TextStyle(
    fontFamily: 'Tiny5',
    fontSize: size,
    height: 1,
    color: color,
    shadows: [Shadow(color: shadow, offset: const Offset(2, 2))],
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = profile.name ?? l10n.perfilTrainerDefaultName;
    final best = profile.bestTrivia?.toString() ?? '-';
    final rows = [
      (l10n.perfilCardName, name),
      (l10n.perfilCardPokedex, '${profile.pokedexSaved}'),
      (l10n.perfilCardTrivia, best),
      (l10n.perfilCardWins, '${profile.battlesWon}'),
      (
        l10n.perfilCardAchievements,
        '${profile.medalsEarned}/${profile.medals.length}',
      ),
    ];
    return Semantics(
      container: true,
      label: l10n.perfilCardSemantics(
        name,
        profile.pokedexSaved,
        profile.medalsEarned,
        profile.medals.length,
      ),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            children: [
              const Positioned.fill(child: SteppedBox(color: _border)),
              Positioned(
                left: 6,
                top: 6,
                width: 348,
                height: 204,
                child: ClipRect(
                  child: Stack(
                    children: [
                      const Positioned.fill(child: ColoredBox(color: _body)),
                      const Positioned(
                        left: 0,
                        top: 0,
                        width: 348,
                        height: 201,
                        child: CustomPaint(painter: _StripesPainter()),
                      ),
                      _headerBand(l10n.perfilCardTitle),
                      _dataPanel(rows),
                      _portrait(),
                      _medals(l10n.perfilCardMedals),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerBand(String title) => Positioned(
    left: 0,
    top: 0,
    width: 348,
    height: 36,
    child: Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: _header)),
        const Positioned(
          left: 0,
          top: 33,
          width: 348,
          height: 3,
          child: ColoredBox(color: _headerLine),
        ),
        Positioned(
          left: 12,
          top: 9,
          child: Text(title, style: _style(17, Colors.white, _headerShadow)),
        ),
      ],
    ),
  );

  Widget _dataPanel(List<(String, String)> rows) {
    const rowTops = [6.0, 26.0, 47.0, 67.0, 88.0];
    const dotTops = [22.0, 43.0, 63.0, 84.0];
    return Positioned(
      left: 9,
      top: 45,
      width: 216,
      height: 114,
      child: Stack(
        children: [
          const Positioned.fill(child: SteppedBox(color: _dataFrame)),
          Positioned(
            left: 3,
            top: 3,
            width: 210,
            height: 108,
            child: ClipRect(
              child: Stack(
                children: [
                  const Positioned.fill(child: ColoredBox(color: _paper)),
                  for (final top in dotTops)
                    Positioned(
                      left: 9,
                      top: top,
                      width: 192,
                      height: 3,
                      child: const CustomPaint(painter: _DotsPainter()),
                    ),
                  for (final (i, (label, value)) in rows.indexed)
                    Positioned(
                      left: 9,
                      top: rowTops[i],
                      width: 192,
                      child: Row(
                        children: [
                          Text(label, style: _style(16, _ink, _inkShadow)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              value.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: _style(16, _ink, _inkShadow),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Rect get _box => trainerVisibleBox(profile.character);

  Widget _portrait() => Positioned(
    left: 234,
    top: 45,
    width: 105,
    height: 114,
    child: Stack(
      children: [
        const Positioned.fill(child: SteppedBox(color: _border)),
        Positioned(
          left: 3,
          top: 3,
          width: 99,
          height: 108,
          child: ClipRect(
            child: Stack(
              children: [
                const Positioned.fill(child: ColoredBox(color: _sky)),
                const Positioned(
                  left: 0,
                  top: 78,
                  width: 99,
                  height: 30,
                  child: ColoredBox(color: _ground),
                ),
                const Positioned(
                  left: 0,
                  top: 78,
                  width: 99,
                  height: 3,
                  child: ColoredBox(color: _groundLine),
                ),
                // A escala 1 el pixel del sprite queda entero; los pies pisan el suelo.
                Positioned(
                  left: 49.5 - _box.center.dx,
                  top: 86 - _box.bottom,
                  width: trainerSpriteSide,
                  height: trainerSpriteSide,
                  child: TrainerSprite(
                    character: profile.character,
                    size: trainerSpriteSide,
                  ),
                ),
                Positioned(
                  left: 4,
                  top: 4,
                  child: Row(
                    children: [
                      for (var i = 0; i < maxStars; i++) ...[
                        if (i > 0) const SizedBox(width: 2),
                        PixelArt(
                          rows: starRows,
                          unit: 2,
                          palette: {
                            'o': const Color(0xFF7A5A10),
                            'f': i < profile.stars
                                ? const Color(0xFFFFD84A)
                                : const Color(0xFF9AA6C2),
                            'w': Colors.white,
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _medals(String label) => Positioned(
    left: 9,
    top: 168,
    width: 330,
    height: 33,
    child: Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: _medalsBar)),
        Positioned(
          left: 9,
          top: 10,
          child: Text(label, style: _style(13, _medalsText, _medalsShadow)),
        ),
        for (final (i, earned) in profile.medals.indexed)
          Positioned(
            left: 86 + 31.0 * i + (earned ? 0 : 3),
            top: earned ? 3 : 6,
            child: earned ? _medal(i) : _emptyMedalSlot(),
          ),
      ],
    ),
  );

  Widget _medal(int index) {
    final (outline, fill) = medalColors[index % medalColors.length];
    return PixelArt(
      rows: medalShapes[index % medalShapes.length],
      unit: 3,
      palette: {'o': outline, 'f': fill, 'w': Colors.white},
    );
  }

  Widget _emptyMedalSlot() => Container(
    width: 18,
    height: 18,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: _emptyMedal,
      border: Border.all(color: _emptyMedalRing, width: 2),
    ),
  );
}

class _StripesPainter extends CustomPainter {
  const _StripesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = TrainerCard._stripes
      ..isAntiAlias = false;
    for (var y = 0.0; y < size.height; y += 6) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 3), paint);
    }
  }

  @override
  bool shouldRepaint(_StripesPainter old) => false;
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = TrainerCard._dots
      ..isAntiAlias = false;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 3, 3), paint);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => false;
}
