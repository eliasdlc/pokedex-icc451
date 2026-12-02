import 'package:flutter/material.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../domain/trainer_identity.dart';

/// Lado del sprite de Showdown, en pixeles del archivo.
const trainerSpriteSide = 80.0;

String trainerAsset(TrainerCharacter c) => 'assets/trainers/${c.name}.png';

/// Caja no transparente de cada sprite, medida sobre el archivo.
/// Un test la vuelve a medir para que no se desfase si cambia el asset.
Rect trainerVisibleBox(TrainerCharacter c) => switch (c) {
  TrainerCharacter.red => const Rect.fromLTWH(22, 8, 37, 69),
  TrainerCharacter.hilbert => const Rect.fromLTWH(20, 8, 35, 71),
  TrainerCharacter.hilda => const Rect.fromLTWH(20, 5, 40, 74),
  TrainerCharacter.dawn => const Rect.fromLTWH(23, 14, 39, 65),
};

Rect trainerVisibleFraction(TrainerCharacter c) {
  final box = trainerVisibleBox(c);
  return Rect.fromLTRB(
    box.left / trainerSpriteSide,
    box.top / trainerSpriteSide,
    box.right / trainerSpriteSide,
    box.bottom / trainerSpriteSide,
  );
}

String trainerLabel(AppLocalizations l10n, TrainerCharacter c) => switch (c) {
  TrainerCharacter.red => l10n.trainerRed,
  TrainerCharacter.hilbert => l10n.trainerHilbert,
  TrainerCharacter.hilda => l10n.trainerHilda,
  TrainerCharacter.dawn => l10n.trainerDawn,
};

/// Pixel art: vecino más cercano al ampliar; al reducir se suaviza para no perder trazos.
class TrainerSprite extends StatelessWidget {
  const TrainerSprite({super.key, required this.character, required this.size});

  final TrainerCharacter character;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    trainerAsset(character),
    width: size,
    height: size,
    fit: BoxFit.contain,
    filterQuality: size >= trainerSpriteSide
        ? FilterQuality.none
        : FilterQuality.medium,
    excludeFromSemantics: true,
  );
}
