import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/audio/sound_effects.dart';
import '../../../core/connectivity/connectivity_state.dart';
import '../../../shared/l10n_x.dart';
import '../../../shared/layout/wide_layout.dart';
import '../../../shared/widgets/choice_pill.dart';
import '../../../shared/widgets/pokedex_header.dart';
import '../../../shared/widgets/type_chip.dart';
import '../../pokedex/domain/entities/poke_type.dart';
import '../../pokedex/domain/entities/pokemon_summary.dart';
import '../../pokedex/presentation/catalog/catalog_controller.dart'
    show generationsProvider, typesProvider;
import '../domain/team.dart';
import 'games_providers.dart';
import 'widgets/mini_sprite.dart';

/// Busca en todo lo guardado; el que aún no tiene detalle se descarga al elegirlo.
class TeamPickerScreen extends ConsumerStatefulWidget {
  const TeamPickerScreen({super.key});

  /// Espera máxima de una descarga antes de avisar que no se pudo.
  static const downloadWait = Duration(seconds: 15);

  @override
  ConsumerState<TeamPickerScreen> createState() => _TeamPickerScreenState();
}

class _TeamPickerScreenState extends ConsumerState<TeamPickerScreen> {
  String _query = '';
  int? _typeId;
  int? _generationId;
  final _downloading = <int>{};

  // Conserva lo escrito cuando el campo cambia de panel al girar.
  final _searchKey = GlobalKey();

  static String _fold(String s) => s
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u')
      .replaceAll('ü', 'u')
      .replaceAll('ñ', 'n');

  List<PokemonSummary> _filter(List<PokemonSummary> all) {
    final q = _fold(_query.trim().replaceAll('#', ''));
    return [
      for (final p in all)
        if ((_typeId == null || p.types.any((t) => t.id == _typeId)) &&
            (_generationId == null || p.generationId == _generationId) &&
            (q.isEmpty ||
                _fold(p.nameEs).contains(q) ||
                _fold(p.nameEn).contains(q) ||
                '${p.id}' == q))
          p,
    ];
  }

  Future<void> _pick(
    PokemonSummary p,
    Set<int> detailed, {
    required bool canDownload,
  }) async {
    final l10n = context.l10n;
    final name = p.localizedName(context.languageCode);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final team = ref.read(teamProvider).value ?? const <TeamMember>[];
    playSfx(ref, Sfx.tap);
    if (team.length >= TeamMember.maxSize) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.teamFull)));
      return;
    }
    if (team.any((m) => m.pokemonId == p.id) || _downloading.contains(p.id)) {
      return;
    }
    // Sin servicio la descarga no puede llegar: avisa ya en vez de esperar.
    if (!detailed.contains(p.id) && !canDownload) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.teamNeedsConnection(name))),
      );
      return;
    }
    if (!detailed.contains(p.id)) {
      setState(() => _downloading.add(p.id));
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.teamDownloading(name))),
      );
      try {
        await ref
            .read(syncServiceProvider)
            .ensureDetail(p.id)
            .timeout(TeamPickerScreen.downloadWait);
      } on Object {
        // Sin red o sin respuesta: abajo se comprueba si llegó el detalle.
      }
      final ok =
          (await ref.read(pokedexRepositoryProvider).watchDetailedIds().first)
              .contains(p.id);
      if (!mounted) return;
      setState(() => _downloading.remove(p.id));
      messenger.hideCurrentSnackBar();
      if (!ok) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.teamDownloadFailed(name))),
        );
        return;
      }
    }
    await ref.read(gamificationRepositoryProvider).saveTeam([
      ...team,
      TeamMember(pokemonId: p.id),
    ]);
    playSfx(ref, Sfx.item);
    messenger.showSnackBar(SnackBar(content: Text(l10n.teamAdded(name))));
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final all = ref.watch(pickerCatalogProvider).value ?? const [];
    final detailed = ref.watch(detailedIdsProvider).value ?? const <int>{};
    final team = ref.watch(teamProvider).value ?? const <TeamMember>[];
    final availability =
        ref.watch(availabilityProvider).value ?? ServiceAvailability.checking;
    final canDownload =
        availability != ServiceAvailability.offline &&
        availability != ServiceAvailability.serviceUnavailable;
    final inTeam = {for (final m in team) m.pokemonId};
    final types = ref.watch(typesProvider).value ?? const <PokeType>[];
    final generations = ref.watch(generationsProvider).value ?? const [];
    final shown = _filter(all);
    final filters = [
      TextField(
        key: _searchKey,
        decoration: InputDecoration(
          hintText: l10n.teamSearchHint,
          prefixIcon: const Icon(Icons.search),
        ),
        textInputAction: TextInputAction.search,
        onChanged: (v) => setState(() => _query = v),
      ),
      const SizedBox(height: 8),
      _PillRow(
        label: l10n.teamFilterAllTypes,
        selected: _typeId == null,
        onAll: () => setState(() => _typeId = null),
        pills: [
          for (final t in types)
            (
              t.localizedName(context.languageCode),
              _typeId == t.id,
              () => setState(() => _typeId = t.id),
            ),
        ],
      ),
      _PillRow(
        label: l10n.teamFilterAllGens,
        selected: _generationId == null,
        onAll: () => setState(() => _generationId = null),
        pills: [
          for (final g in generations)
            (
              l10n.teamGeneration(g.id),
              _generationId == g.id,
              () => setState(() => _generationId = g.id),
            ),
        ],
      ),
    ];
    Widget rows(EdgeInsets padding) => shown.isEmpty
        ? SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Text(l10n.teamNoResults, style: context.text.bodyLarge),
            ),
          )
        : SliverPadding(
            padding: padding,
            sliver: SliverList.builder(
              itemCount: shown.length,
              itemBuilder: (context, i) {
                final p = shown[i];
                return _PickRow(
                  pokemon: p,
                  inTeam: inTeam.contains(p.id),
                  hasDetail: detailed.contains(p.id),
                  downloading: _downloading.contains(p.id),
                  canDownload: canDownload,
                  onTap: () =>
                      unawaited(_pick(p, detailed, canDownload: canDownload)),
                );
              },
            ),
          );
    final header = PokedexHeader(
      title: l10n.teamPickerTitle,
      detail: l10n.battleMyTeamCount(team.length),
    );
    if (WideLayout.of(context)) {
      final pad = MediaQuery.paddingOf(context);
      // Acostado: los filtros a la izquierda y la lista al lado, como dos pantallas.
      return Scaffold(
        appBar: header,
        body: TwoPane(
          startWidth: MediaQuery.sizeOf(context).width * 0.42,
          start: ListView(
            padding: EdgeInsets.fromLTRB(
              WideLayout.start(context),
              Gaps.screen,
              Gaps.screen,
              Gaps.section + pad.bottom,
            ),
            children: filters,
          ),
          end: CustomScrollView(
            slivers: [
              rows(
                EdgeInsets.fromLTRB(
                  Gaps.screen,
                  Gaps.screen,
                  WideLayout.end(context),
                  pad.bottom + Gaps.section,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      appBar: header,
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              Gaps.screen,
              Gaps.screen,
              Gaps.screen,
              0,
            ),
            sliver: SliverList.list(
              children: [...filters, const SizedBox(height: 8)],
            ),
          ),
          rows(
            EdgeInsets.fromLTRB(
              Gaps.screen,
              0,
              Gaps.screen,
              MediaQuery.paddingOf(context).bottom + Gaps.section,
            ),
          ),
        ],
      ),
    );
  }
}

class _PillRow extends StatelessWidget {
  const _PillRow({
    required this.label,
    required this.selected,
    required this.onAll,
    required this.pills,
  });

  final String label;
  final bool selected;
  final VoidCallback onAll;
  final List<(String, bool, VoidCallback)> pills;

  @override
  Widget build(BuildContext context) => WideLayout.of(context)
      // En el panel angosto se ven todas: una fila que corre escondería la mitad.
      ? Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoicePill(label: label, selected: selected, onTap: onAll),
              for (final (text, on, tap) in pills)
                ChoicePill(label: text, selected: on, onTap: tap),
            ],
          ),
        )
      : SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              Center(
                child: ChoicePill(
                  label: label,
                  selected: selected,
                  onTap: onAll,
                ),
              ),
              for (final (text, on, tap) in pills)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Center(
                    child: ChoicePill(label: text, selected: on, onTap: tap),
                  ),
                ),
            ],
          ),
        );
}

class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.pokemon,
    required this.inTeam,
    required this.hasDetail,
    required this.downloading,
    required this.canDownload,
    required this.onTap,
  });

  final PokemonSummary pokemon;
  final bool inTeam;
  final bool hasDetail;
  final bool downloading;
  final bool canDownload;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final name = pokemon.localizedName(context.languageCode);
    final status = inTeam
        ? l10n.teamInTeam
        : hasDetail
        ? null
        : canDownload
        ? l10n.teamNeedsDownload
        : l10n.teamOfflineRow;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: t.sf,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.block),
          side: BorderSide(color: t.ln),
        ),
        child: Semantics(
          button: true,
          label: ['#${pokemon.id} $name', ?status].join(', '),
          excludeSemantics: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(Radii.block),
            onTap: inTeam ? null : onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    MiniSprite(pokemon, dimmed: !hasDetail && !inTeam),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.titleMedium,
                          ),
                          Text(
                            '#${pokemon.id}',
                            style: context.text.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    for (final type in pokemon.types)
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: TypeChip(type, compact: true),
                      ),
                    const SizedBox(width: 8),
                    if (downloading)
                      const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Icon(
                        inTeam
                            ? Icons.check_circle
                            : hasDetail
                            ? Icons.add_circle_outline
                            : canDownload
                            ? Icons.cloud_download_outlined
                            : Icons.cloud_off_outlined,
                        color: inTeam ? t.success : t.mute,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
