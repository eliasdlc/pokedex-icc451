import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/type_palette.dart';
import '../../../../core/connectivity/connectivity_state.dart';
import '../../../../shared/l10n_x.dart';
import '../../../../shared/widgets/pokedex_key.dart';
import '../../../../shared/widgets/type_chip.dart';
import '../../domain/entities/catalog_query.dart';
import '../../domain/entities/poke_type.dart';
import 'catalog_controller.dart';
import 'catalog_notices.dart';
import 'sheet_frame.dart';

Future<void> showFilterSheet(BuildContext context) =>
    showCatalogSheet(context, (_) => const _FilterSheet());

/// Orden y filtros en una sola hoja: todo se edita en un borrador y se aplica junto.
class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet();

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late CatalogQuery _draft = ref.read(catalogControllerProvider).query;

  void _edit(CatalogQuery next) => setState(() => _draft = next);

  void _setOrder(CatalogSort sort, bool ascending) =>
      _edit(_draft.copyWith(sort: sort, ascending: ascending));

  void _toggleType(int id) {
    final next = {..._draft.typeIds};
    next.contains(id) ? next.remove(id) : next.add(id);
    _edit(_draft.copyWith(typeIds: next));
  }

  /// Generación y región son la misma elección: tocar la elegida la quita.
  void _toggleGeneration(int id) => _edit(
    _draft.copyWith(generationId: () => _draft.generationId == id ? null : id),
  );

  bool _isOrder(CatalogSort sort, bool ascending) =>
      _draft.sort == sort && _draft.ascending == ascending;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = context.tokens;
    final lang = context.languageCode;
    final types = ref.watch(typesProvider).value ?? const <PokeType>[];
    final generations = ref.watch(generationsProvider).value ?? const [];
    final abilities = ref.watch(abilitiesProvider).value ?? const [];
    final sync = ref.watch(syncStateProvider).value ?? const SyncState();
    final count = ref.watch(catalogCountForProvider(_draft)).value;
    final clear = PokedexKey(
      label: l10n.clearFilters,
      kind: PokedexKeyKind.outline,
      // La búsqueda se queda: vive en el campo, no en esta hoja.
      onPressed: () => _edit(CatalogQuery(search: _draft.search)),
    );
    final apply = PokedexKey(
      label: count == null ? l10n.apply : l10n.navegacionSeeResults(count),
      onPressed: () {
        ref.read(catalogControllerProvider.notifier).apply(_draft);
        Navigator.pop(context);
      },
    );
    // Con texto grande las dos teclas lado a lado cortarían su etiqueta.
    final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;

    return SheetFrame(
      title: l10n.filterTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Eyebrow(l10n.navegacionSortTitle),
          _PillGrid([
            for (final (sort, ascending, label) in [
              (CatalogSort.number, true, l10n.navegacionSortNumberAsc),
              (CatalogSort.number, false, l10n.navegacionSortNumberDesc),
              (CatalogSort.name, true, l10n.navegacionSortNameAsc),
              (CatalogSort.name, false, l10n.navegacionSortNameDesc),
            ])
              _OrderPill(
                label: label,
                selected: _isOrder(sort, ascending),
                onTap: () => _setOrder(sort, ascending),
              ),
          ]),
          // Una estadística ordena de mayor a menor; tocarla otra vez invierte el sentido.
          Wrap(
            spacing: 8,
            children: [
              for (final (sort, name) in [
                (CatalogSort.total, l10n.total),
                (CatalogSort.attack, l10n.sortAttack),
                (CatalogSort.defense, l10n.sortDefense),
                (CatalogSort.speed, l10n.sortSpeed),
              ])
                _SheetChip(
                  label: name,
                  selected: _draft.sort == sort,
                  arrow: _draft.sort != sort
                      ? null
                      : _draft.ascending
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                  semanticSuffix: _draft.sort != sort
                      ? null
                      : _draft.ascending
                      ? l10n.ascending
                      : l10n.descending,
                  onTap: () => _setOrder(
                    sort,
                    _draft.sort == sort ? !_draft.ascending : false,
                  ),
                ),
            ],
          ),
          const SizedBox(height: Gaps.section),
          _Eyebrow(l10n.filterTypesSection),
          Wrap(
            spacing: 8,
            children: [
              for (final type in types)
                _TypeFilterChip(
                  type: type,
                  label: type.localizedName(lang),
                  selected: _draft.typeIds.contains(type.id),
                  onTap: () => _toggleType(type.id),
                ),
            ],
          ),
          const SizedBox(height: Gaps.section),
          _Eyebrow(l10n.generationLabel),
          Row(
            children: [
              for (final g in generations)
                Expanded(
                  child: _GenerationDot(
                    label: g.roman,
                    selected: _draft.generationId == g.id,
                    onTap: () => _toggleGeneration(g.id),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Gaps.sibling),
          _Eyebrow(l10n.regionLabel),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final g in generations) ...[
                  _SheetChip(
                    label: g.regionName,
                    selected: _draft.generationId == g.id,
                    onTap: () => _toggleGeneration(g.id),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: Gaps.section),
          _Eyebrow(l10n.abilityLabel),
          DropdownButtonFormField<int?>(
            // La llave lo rehace al limpiar: initialValue solo se lee una vez.
            key: ValueKey(_draft.abilityId),
            initialValue: _draft.abilityId,
            isExpanded: true,
            style: context.text.bodyMedium?.copyWith(color: t.ink),
            borderRadius: BorderRadius.circular(Radii.block),
            items: [
              DropdownMenuItem(value: null, child: Text(l10n.anyOption)),
              for (final a in abilities)
                DropdownMenuItem(
                  value: a.id,
                  child: Text(a.localizedName(lang)),
                ),
            ],
            onChanged: (id) => _edit(_draft.copyWith(abilityId: () => id)),
          ),
          const SizedBox(height: Gaps.sibling),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.favoritesOnly, style: context.text.labelLarge),
            value: _draft.favoritesOnly,
            onChanged: (v) => _edit(_draft.copyWith(favoritesOnly: v)),
          ),
          if (sync.isPartial) ...[
            const SizedBox(height: Gaps.sibling),
            InfoNotice(
              color: t.info,
              text: l10n.navegacionPartialNote(
                sync.localCount,
                sync.remoteTotal!,
              ),
            ),
          ],
        ],
      ),
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.navegacionSavedNote, style: context.text.bodySmall),
          const SizedBox(height: 8),
          if (stacked) ...[
            SizedBox(width: double.infinity, child: apply),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: clear),
          ] else
            Row(
              children: [
                Expanded(child: clear),
                const SizedBox(width: Gaps.sibling),
                Expanded(flex: 2, child: apply),
              ],
            ),
        ],
      ),
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Semantics(
      header: true,
      child: Text(
        text.toUpperCase(),
        style: context.text.labelMedium?.copyWith(
          color: context.tokens.body,
          letterSpacing: 0.72,
        ),
      ),
    ),
  );
}

class _PillGrid extends StatelessWidget {
  const _PillGrid(this.pills);
  final List<Widget> pills;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < pills.length; i += 2)
        Row(
          children: [
            Expanded(child: pills[i]),
            const SizedBox(width: 8),
            Expanded(
              child: i + 1 < pills.length ? pills[i + 1] : const SizedBox(),
            ),
          ],
        ),
    ],
  );
}

class _OrderPill extends StatelessWidget {
  const _OrderPill({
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
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.pill),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(minHeight: 42),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                // Acento como las demás elecciones de la hoja: en oscuro el
                // relleno de control casi no se distingue de la superficie.
                color: selected ? t.ac : t.sf,
                borderRadius: BorderRadius.circular(Radii.pill),
                border: selected ? null : Border.all(color: t.ln, width: 1.5),
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelLarge?.copyWith(
                  color: selected ? t.on : t.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Nueve caben en los 361 de ancho.
class _GenerationDot extends StatelessWidget {
  const _GenerationDot({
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
      label: '${context.l10n.generationLabel} $label',
      excludeSemantics: true,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Center(
            child: Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? t.ac : t.sf2,
                shape: BoxShape.circle,
              ),
              child: FittedBox(
                child: Text(
                  label,
                  maxLines: 1,
                  style: context.text.labelMedium?.copyWith(
                    color: selected ? t.on : t.ink,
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

/// Píldora de 34 con área táctil de 48; el texto crece hacia los lados, nunca se corta.
class _ChipShell extends StatelessWidget {
  const _ChipShell({
    required this.semantics,
    required this.selected,
    required this.fill,
    required this.onTap,
    required this.child,
  });

  final String semantics;
  final bool selected;
  final Color fill;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: semantics,
    excludeSemantics: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(Radii.pill),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Center(
          widthFactor: 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: 34),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class _SheetChip extends StatelessWidget {
  const _SheetChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.arrow,
    this.semanticSuffix,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? arrow;
  final String? semanticSuffix;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ink = selected ? t.on : t.ink;
    return _ChipShell(
      semantics: semanticSuffix == null ? label : '$label, $semanticSuffix',
      selected: selected,
      fill: selected ? t.ac : t.sf2,
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: context.text.labelLarge?.copyWith(color: ink)),
          if (arrow != null) ...[
            const SizedBox(width: 4),
            Icon(arrow, size: 16, color: ink),
          ],
        ],
      ),
    );
  }
}

/// Elegido se llena con el color del tipo y lleva una marca, no solo color.
class _TypeFilterChip extends StatelessWidget {
  const _TypeFilterChip({
    required this.type,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final PokeType type;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final hue = typeColor(type.slug);
    final ink = selected ? onType(type.slug) : t.ink;
    return _ChipShell(
      semantics: label,
      selected: selected,
      fill: selected ? hue : t.sf2,
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selected)
            Icon(Icons.check_rounded, size: 16, color: ink)
          else
            TypeIcon(slug: type.slug, size: 16, color: hue),
          const SizedBox(width: 6),
          Text(label, style: context.text.labelLarge?.copyWith(color: ink)),
        ],
      ),
    );
  }
}
