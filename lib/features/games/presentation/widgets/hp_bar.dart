import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';

/// Verde, amarillo o rojo según los PS; el color solo refuerza el texto.
Color hpColor(AppTokens t, double ratio) {
  if (ratio > 0.5) return t.success;
  if (ratio > 0.2) return const Color(0xFFE8A417);
  return t.danger;
}

/// `ratio` llega ya animado; quien la usa decide la transición.
class HpBar extends StatelessWidget {
  const HpBar({super.key, required this.ratio});

  final double ratio;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final value = ratio.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 6,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: t.sf2)),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              heightFactor: 1,
              widthFactor: value,
              child: ColoredBox(color: hpColor(t, value)),
            ),
          ],
        ),
      ),
    );
  }
}
