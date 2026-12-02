import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/type_palette.dart';
import '../../../../core/media/media_cache.dart';
import '../../../../shared/l10n_x.dart';
import '../../../../shared/pixel_scale.dart';
import '../../../../shared/widgets/game_window.dart';
import '../../../../shared/widgets/habitat_backdrop.dart';
import '../../../../shared/widgets/pokedex_header.dart';
import '../../../../shared/widgets/pokemon_image.dart';
import '../../../../shared/widgets/type_chip.dart';
import '../../domain/entities/art_sources.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../../domain/entities/pokemon_summary.dart';
import '../detail/cry_player.dart';
import '../detail/detail_providers.dart';
import '../detail/detail_screen.dart';
import '../detail/detail_sections.dart' show formatMeasure;
import '../detail/evolution_chain_screen.dart';

/// La entrada abierta. Vive en un provider y no en el widget: al girar el
/// teléfono la pantalla se reconstruye y la elección sigue ahí.
class PokemonSelection extends Notifier<int?> {
  @override
  int? build() => null;

  void select(int id) => state = id;
}

final catalogSelectionProvider = NotifierProvider<PokemonSelection, int?>(
  PokemonSelection.new,
);

final favoritesSelectionProvider = NotifierProvider<PokemonSelection, int?>(
  PokemonSelection.new,
);

/// La entrada que se ve: la elegida si sigue en la lista, si no la primera.
PokemonSummary shownEntry(List<PokemonSummary> items, int? id) =>
    items.where((p) => p.id == id).firstOrNull ?? items.first;

/// La Pokédex acostada: la rueda de entradas bajo el pulgar izquierdo, el
/// Pokémon en su hábitat al centro y su ficha corta a la derecha.
class PokedexEntryView extends ConsumerStatefulWidget {
  const PokedexEntryView({
    super.key,
    required this.items,
    required this.selection,
    this.search,
    this.searchOpen = false,
    this.onSearch,
    this.onNearEnd,
    this.onFavorite,
  });

  /// Nunca vacía: la pantalla muestra su estado vacío antes de llegar aquí.
  final List<PokemonSummary> items;
  final NotifierProvider<PokemonSelection, int?> selection;

  /// El buscador y los filtros, sobre la rueda mientras Buscar está encendida.
  final Widget? search;
  final bool searchOpen;

  /// null quita la tecla Buscar (Favoritos no filtra).
  final VoidCallback? onSearch;

  /// La rueda se acerca al final de lo cargado: la pantalla pide otra página.
  final VoidCallback? onNearEnd;

  /// Favoritos quita con aviso y deshacer; sin esto la tecla solo alterna.
  final ValueChanged<PokemonSummary>? onFavorite;

  // La fila elegida crece 1,22: 188 de fila caben sin recorte.
  static const wheelWidth = 232.0;
  static const cardWidth = 256.0;

  @override
  ConsumerState<PokedexEntryView> createState() => _PokedexEntryViewState();
}

class _PokedexEntryViewState extends ConsumerState<PokedexEntryView> {
  static const _extent = 48.0;

  late final FixedExtentScrollController _wheel = FixedExtentScrollController(
    initialItem: _indexOf(ref.read(widget.selection)),
  );

  /// Con solo `ref.read` el reproductor se libera al terminar el cuadro y el grito se corta.
  ProviderSubscription<CryPlayer>? _cryPlayer;

  int _indexOf(int? id) {
    final i = widget.items.indexWhere((p) => p.id == id);
    return i < 0 ? 0 : i;
  }

  @override
  void didUpdateWidget(covariant PokedexEntryView old) {
    super.didUpdateWidget(old);
    // Otra búsqueda u otra página: la rueda vuelve a la entrada elegida.
    final index = _indexOf(ref.read(widget.selection));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _wheel.hasClients && _wheel.selectedItem != index) {
        _wheel.jumpToItem(index);
      }
    });
  }

  @override
  void dispose() {
    _cryPlayer?.close();
    _wheel.dispose();
    super.dispose();
  }

  void _onSelected(int i) {
    final items = widget.items;
    if (i < 0 || i >= items.length) return;
    final id = items[i].id;
    void commit() {
      if (!mounted) return;
      ref.read(widget.selection.notifier).select(id);
      if (i >= items.length - 12) widget.onNearEnd?.call();
    }

    // La rueda también avisa al corregirse durante el layout, cuando no se puede escribir.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => commit());
    } else {
      commit();
    }
  }

  void _go(int i) {
    if (!_wheel.hasClients) return;
    final target = i.clamp(0, widget.items.length - 1);
    if (reducedMotion(context, ref)) {
      _wheel.jumpToItem(target);
    } else {
      unawaited(
        _wheel.animateToItem(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        ),
      );
    }
  }

  void _step(int delta) {
    if (_wheel.hasClients) _go(_wheel.selectedItem + delta);
  }

  double _distance(int i) {
    if (_wheel.hasClients && _wheel.position.hasPixels) {
      return i - _wheel.offset / _extent;
    }
    return (i - _indexOf(ref.read(widget.selection))).toDouble();
  }

  Future<void> _cry(PokemonSummary s) async {
    final sources = ArtSources(
      pokemonId: s.id,
      generationId: s.generationId,
      staticSprite: s.spriteUrl == null ? null : Uri.tryParse(s.spriteUrl!),
    );
    final file = await ref.read(
      mediaFileProvider((url: sources.cry, kind: MediaKind.cries)).future,
    );
    if (!mounted || file == null) return;
    await (_cryPlayer ??= ref.listenManual(
      cryPlayerProvider,
      (_, _) {},
    )).read().play(file);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = widget.items;
    final current = shownEntry(items, ref.watch(widget.selection));
    final index = items.indexOf(current);
    final detail = ref.watch(localDetailProvider(current.id)).value;
    final pad = MediaQuery.paddingOf(context);
    final left = pad.left + Gaps.sibling;
    final right = pad.right + Gaps.sibling;
    // Lo que queda sobre la fila de teclas (48 de área táctil y 8 de aire).
    final above = pad.bottom + 56;
    void open() => DetailScreen.open(context, current.id);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _step(-1),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _step(1),
      },
      child: Focus(
        autofocus: !widget.searchOpen,
        child: Stack(
          children: [
            Positioned.fill(
              child: HabitatBackdrop(hue: typeColor(current.types.first.slug)),
            ),
            Positioned(
              left: left + PokedexEntryView.wheelWidth + Gaps.sibling,
              right: right + PokedexEntryView.cardWidth + Gaps.sibling,
              top: Gaps.sibling,
              bottom: above - 8,
              child: _Stage(pokemon: current, onOpen: open),
            ),
            Positioned(
              left: left,
              top: 0,
              bottom: above,
              width: PokedexEntryView.wheelWidth,
              child: Column(
                children: [
                  if (widget.searchOpen && widget.search != null)
                    Padding(
                      padding: const EdgeInsets.only(top: Gaps.sibling),
                      child: widget.search,
                    ),
                  Expanded(child: _wheelView(items)),
                ],
              ),
            ),
            Positioned(
              right: right,
              top: Gaps.sibling,
              bottom: above,
              width: PokedexEntryView.cardWidth,
              child: Column(
                children: [
                  _EntryCard(pokemon: current, detail: detail),
                  const SizedBox(height: 8),
                  Expanded(child: _EntryText(detail: detail)),
                ],
              ),
            ),
            Positioned(
              left: left - 3,
              bottom: pad.bottom,
              child: Row(
                children: [
                  HeaderKey(
                    icon: HeaderIcon.up,
                    tooltip: l10n.entryPrevious,
                    onPressed: index > 0 ? () => _step(-1) : null,
                  ),
                  const SizedBox(width: 4),
                  HeaderKey(
                    icon: HeaderIcon.down,
                    tooltip: l10n.entryNext,
                    onPressed: index < items.length - 1 ? () => _step(1) : null,
                  ),
                  if (widget.onSearch != null) ...[
                    const SizedBox(width: 4),
                    HeaderTextKey(
                      label: l10n.entrySearch,
                      lit: widget.searchOpen,
                      onPressed: widget.onSearch!,
                    ),
                  ],
                ],
              ),
            ),
            Positioned(
              right: right - 3,
              bottom: pad.bottom,
              child: Row(
                children: [
                  HeaderTextKey(label: l10n.entryDetail, onPressed: open),
                  const SizedBox(width: 4),
                  HeaderTextKey(
                    label: l10n.detailEvolutions,
                    onPressed: () =>
                        EvolutionChainScreen.open(context, current.id),
                  ),
                  const SizedBox(width: 4),
                  HeaderKey(
                    icon: HeaderIcon.cry,
                    tooltip: l10n.detailCryReplay,
                    onPressed: () => unawaited(_cry(current)),
                  ),
                  const SizedBox(width: 4),
                  HeaderKey(
                    icon: HeaderIcon.favorite,
                    active: current.isFavorite,
                    tooltip: current.isFavorite
                        ? l10n.removeFavorite
                        : l10n.addFavorite,
                    onPressed: () => widget.onFavorite != null
                        ? widget.onFavorite!(current)
                        : unawaited(
                            ref.read(toggleFavoriteProvider)(current.id),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wheelView(List<PokemonSummary> items) {
    return ListWheelScrollView.useDelegate(
      controller: _wheel,
      itemExtent: _extent,
      diameterRatio: 2.4,
      perspective: 0.002,
      physics: const FixedExtentScrollPhysics(),
      onSelectedItemChanged: _onSelected,
      childDelegate: ListWheelChildBuilderDelegate(
        childCount: items.length,
        builder: (context, i) => AnimatedBuilder(
          animation: _wheel,
          builder: (context, _) => _WheelRow(
            pokemon: items[i],
            distance: _distance(i),
            onTap: () => _go(i),
          ),
        ),
      ),
    );
  }
}

/// Una fila de la rueda: la del centro crece y se enciende, las vecinas se apagan
/// y se corren a la derecha siguiendo la curva del pulgar.
class _WheelRow extends StatelessWidget {
  const _WheelRow({
    required this.pokemon,
    required this.distance,
    required this.onTap,
  });

  final PokemonSummary pokemon;
  final double distance;
  final VoidCallback onTap;

  static const _width = 188.0;
  static const _height = 34.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final d = distance.abs().clamp(0.0, 3.0);
    final on = d < 0.5;
    final grow = 1 + 0.22 * (1 - d).clamp(0.0, 1.0);
    final name = pokemon.localizedName(context.languageCode);
    return Semantics(
      button: true,
      selected: on,
      label: '$name ${pokemon.nationalNumber}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Align(
          alignment: Alignment.centerLeft,
          child: Transform.translate(
            offset: Offset(math.min(d * d * 7, 36), 0),
            child: Transform.scale(
              scale: grow,
              alignment: Alignment.centerLeft,
              child: Opacity(
                opacity: 1 - d * 0.16,
                child: Container(
                  width: _width,
                  height: _height,
                  padding: const EdgeInsets.only(left: 2, right: 12),
                  decoration: BoxDecoration(
                    color: on ? t.sf : t.sf.withValues(alpha: 0.86),
                    borderRadius: BorderRadius.circular(Radii.pill),
                    border: Border.all(
                      color: on ? t.ac : t.ln,
                      width: on ? 2 : 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      _RowSprite(pokemon),
                      // El sprite desborda 9 de su hueco; el número empieza donde termina.
                      const SizedBox(width: 10),
                      Text(
                        pokemon.id.toString().padLeft(4, '0'),
                        style: context.gameTextSmall.copyWith(
                          color: on ? t.ink : t.mute,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.labelLarge?.copyWith(
                            height: 1.2,
                            color: on ? t.ink : t.body,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// El sprite chico de la fila: lee el archivo guardado y, sin él, el hueco de siempre.
class _RowSprite extends StatelessWidget {
  const _RowSprite(this.pokemon);

  final PokemonSummary pokemon;

  static const _slot = 30.0;

  @override
  Widget build(BuildContext context) {
    final size = pixelSpriteSize(
      MediaQuery.devicePixelRatioOf(context),
      maxLogical: 48,
    );
    return SizedBox.square(
      dimension: _slot,
      child: OverflowBox(
        minWidth: 0,
        minHeight: 0,
        maxWidth: size,
        maxHeight: size,
        child: PokemonImage(
          artworkFile: pokemon.artworkFile,
          spriteFile: pokemon.spriteFile,
          networkUrl: null,
          size: size,
          preferSprite: true,
          pixelArt: pokemon.spriteFile != null || pokemon.artworkFile == null,
        ),
      ),
    );
  }
}

/// El Pokémon de pie sobre su sombra, al centro de la escena; tocarlo abre la ficha.
class _Stage extends StatelessWidget {
  const _Stage({required this.pokemon, required this.onOpen});

  final PokemonSummary pokemon;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final hue = typeColor(pokemon.types.first.slug);
    final pixel = pokemon.spriteFile != null || pokemon.artworkFile == null;
    return LayoutBuilder(
      builder: (context, box) {
        final room = math.min(
          math.min(box.maxHeight - 24, box.maxWidth),
          220.0,
        );
        final size = pixel
            ? pixelSpriteSize(
                MediaQuery.devicePixelRatioOf(context),
                maxLogical: room,
              )
            : room;
        final ground = math.min(box.maxWidth, size * 1.1);
        return Semantics(
          button: true,
          label: context.l10n.entryDetail,
          excludeSemantics: true,
          onTap: onOpen,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onOpen,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Positioned(
                  bottom: 0,
                  child: Container(
                    width: ground,
                    height: ground * 0.16,
                    decoration: BoxDecoration(
                      color: hue.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.all(
                        Radius.elliptical(ground / 2, ground * 0.08),
                      ),
                    ),
                  ),
                ),
                // Los 96 x 96 traen margen bajo los pies: el sprite baja para pisar la sombra.
                Positioned(
                  bottom: ground * 0.08 - size * (pixel ? 0.1 : 0.02),
                  child: PokemonImage(
                    artworkFile: pokemon.artworkFile,
                    spriteFile: pokemon.spriteFile,
                    networkUrl: null,
                    size: size,
                    preferSprite: true,
                    pixelArt: pixel,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Número, nombre, tipos y medidas sobre un vidrio del tema.
class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.pokemon, required this.detail});

  final PokemonSummary pokemon;
  final PokemonDetail? detail;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final mute = context.text.labelMedium?.copyWith(color: t.mute, height: 1.2);
    String measure(double? v, String unit) =>
        v == null ? 'N/D' : '${formatMeasure(context, v)} $unit';
    Widget fact(String label, String value) => Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$label  ', style: mute),
          TextSpan(
            text: value,
            style: context.text.labelLarge?.copyWith(color: t.ink),
          ),
        ],
      ),
      maxLines: 1,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: t.sf.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(Radii.surface),
        border: Border.all(color: t.ln, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: pokemon.nationalNumber, style: mute),
                if (pokemon.nameJa != null)
                  TextSpan(
                    text: '   ${pokemon.nameJa}',
                    style: context.japaneseText(11, t.mute),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            pokemon.localizedName(context.languageCode),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.headlineSmall?.copyWith(height: 1.25),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final type in pokemon.types) TypeChip(type, compact: true),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              fact(l10n.height, measure(detail?.heightMeters, 'm')),
              fact(l10n.weight, measure(detail?.weightKg, 'kg')),
            ],
          ),
        ],
      ),
    );
  }
}

/// El texto de la entrada en la ventana de diálogo de los juegos.
class _EntryText extends StatelessWidget {
  const _EntryText({required this.detail});

  final PokemonDetail? detail;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final lang = context.languageCode;
    final flavor = detail == null
        ? null
        : (lang == 'es'
              ? detail!.flavorEs ?? detail!.flavorEn
              : detail!.flavorEn);
    // PokéAPI trae saltos de página de los cartuchos dentro del texto.
    final text =
        flavor?.replaceAll(RegExp(r'\s+'), ' ').trim() ??
        context.l10n.detailNotDownloaded;
    return GameWindow(
      radius: Radii.surface,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: SingleChildScrollView(
          child: Text(
            text,
            style: TextStyle(
              fontFamily: 'Tiny5',
              fontSize: 13,
              height: 1.35,
              color: t.ink,
              shadows: [
                Shadow(color: t.marco2, offset: const Offset(1.5, 1.5)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
