import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../../shared/l10n_x.dart';
import '../../../../shared/widgets/type_chip.dart';
import '../../domain/entities/art_sources.dart';
import '../../domain/entities/poke_type.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../../domain/entities/pokemon_summary.dart';
import '../../../../shared/widgets/pokedex_key.dart';
import '../catalog/catalog_controller.dart';
import '../../../../app/di/providers.dart';
import '../../../../core/media/media_cache.dart';
import '../../../profile/domain/trainer_identity.dart';
import '../../../profile/presentation/profile_providers.dart';
import '../../../profile/presentation/trainer_sprites.dart';
import 'detail_sections.dart';
import 'pokemon_art.dart';
import 'size_scale.dart';

String methodLabel(AppLocalizations l10n, MoveLearnMethod m) => switch (m) {
  MoveLearnMethod.levelUp => l10n.methodLevelUp,
  MoveLearnMethod.machine => l10n.methodMachine,
  MoveLearnMethod.tutor => l10n.methodTutor,
  MoveLearnMethod.egg => l10n.methodEgg,
};

class MovesHeader extends StatelessWidget {
  const MovesHeader({
    super.key,
    required this.versionGroups,
    required this.versionGroupId,
    required this.method,
    required this.sort,
    required this.onVersion,
    required this.onMethod,
    required this.onSort,
  });
  final List<VersionGroup> versionGroups;
  final int versionGroupId;
  final MoveLearnMethod method;
  final MoveSort sort;
  final ValueChanged<int> onVersion;
  final ValueChanged<MoveLearnMethod> onMethod;
  final ValueChanged<MoveSort> onSort;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final current = versionGroups
        .where((v) => v.id == versionGroupId)
        .firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: SectionTitle(l10n.detailMoves)),
            _VersionPicker(
              label: current?.displayName ?? '',
              versionGroups: versionGroups,
              onSelected: onVersion,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            for (final m in MoveLearnMethod.values)
              _MethodPill(
                label: methodLabel(l10n, m),
                selected: m == method,
                onTap: () => onMethod(m),
              ),
          ],
        ),
        const SizedBox(height: 4),
        SegmentedButton<MoveSort>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: context.tokens.acTinte,
            selectedForegroundColor: context.tokens.acTexto,
            foregroundColor: context.tokens.ink,
            side: BorderSide(color: context.tokens.ln2),
            textStyle: context.text.labelLarge,
          ),
          segments: [
            ButtonSegment(value: MoveSort.level, label: Text(l10n.sortByLevel)),
            ButtonSegment(value: MoveSort.name, label: Text(l10n.sortByName)),
          ],
          selected: {sort},
          onSelectionChanged: (v) => onSort(v.first),
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _VersionPicker extends StatelessWidget {
  const _VersionPicker({
    required this.label,
    required this.versionGroups,
    required this.onSelected,
  });
  final String label;
  final List<VersionGroup> versionGroups;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return PopupMenuButton<int>(
      tooltip: context.l10n.movesVersion,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final v in versionGroups.reversed)
          PopupMenuItem(value: v.id, child: Text(v.displayName)),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, maxWidth: 200),
        child: Center(
          child: Container(
            height: 40,
            padding: const EdgeInsets.only(left: 14, right: 10),
            decoration: BoxDecoration(
              color: t.sf,
              border: Border.all(color: t.ln, width: 1.5),
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.labelMedium?.copyWith(color: t.ink),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.expand_more_rounded, size: 16, color: t.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MethodPill extends StatelessWidget {
  const _MethodPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: selected ? t.ink : t.sf2,
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
              // Center con widthFactor: la píldora mide lo que su texto.
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: context.text.labelLarge?.copyWith(
                    color: selected ? t.bg : t.ink,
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

class MoveRow extends StatelessWidget {
  const MoveRow({
    super.key,
    required this.move,
    required this.type,
    required this.first,
  });
  final PokemonMove move;
  final PokeType? type;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    // Nivel 0 en PokéAPI = lo aprende al evolucionar.
    final level = Text(switch ((move.method, move.level)) {
      (MoveLearnMethod.levelUp, 0) => l10n.moveOnEvolution,
      (MoveLearnMethod.levelUp, final level) => l10n.moveLevel(level),
      _ => '',
    }, style: context.text.labelMedium);
    final name = Text(move.displayName, style: context.text.labelLarge);
    final power = Text(
      move.power?.toString() ?? '-',
      textAlign: TextAlign.right,
      style: context.text.labelLarge?.copyWith(color: t.body),
    );
    // Con el texto del sistema agrandado (RNF-ACC-04) las cuatro columnas no
    // caben: el nombre va en su propia línea y debajo nivel, tipo y poder.
    // En una fila partía "Flamethrower" en sílabas y "Nv 100" en "12 / 0".
    // Hasta 130 % sigue en fila, con las columnas fijas creciendo con el texto.
    final scaler = MediaQuery.textScalerOf(context);
    final stacked = scaler.scale(10) > 13;
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: t.ln)),
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                name,
                const SizedBox(height: 4),
                Row(
                  children: [
                    level,
                    const SizedBox(width: Gaps.row),
                    if (type != null) TypeChip(type!, compact: true),
                    const Spacer(),
                    power,
                  ],
                ),
              ],
            )
          : Row(
              children: [
                SizedBox(width: scaler.scale(52), child: level),
                Expanded(child: name),
                if (type != null) TypeChip(type!, compact: true),
                SizedBox(width: scaler.scale(40), child: power),
              ],
            ),
    );
  }
}

class MovesEmpty extends StatelessWidget {
  const MovesEmpty({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Gaps.section),
    child: Text(context.l10n.movesEmpty, style: context.text.bodyMedium),
  );
}

/// Escala real: la parte visible del entrenador mide 1.6 m y la del Pokémon su
/// altura; un Joltik queda diminuto y un Wailord deja al entrenador pequeño.
class SizeSection extends ConsumerWidget {
  const SizeSection({super.key, required this.detail});
  final PokemonDetail detail;

  /// Estatura del entrenador de referencia, en metros.
  static const personMeters = 1.6;
  static const _areaHeight = 150.0;
  static const _drawHeight = 112.0;
  static const _ground = _areaHeight - 12;

  static const trainerKey = Key('size-trainer');
  static const pokemonKey = Key('size-pokemon');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final l10n = context.l10n;
    final meters = detail.heightMeters;
    if (meters == null) return const SizedBox.shrink();
    final s = detail.summary;
    final character =
        ref.watch(trainerProvider).value?.character ?? TrainerCharacter.red;
    final art = ArtSources(pokemonId: s.id, generationId: s.generationId);
    final url = art.urlFor(ArtMode.illustration)!;
    // Se mide el mismo archivo que dibuja PokemonArt, o el que guardó la base.
    final measured =
        ref
            .watch(mediaFileProvider((url: url, kind: MediaKind.art)))
            .value
            ?.path ??
        s.artworkFile ??
        s.spriteFile;
    final pokemonBox = measured == null
        ? wholeImage
        : ref.watch(visibleBoxProvider(measured)).value ?? wholeImage;
    final trainerBox = trainerVisibleFraction(character);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(l10n.detailSizeTitle),
        const SizedBox(height: Gaps.sibling),
        LayoutBuilder(
          builder: (context, box) {
            final layout = layoutSizes(
              trainerMeters: personMeters,
              trainerBox: trainerBox,
              pokemonMeters: meters,
              pokemonBox: pokemonBox,
              maxHeight: _drawHeight,
              width: box.maxWidth,
              ground: _ground,
            );
            final guides = [
              (personMeters, Alignment.centerLeft),
              (meters, Alignment.centerRight),
            ];
            return SizedBox(
              height: _areaHeight,
              child: Stack(
                children: [
                  for (final (m, side) in guides) ...[
                    Positioned(
                      left: 0,
                      right: 0,
                      top: _ground - m * layout.pixelsPerMeter,
                      child: CustomPaint(
                        size: const Size(double.infinity, 1),
                        painter: _GuidePainter(t.ln2),
                      ),
                    ),
                    // Cada cifra en su lado para que no se pisen; si la línea va
                    // pegada al suelo, la cifra sube por encima de ella.
                    Positioned(
                      left: 0,
                      right: 0,
                      top: m * layout.pixelsPerMeter < 20
                          ? _ground - m * layout.pixelsPerMeter - 18
                          : _ground - m * layout.pixelsPerMeter + 3,
                      child: Align(
                        alignment: side,
                        child: Text(
                          '${formatMeasure(context, m)} m',
                          style: context.text.labelMedium,
                        ),
                      ),
                    ),
                  ],
                  Positioned(
                    left: 0,
                    right: 0,
                    top: _ground,
                    child: Divider(color: t.ln2, height: 1),
                  ),
                  Positioned.fromRect(
                    key: trainerKey,
                    rect: layout.trainer,
                    child: TrainerSprite(
                      character: character,
                      size: layout.trainer.width,
                    ),
                  ),
                  Positioned.fromRect(
                    key: pokemonKey,
                    rect: layout.pokemon,
                    child: PokemonArt(
                      url: url,
                      size: layout.pokemon.width,
                      summary: s,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Text(
              l10n.detailSizeYou(formatMeasure(context, personMeters)),
              style: context.text.labelMedium?.copyWith(color: t.body),
            ),
            const Spacer(),
            Flexible(
              child: Text(
                l10n.detailSizePokemon(
                  s.localizedName(context.languageCode),
                  formatMeasure(context, meters),
                  formatMeasure(context, detail.weightKg ?? 0),
                ),
                textAlign: TextAlign.right,
                style: context.text.labelMedium?.copyWith(color: t.body),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _GuidePainter extends CustomPainter {
  const _GuidePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_GuidePainter old) => old.color != color;
}

class WhereLivesButton extends ConsumerWidget {
  const WhereLivesButton({super.key, required this.summary});
  final PokemonSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final generation = (ref.watch(generationsProvider).value ?? const [])
        .where((g) => g.id == summary.generationId)
        .firstOrNull;
    if (generation == null) return const SizedBox.shrink();
    final region = generation.regionName;
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: PokedexKey(
            label: l10n.detailWhereLives(region),
            kind: PokedexKeyKind.outline,
            onPressed: () => showRegionInCatalog(context, ref, generation.id),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.detailWhereLivesHint(region),
          textAlign: TextAlign.center,
          style: context.text.bodySmall,
        ),
      ],
    );
  }
}
