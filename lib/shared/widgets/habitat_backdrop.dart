import 'package:flutter/material.dart';

import '../../app/theme/app_tokens.dart';

/// El prado de los combates a sangre detrás de una escena horizontal. La base no
/// trae hábitats, así que [hue] (el color del tipo) lo tiñe en vez de cambiarlo.
class HabitatBackdrop extends StatelessWidget {
  const HabitatBackdrop({super.key, this.hue, this.veil = true});

  final Color? hue;

  /// Apaga el prado con el fondo del tema para que lo de encima se lea.
  final bool veil;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint =
        hue?.withValues(alpha: dark ? 0.16 : 0.2) ?? Colors.transparent;
    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/battle/bg-meadow.png',
            fit: BoxFit.cover,
            alignment: Alignment.bottomCenter,
            filterQuality: FilterQuality.none,
            isAntiAlias: false,
          ),
          TweenAnimationBuilder<Color?>(
            tween: ColorTween(end: tint),
            duration: const Duration(milliseconds: 300),
            builder: (context, color, _) =>
                ColoredBox(color: color ?? Colors.transparent),
          ),
          if (veil)
            ColoredBox(color: t.bg.withValues(alpha: dark ? 0.55 : 0.22)),
        ],
      ),
    );
  }
}
