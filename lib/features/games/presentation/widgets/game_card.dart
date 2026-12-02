import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/type_palette.dart';
import '../../../../shared/l10n_x.dart';
import '../../../../shared/widgets/type_chip.dart';

/// Un dato del récord de un juego: ícono y texto corto.
class GameRecord {
  const GameRecord(this.icon, this.text);
  final IconData icon;
  final String text;
}

/// Tarjeta de un juego en Jugar: texto y récords a la izquierda, el arte a la derecha.
class GameCard extends StatefulWidget {
  const GameCard({
    super.key,
    required this.typeSlug,
    required this.title,
    required this.body,
    required this.art,
    required this.records,
    required this.onTap,
    this.needNote,
    this.reduceMotion = false,
  });

  final String typeSlug;
  final String title;
  final String body;
  final Widget art;
  final List<GameRecord> records;
  final VoidCallback onTap;

  /// "Necesitas N Pokémon más": reemplaza la invitación a entrar.
  final String? needNote;
  final bool reduceMotion;

  static const artWidth = 136.0;
  static const artHeight = 144.0;

  @override
  State<GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<GameCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final color = typeColor(widget.typeSlug);
    final ink = inkOn(color);
    final need = widget.needNote;
    final summary = [
      widget.title,
      widget.body,
      for (final r in widget.records) r.text,
      ?need,
    ].join('. ');
    return Semantics(
      button: true,
      label: summary,
      excludeSemantics: true,
      child: AnimatedScale(
        scale: _pressed && !widget.reduceMotion ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(Radii.surface),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            onHighlightChanged: (down) => setState(() => _pressed = down),
            child: Stack(
              children: [
                Positioned(
                  right: -34,
                  bottom: -34,
                  child: TypeIcon(
                    slug: widget.typeSlug,
                    size: 160,
                    color: ink.withValues(alpha: 0.12),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _info(context, ink, need)),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: GameCard.artWidth,
                        height: GameCard.artHeight,
                        child: widget.art,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Título y récords arriba; abajo la invitación o lo que falta para jugar.
  Widget _info(BuildContext context, Color ink, String? need) {
    final t = context.tokens;
    final style = context.text;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: GameCard.artHeight),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.title,
                style: style.titleLarge?.copyWith(color: ink, height: 1.3),
              ),
              const SizedBox(height: 2),
              Text(
                widget.body,
                style: style.bodySmall?.copyWith(
                  color: ink.withValues(alpha: 0.9),
                  fontSize: 13,
                  height: 19 / 13,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final r in widget.records)
                    _Pill(
                      icon: r.icon,
                      text: r.text,
                      fill: ink.withValues(alpha: 0.14),
                      ink: ink,
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (need == null)
            _Pill(
              text: context.l10n.gamesEnter,
              trailing: Icons.chevron_right,
              fill: t.sf,
              ink: t.ink,
              large: true,
            )
          else
            _Pill(
              icon: Icons.lock_outline,
              text: need,
              fill: t.sf,
              ink: t.ink,
              large: true,
            ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.text,
    required this.fill,
    required this.ink,
    this.icon,
    this.trailing,
    this.large = false,
  });

  final String text;
  final Color fill;
  final Color ink;
  final IconData? icon;
  final IconData? trailing;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final style = context.text.labelLarge?.copyWith(
      color: ink,
      fontSize: large ? 13 : 12,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: large ? 12 : 8, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: ink),
              const SizedBox(width: 4),
            ],
            Flexible(child: Text(text, style: style)),
            if (trailing != null) ...[
              const SizedBox(width: 2),
              Icon(trailing, size: 16, color: ink),
            ],
          ],
        ),
      ),
    );
  }
}
