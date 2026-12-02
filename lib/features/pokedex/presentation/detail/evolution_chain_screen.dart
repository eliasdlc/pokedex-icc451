import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/type_palette.dart';
import '../../../../core/media/media_cache.dart';
import '../../../../shared/l10n_x.dart';
import '../../../../shared/layout/wide_layout.dart';
import '../../../../shared/widgets/game_window.dart';
import '../../../../shared/widgets/habitat_backdrop.dart';
import '../../../../shared/widgets/pokedex_header.dart';
import '../../../../shared/widgets/state_message.dart';
import '../../domain/entities/art_sources.dart';
import '../../domain/entities/pokemon_detail.dart';
import 'cry_player.dart';
import 'detail_providers.dart';
import 'detail_screen.dart';
import 'evolution_section.dart';
import 'pokemon_art.dart';

/// La cadena de evolución a todo lo ancho, sobre el hábitat: se llega desde la
/// tecla Evoluciones de la entrada y desde la pestaña de la ficha.
class EvolutionChainScreen extends ConsumerStatefulWidget {
  const EvolutionChainScreen({super.key, required this.pokemonId});

  final int pokemonId;

  static Future<void> open(BuildContext context, int id) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => EvolutionChainScreen(pokemonId: id),
        ),
      );

  @override
  ConsumerState<EvolutionChainScreen> createState() =>
      _EvolutionChainScreenState();
}

/// Una etapa con su padre, para decir de quién viene y cómo.
typedef _Stage = ({EvolutionNode node, EvolutionNode? parent});

class _EvolutionChainScreenState extends ConsumerState<EvolutionChainScreen> {
  int? _selected;

  /// Con solo `ref.read` el reproductor se libera al terminar el cuadro y el grito se corta.
  ProviderSubscription<CryPlayer>? _cryPlayer;

  @override
  void dispose() {
    _cryPlayer?.close();
    super.dispose();
  }

  /// Las etapas por profundidad: la base, lo que sale de ella y lo que sale de eso.
  static List<List<_Stage>> _levels(EvolutionNode root) {
    final levels = <List<_Stage>>[];
    var row = <_Stage>[(node: root, parent: null)];
    while (row.isNotEmpty) {
      levels.add(row);
      row = [
        for (final s in row)
          for (final child in s.node.children) (node: child, parent: s.node),
      ];
    }
    return levels;
  }

  Future<void> _cry(int speciesId) async {
    final sources = ArtSources(pokemonId: speciesId, generationId: 1);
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
    final detail = ref.watch(detailProvider(widget.pokemonId));
    final d = detail.value;
    final header = PokedexHeader(
      title: l10n.navPokedex,
      detail: d == null
          ? null
          : l10n.evolutionChainOf(
              d.summary.localizedName(context.languageCode),
            ),
    );
    if (d == null) {
      return Scaffold(
        appBar: header,
        body: detail.isLoading
            ? const SizedBox.shrink()
            : StateMessage(
                icon: Icons.help_outline,
                title: l10n.emptyResultsTitle,
                body: l10n.detailNotDownloaded,
              ),
      );
    }
    final root =
        d.evolution ??
        EvolutionNode(
          speciesId: d.speciesId ?? d.summary.id,
          slug: d.summary.slug,
          condition: null,
          children: const [],
        );
    final levels = _levels(root);
    final stages = [for (final level in levels) ...level];
    final own = d.speciesId ?? d.summary.id;
    final start = math.max(
      0,
      stages.indexWhere((s) => s.node.speciesId == own),
    );
    final index = (_selected ?? start).clamp(0, stages.length - 1);
    final current = stages[index];
    final hue = typeColor(d.summary.types.first.slug);
    final wide = WideLayout.of(context);
    final pad = MediaQuery.paddingOf(context);
    final left = pad.left + Gaps.sibling;
    final right = pad.right + Gaps.sibling;
    final favorite = ref
        .watch(localDetailProvider(current.node.speciesId))
        .value
        ?.summary;

    void select(int i) => setState(() => _selected = i);
    void tap(int i) => i == index
        ? DetailScreen.open(context, stages[i].node.speciesId)
        : select(i);

    final scene = wide
        ? _WideChain(
            levels: levels,
            selected: current.node,
            hue: hue,
            onTap: (n) => tap(stages.indexWhere((s) => s.node == n)),
          )
        : _TallChain(
            stages: stages,
            selected: current.node,
            hue: hue,
            onTap: (n) => tap(stages.indexWhere((s) => s.node == n)),
          );

    final keysLeft = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        HeaderKey(
          icon: HeaderIcon.left,
          tooltip: l10n.evolutionStagePrevious,
          onPressed: index > 0 ? () => select(index - 1) : null,
        ),
        const SizedBox(width: 4),
        HeaderKey(
          icon: HeaderIcon.right,
          tooltip: l10n.evolutionStageNext,
          onPressed: index < stages.length - 1 ? () => select(index + 1) : null,
        ),
      ],
    );
    final keysRight = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        HeaderKey(
          icon: HeaderIcon.cry,
          tooltip: l10n.detailCryReplay,
          onPressed: () => unawaited(_cry(current.node.speciesId)),
        ),
        const SizedBox(width: 4),
        HeaderKey(
          icon: HeaderIcon.favorite,
          active: favorite?.isFavorite ?? false,
          tooltip: (favorite?.isFavorite ?? false)
              ? l10n.removeFavorite
              : l10n.addFavorite,
          // Sin la especie en la base no hay a quién marcar.
          onPressed: favorite == null
              ? null
              : () => unawaited(ref.read(toggleFavoriteProvider)(favorite.id)),
        ),
      ],
    );
    final say = _sentence(context, current, single: stages.length == 1);
    final box = GameWindow(
      radius: Radii.surface,
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
      child: SizedBox(
        width: double.infinity,
        child: Text(
          say,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Tiny5',
            fontSize: 13,
            height: 1.35,
            color: context.tokens.ink,
            shadows: [
              Shadow(
                color: context.tokens.marco2,
                offset: const Offset(1.5, 1.5),
              ),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      body: Column(
        children: [
          header,
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(child: HabitatBackdrop(hue: hue)),
                Positioned(
                  left: left,
                  right: right,
                  top: Gaps.sibling,
                  bottom: pad.bottom + (wide ? 64 : 124),
                  child: scene,
                ),
                if (wide)
                  Positioned(
                    left: left - 3,
                    right: right - 3,
                    bottom: pad.bottom,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        keysLeft,
                        const SizedBox(width: 8),
                        Expanded(child: box),
                        const SizedBox(width: 8),
                        keysRight,
                      ],
                    ),
                  )
                else
                  Positioned(
                    left: Gaps.screen,
                    right: Gaps.screen,
                    bottom: pad.bottom + 8,
                    child: Column(
                      children: [
                        box,
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [keysLeft, keysRight],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _sentence(BuildContext context, _Stage stage, {required bool single}) {
    final l10n = context.l10n;
    final name = _name(stage.node);
    if (single) return '$name: ${l10n.noEvolution}.';
    final parent = stage.parent;
    if (parent == null) return l10n.evolutionChainFirst(name);
    final c = stage.node.condition;
    return l10n.evolutionChainStep(
      _name(parent),
      name,
      c == null ? l10n.evoOther : evolutionConditionText(l10n, c),
    );
  }
}

/// La base solo guarda el slug de las otras especies, como la pestaña de la ficha.
String _name(EvolutionNode node) =>
    node.slug[0].toUpperCase() + node.slug.substring(1);

String _number(EvolutionNode node) =>
    'Nº ${node.speciesId.toString().padLeft(4, '0')}';

Widget _art(EvolutionNode node, double size) => PokemonArt(
  url: ArtSources(
    pokemonId: node.speciesId,
    generationId: 1,
  ).urlFor(ArtMode.illustration)!,
  size: size,
);

/// Acostada: cada profundidad es una columna y la flecha lleva la condición si
/// la cadena no se ramifica; con ramas (Eevee) cada destino dice la suya.
class _WideChain extends StatelessWidget {
  const _WideChain({
    required this.levels,
    required this.selected,
    required this.hue,
    required this.onTap,
  });

  final List<List<_Stage>> levels;
  final EvolutionNode selected;
  final Color hue;
  final ValueChanged<EvolutionNode> onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final linear = levels.every((l) => l.length == 1);
    final children = <Widget>[];
    for (var i = 0; i < levels.length; i++) {
      final level = levels[i];
      if (i > 0) {
        final c = linear ? level.single.node.condition : null;
        children.add(
          Expanded(
            child: _Step(
              label: c == null ? null : evolutionConditionText(l10n, c),
            ),
          ),
        );
      }
      children.add(
        level.length == 1
            ? Expanded(
                flex: 3,
                child: _BigStage(
                  node: level.single.node,
                  selected: level.single.node == selected,
                  hue: hue,
                  onTap: () => onTap(level.single.node),
                ),
              )
            : Expanded(
                flex: 6,
                child: _BranchGrid(
                  stages: level,
                  selected: selected,
                  hue: hue,
                  onTap: onTap,
                ),
              ),
      );
    }
    // Una sola etapa no se estira: queda al centro con su sombra.
    if (levels.length == 1) {
      return Row(children: [const Spacer(), ...children, const Spacer()]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// De pie: las mismas etapas en lista, con la condición en cada una.
class _TallChain extends StatelessWidget {
  const _TallChain({
    required this.stages,
    required this.selected,
    required this.hue,
    required this.onTap,
  });

  final List<_Stage> stages;
  final EvolutionNode selected;
  final Color hue;
  final ValueChanged<EvolutionNode> onTap;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: stages.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) => _BranchTile(
        stage: stages[i],
        selected: stages[i].node == selected,
        hue: hue,
        onTap: () => onTap(stages[i].node),
      ),
    );
  }
}

/// La etapa grande: su nombre en vidrio arriba y el Pokémon sobre su sombra.
class _BigStage extends StatelessWidget {
  const _BigStage({
    required this.node,
    required this.selected,
    required this.hue,
    required this.onTap,
  });

  final EvolutionNode node;
  final bool selected;
  final Color hue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      selected: selected,
      label: '${_name(node)}, ${_number(node)}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          children: [
            _Glass(
              selected: selected,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
              child: Column(
                children: [
                  Text(
                    _number(node),
                    style: context.text.labelSmall?.copyWith(
                      color: t.mute,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    _name(node),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleMedium?.copyWith(
                      color: t.ink,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final size = math.min(
                    150.0,
                    math.min(box.maxHeight - 20, box.maxWidth * 0.8),
                  );
                  final ground = math.min(box.maxWidth, size * 1.1);
                  return Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Container(
                        width: ground,
                        height: ground * 0.16,
                        decoration: BoxDecoration(
                          color: hue.withValues(alpha: selected ? 0.6 : 0.35),
                          borderRadius: BorderRadius.all(
                            Radius.elliptical(ground / 2, ground * 0.08),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: ground * 0.08,
                        child: Opacity(
                          opacity: selected ? 1 : 0.8,
                          child: _art(node, size),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La flecha entre profundidades, con la condición encima cuando no hay ramas.
class _Step extends StatelessWidget {
  const _Step({this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (label != null)
          _Glass(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            child: Text(
              label!,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: context.gameTextSmall.copyWith(color: t.ink),
            ),
          ),
        Icon(Icons.arrow_forward_rounded, color: t.ink, size: 26),
      ],
    );
  }
}

/// Los destinos de una rama en rejilla, cada uno con su condición.
class _BranchGrid extends StatelessWidget {
  const _BranchGrid({
    required this.stages,
    required this.selected,
    required this.hue,
    required this.onTap,
  });

  final List<_Stage> stages;
  final EvolutionNode selected;
  final Color hue;
  final ValueChanged<EvolutionNode> onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GridView.builder(
        shrinkWrap: true,
        itemCount: stages.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: stages.length > 3 ? 2 : 1,
          mainAxisExtent: 60,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
        ),
        itemBuilder: (context, i) => _BranchTile(
          stage: stages[i],
          selected: stages[i].node == selected,
          hue: hue,
          onTap: () => onTap(stages[i].node),
        ),
      ),
    );
  }
}

class _BranchTile extends StatelessWidget {
  const _BranchTile({
    required this.stage,
    required this.selected,
    required this.hue,
    required this.onTap,
  });

  final _Stage stage;
  final bool selected;
  final Color hue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final node = stage.node;
    final c = node.condition;
    return Semantics(
      button: true,
      selected: selected,
      label: '${_name(node)}, ${_number(node)}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: _Glass(
          selected: selected,
          radius: Radii.surface,
          padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
          child: SizedBox(
            height: 50,
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? hue : t.sf2,
                    shape: BoxShape.circle,
                  ),
                  child: _art(node, 38),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _name(node),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.labelLarge?.copyWith(
                          color: t.ink,
                          height: 1.2,
                        ),
                      ),
                      Text(
                        stage.parent == null || c == null
                            ? _number(node)
                            : evolutionConditionText(context.l10n, c),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.labelSmall?.copyWith(
                          color: t.mute,
                          height: 1.2,
                        ),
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
}

/// Vidrio del tema sobre el hábitat; la etapa elegida lleva el borde de acción.
class _Glass extends StatelessWidget {
  const _Glass({
    required this.child,
    required this.padding,
    this.selected = false,
    this.radius = Radii.pill,
  });

  final Widget child;
  final EdgeInsets padding;
  final bool selected;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: t.sf.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: selected ? t.ac : t.ln,
          width: selected ? 2 : 1.5,
        ),
      ),
      child: child,
    );
  }
}
