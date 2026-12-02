import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/type_palette.dart';
import '../../../../shared/l10n_x.dart';
import '../../../../shared/widgets/pokedex_header.dart';
import '../../../../shared/widgets/type_chip.dart';
import '../../domain/entities/art_sources.dart';
import '../../domain/entities/pokemon_summary.dart';
import 'art_mode_switch.dart';
import 'detail_compact_header.dart';
import 'detail_providers.dart';
import 'pokemon_art.dart';

/// El sprite cae y rebota una vez (600 ms); con movimiento reducido se queda quieto.
class DetailHero extends ConsumerStatefulWidget {
  const DetailHero({
    super.key,
    required this.pokemon,
    required this.number,
    required this.selection,
    required this.available,
    required this.onArtSelected,
    required this.isFavorite,
    required this.onFavorite,
    required this.onBack,
    required this.onCry,
    required this.tabs,
    this.playIntro = true,
    this.formName,
    this.badges = const [],
    this.side = false,
  });

  /// La columna fija de la ficha acostada: sin teclas ni nombre, que van en la cabecera.
  final bool side;

  final PokemonSummary pokemon;

  final String number;
  final ArtSelection selection;
  final Set<ArtMode> available;
  final ValueChanged<ArtMode> onArtSelected;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback onBack;

  /// null apaga el altavoz: no hay grito.
  final VoidCallback? onCry;

  final Widget tabs;

  /// La caída con rebote solo ocurre la primera vez.
  final bool playIntro;

  final String? formName;

  final List<Widget> badges;

  @override
  ConsumerState<DetailHero> createState() => _DetailHeroState();
}

class _DetailHeroState extends ConsumerState<DetailHero>
    with TickerProviderStateMixin {
  late final AnimationController _drop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  bool? _reduced;

  @override
  void initState() {
    super.initState();
    _drop.addStatusListener((status) {
      if (status == AnimationStatus.completed && _reduced == false) {
        _idle.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _drop.dispose();
    _idle.dispose();
    super.dispose();
  }

  /// Se llama después del primer cuadro para no mover controladores en medio de un `build`.
  void _applyMotion(bool reduced) {
    if (_reduced == reduced) return;
    final first = _reduced == null;
    _reduced = reduced;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (reduced) {
        _idle.stop();
        _drop.value = 1;
      } else if (first && widget.playIntro) {
        _drop.forward(from: 0);
      } else {
        _drop.value = 1;
        _idle.repeat(reverse: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _applyMotion(reducedMotion(context, ref));
    if (widget.side) return _side(context);
    final t = context.tokens;
    final s = widget.pokemon;
    final lang = context.languageCode;
    final hue = typeColor(s.types.first.slug);
    return Stack(
      children: [
        SizedBox(
          height: 430,
          width: double.infinity,
          child: ColoredBox(
            color: hue,
            child: Stack(
              children: [
                if (s.nameJa != null)
                  Positioned(
                    top: 170,
                    left: 0,
                    right: 0,
                    height: 110,
                    child: ExcludeSemantics(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          s.nameJa!,
                          maxLines: 1,
                          style: context.japaneseText(
                            68,
                            Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                      ),
                    ),
                  ),
                const Positioned(top: 100, left: 0, right: 0, child: _Glow()),
                const Positioned(
                  top: 350,
                  left: 0,
                  right: 0,
                  child: _Platform(),
                ),
                Positioned(
                  top: 148,
                  left: 0,
                  right: 0,
                  child: RepaintBoundary(child: _sprite()),
                ),
                Positioned(
                  top: 106,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: ArtModeSwitch(
                      selection: widget.selection,
                      available: widget.available,
                      onSelect: widget.onArtSelected,
                      inactiveInk: inkOn(hue),
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: PokedexHeader.float(
                    onBack: widget.onBack,
                    actions: detailKeys(
                      context.l10n,
                      isFavorite: widget.isFavorite,
                      onFavorite: widget.onFavorite,
                      onCry: widget.onCry,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 400),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            decoration: BoxDecoration(
              color: t.bg,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(32),
              ),
            ),
            child: Column(
              children: [
                Text(
                  widget.number,
                  style: context.text.titleSmall?.copyWith(
                    fontSize: 14,
                    color: t.mute,
                    letterSpacing: 0.84,
                  ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Semantics(
                    header: true,
                    child: Text(
                      s.localizedName(lang),
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: context.text.displayLarge?.copyWith(
                        height: 1.25,
                        letterSpacing: -0.64,
                      ),
                    ),
                  ),
                ),
                if (widget.formName != null)
                  Text(
                    widget.formName!,
                    style: context.text.bodyMedium?.copyWith(color: t.mute),
                  ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final type in s.types) TypeChip(type),
                    ...widget.badges,
                  ],
                ),
                const SizedBox(height: 10),
                widget.tabs,
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// El Pokémon llena el alto entre el selector de arte y los tipos; el brillo
  /// y la plataforma se escalan con él para guardar las proporciones de Figma.
  Widget _side(BuildContext context) {
    final s = widget.pokemon;
    final hue = typeColor(s.types.first.slug);
    final pad = MediaQuery.paddingOf(context);
    return ColoredBox(
      color: hue,
      child: Padding(
        padding: EdgeInsets.fromLTRB(pad.left + 12, 12, 12, pad.bottom + 12),
        child: Column(
          children: [
            ArtModeSwitch(
              selection: widget.selection,
              available: widget.available,
              onSelect: widget.onArtSelected,
              inactiveInk: inkOn(hue),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final size = math.min(
                    _spriteSize,
                    math.min(box.maxHeight - 12, box.maxWidth),
                  );
                  final k = size / _spriteSize;
                  return Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      if (s.nameJa != null)
                        SizedBox(
                          height: size * 0.47,
                          child: ExcludeSemantics(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                s.nameJa!,
                                maxLines: 1,
                                style: context.japaneseText(
                                  68,
                                  Colors.white.withValues(alpha: 0.16),
                                ),
                              ),
                            ),
                          ),
                        ),
                      Transform.scale(scale: k, child: const _Glow()),
                      // Como en vertical, la plataforma asoma 34 bajo los pies.
                      Positioned(
                        left: 0,
                        right: 0,
                        top: (box.maxHeight + size) / 2 - 34 * k - 22 * (1 - k),
                        child: Transform.scale(
                          scale: k,
                          child: const _Platform(),
                        ),
                      ),
                      RepaintBoundary(child: _sprite(size)),
                    ],
                  );
                },
              ),
            ),
            if (widget.formName != null)
              Text(
                widget.formName!,
                style: context.text.bodyMedium?.copyWith(color: inkOn(hue)),
              ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final type in s.types) TypeChip(type),
                ...widget.badges,
              ],
            ),
          ],
        ),
      ),
    );
  }

  static const _spriteSize = 236.0;

  /// Un solo `AnimatedBuilder` con una traslación: no repinta la imagen.
  Widget _sprite([double size = _spriteSize]) {
    final reduced = _reduced ?? false;
    final art = PokemonArt(
      url: widget.selection.url,
      size: size,
      summary: widget.pokemon,
      pixelArt: widget.selection.shown == ArtMode.pixel,
    );
    if (reduced) return Center(child: art);
    final drop = 90 * size / _spriteSize;
    return Center(
      child: AnimatedBuilder(
        animation: Listenable.merge([_drop, _idle]),
        child: art,
        builder: (context, child) {
          // Sale 90 px por encima y rebota hasta su sitio.
          final fall = (1 - Curves.bounceOut.transform(_drop.value)) * -drop;
          final bob = Curves.easeInOut.transform(_idle.value) * -6;
          return Transform.translate(
            offset: Offset(0, fall + bob),
            child: child,
          );
        },
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow();

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox.square(
      dimension: 330,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              Colors.white.withValues(alpha: 0.5),
              Colors.white.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Platform extends StatelessWidget {
  const _Platform();

  @override
  Widget build(BuildContext context) => Center(
    child: SizedBox(
      width: 240,
      height: 44,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.16),
              borderRadius: const BorderRadius.all(Radius.elliptical(120, 22)),
            ),
            child: const SizedBox.expand(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: SizedBox(
              width: 204,
              height: 30,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: const BorderRadius.all(
                    Radius.elliptical(102, 15),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
