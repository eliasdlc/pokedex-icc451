import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/di/providers.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/connectivity/connectivity_state.dart';
import '../../../../core/utils/debouncer.dart';
import '../../../../shared/l10n_x.dart';
import '../../../../shared/layout/wide_layout.dart';
import '../../../../shared/widgets/pokedex_header.dart';
import '../../../../shared/widgets/state_message.dart';
import '../detail/detail_screen.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/pokedex_entry_view.dart';
import '../widgets/pokemon_list_card.dart';
import 'catalog_controller.dart';
import 'catalog_header.dart';
import 'catalog_notices.dart';
import 'filter_sheet.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  final _debouncer = Debouncer(AppConfig.searchDebounce);
  final _search = TextEditingController();
  final _scroll = ScrollController();

  /// La búsqueda restaurada no pisa lo que la persona ya escribió.
  bool _typed = false;

  /// Buscar en horizontal. null la deja abierta mientras haya texto escrito.
  bool? _searchOpen;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scroll.position.extentAfter < 600) {
      final loaded = ref.read(catalogItemsProvider).value?.length ?? 0;
      ref.read(catalogControllerProvider.notifier).loadMore(loaded);
    }
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    ref.read(catalogControllerProvider.notifier).search('');
    setState(() {});
  }

  void _onSearchChanged(String text) {
    setState(() => _typed = true);
    _debouncer.run(
      () => ref.read(catalogControllerProvider.notifier).search(text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // La búsqueda guardada llega tras el primer cuadro: se copia al campo una vez.
    ref.listen(catalogControllerProvider.select((v) => v.query.search), (
      _,
      search,
    ) {
      if (!_typed && _search.text != search) {
        setState(() => _search.text = search);
      }
    });
    final view = ref.watch(catalogControllerProvider);
    final items = ref.watch(catalogItemsProvider);
    final count = ref.watch(catalogCountProvider).value;
    final indicator = ref.watch(indicatorProvider);
    final sync = ref.watch(syncStateProvider).value ?? const SyncState();
    final t = context.tokens;

    final online = indicator.origin == DataOrigin.liveAndLocal;
    // Base vacía y sin red: no hay nada que buscar ni que ordenar todavía.
    final noData = (items.value?.isEmpty ?? false) && sync.localCount == 0;
    final controlsOff = noData && !online;
    final wide = WideLayout.of(context);
    final selected = ref.watch(catalogSelectionProvider);
    // De pie también se recuerda: al acostar el teléfono la rueda abre en ese Pokémon.
    void open(int id) {
      ref.read(catalogSelectionProvider.notifier).select(id);
      DetailScreen.open(context, id);
    }

    final searchRow = Row(
      children: [
        Expanded(
          child: CatalogSearchField(
            controller: _search,
            enabled: !controlsOff,
            onChanged: _onSearchChanged,
            onClear: _clearSearch,
          ),
        ),
        const SizedBox(width: 8),
        FilterButton(
          active: view.query.activeCount,
          onTap: controlsOff ? null : () => showFilterSheet(context),
        ),
      ],
    );
    final entries = items.value;
    if (wide) {
      final searchOpen = _searchOpen ?? _search.text.isNotEmpty;
      return Scaffold(
        appBar: PokedexHeader(
          title: l10n.appTitle,
          detail: entries == null || entries.isEmpty
              ? null
              : l10n.entryNumber(
                  shownEntry(entries, selected).id.toString().padLeft(4, '0'),
                ),
        ),
        body: items.when(
          data: (list) => list.isEmpty
              ? Padding(
                  padding: WideLayout.inset(context),
                  child: Column(
                    children: [
                      if (searchOpen || view.query.hasFilters)
                        SizedBox(
                          width: PokedexEntryView.wheelWidth + 60,
                          child: searchRow,
                        ),
                      Expanded(
                        child: _empty(
                          context,
                          view,
                          sync,
                          online,
                          indicator.status,
                        ),
                      ),
                    ],
                  ),
                )
              : PokedexEntryView(
                  items: list,
                  selection: catalogSelectionProvider,
                  search: searchRow,
                  searchOpen: searchOpen,
                  onSearch: () => setState(() => _searchOpen = !searchOpen),
                  onNearEnd: () => ref
                      .read(catalogControllerProvider.notifier)
                      .loadMore(list.length),
                ),
          loading: () => const SizedBox.shrink(),
          error: (e, _) => StateMessage(
            icon: Icons.error_outline,
            title: l10n.errorTitle,
            body: l10n.errorBody,
            action: () => ref.invalidate(catalogItemsProvider),
            actionLabel: l10n.retryNow,
          ),
        ),
      );
    }

    final list = RefreshIndicator(
      color: t.ac,
      onRefresh: () => ref.read(syncServiceProvider).refresh(manual: true),
      child: CustomScrollView(
        controller: _scroll,
        // Los sprites sobresalen de su tarjeta: nada los recorta.
        clipBehavior: Clip.none,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Gaps.screen,
                Gaps.screen,
                Gaps.screen,
                Gaps.sibling,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: CatalogSearchField(
                          controller: _search,
                          enabled: !controlsOff,
                          onChanged: _onSearchChanged,
                          onClear: _clearSearch,
                        ),
                      ),
                      const SizedBox(width: Gaps.sibling),
                      FilterButton(
                        active: view.query.activeCount,
                        onTap: controlsOff
                            ? null
                            : () => showFilterSheet(context),
                      ),
                    ],
                  ),
                  if (count != null && !controlsOff)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l10n.resultsCount(count),
                        style: context.text.labelMedium,
                      ),
                    ),
                  if (indicator.status == IndicatorStatus.serviceUnavailable &&
                      !noData) ...[
                    const SizedBox(height: Gaps.sibling),
                    ApiDownCard(onRetry: _retrySync),
                  ] else if (!online && sync.isPartial) ...[
                    const SizedBox(height: Gaps.sibling),
                    InfoNotice(
                      color: t.warning,
                      text: l10n.partialCatalog(
                        sync.localCount,
                        sync.remoteTotal!,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          ...items.when(
            data: (list) {
              if (list.isEmpty) {
                return [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _empty(
                      context,
                      view,
                      sync,
                      online,
                      indicator.status,
                    ),
                  ),
                ];
              }
              return [
                _CardList(
                  itemCount: list.length,
                  itemBuilder: (context, i) => PokemonListCard(
                    pokemon: list[i],
                    onTap: () => open(list[i].id),
                  ),
                ),
              ];
            },
            // Esqueleto con la forma de las tarjetas, no un spinner.
            loading: () => [
              _CardList(
                itemCount: 6,
                itemBuilder: (_, _) => const _CardSkeleton(),
              ),
            ],
            error: (e, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: StateMessage(
                  icon: Icons.error_outline,
                  title: l10n.errorTitle,
                  body: l10n.errorBody,
                  action: () => ref.invalidate(catalogItemsProvider),
                  actionLabel: l10n.retryNow,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: PokedexHeader(
        title: l10n.appTitle,
        detail: indicator.remoteTotal == null
            ? null
            : l10n.headerSaved(
                indicator.localCount,
                '${indicator.remoteTotal}',
              ),
      ),
      body: list,
    );
  }

  Future<void> _retrySync() =>
      ref.read(syncServiceProvider).refresh(manual: true);

  Widget _empty(
    BuildContext context,
    CatalogViewState view,
    SyncState sync,
    bool online,
    IndicatorStatus status,
  ) {
    final l10n = context.l10n;
    if (sync.localCount == 0) {
      if (online) {
        return StateMessage(
          icon: Icons.downloading,
          title: l10n.emptyFirstLoadTitle,
          body: l10n.emptyFirstLoadBody,
        );
      }
      // Hay red pero PokéAPI no responde: pedir "Internet" aquí sería mentir.
      if (status == IndicatorStatus.serviceUnavailable) {
        return EmptyStateView(
          icon: Icons.warning_amber_rounded,
          title: l10n.navegacionApiDownTitle,
          body: l10n.emptyApiDownBody,
          primaryLabel: l10n.navegacionRetry,
          onPrimary: _retrySync,
        );
      }
      return EmptyStateView(
        icon: Icons.cloud_off_outlined,
        title: l10n.navegacionEmptyDbTitle,
        body: l10n.navegacionEmptyDbBody,
        primaryLabel: l10n.navegacionRetry,
        onPrimary: _retrySync,
        secondaryLabel: l10n.navegacionCheckConnection,
        onSecondary: () => ref.read(connectivityServiceProvider).recheck(),
      );
    }
    return StateMessage(
      icon: Icons.search_off,
      title: l10n.emptyResultsTitle,
      body: l10n.emptyResultsBody,
      action: view.query.hasFilters
          ? () => ref.read(catalogControllerProvider.notifier).clearFilters()
          : null,
      actionLabel: l10n.clearFilters,
    );
  }
}

/// `itemExtent` fijo: Flutter no mide cada tarjeta.
class _CardList extends StatelessWidget {
  const _CardList({required this.itemCount, required this.itemBuilder});

  final int itemCount;
  final NullableIndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        Gaps.screen,
        0,
        Gaps.screen,
        Gaps.navClearance,
      ),
      sliver: SliverFixedExtentList.builder(
        itemExtent: PokemonListCard.extentOf(context),
        itemCount: itemCount,
        itemBuilder: (context, i) => Padding(
          padding: const EdgeInsets.only(bottom: PokemonListCard.gap),
          child: itemBuilder(context, i),
        ),
      ),
    );
  }
}

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 16),
    child: SkeletonBox(radius: 24),
  );
}
