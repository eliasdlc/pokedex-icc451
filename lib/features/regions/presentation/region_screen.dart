import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../core/config/app_config.dart';
import '../../../core/utils/debouncer.dart';
import '../../../shared/l10n_x.dart';
import '../../../shared/widgets/pokedex_header.dart';
import '../../../shared/widgets/state_message.dart';
import '../../pokedex/presentation/detail/detail_screen.dart';
import '../../pokedex/presentation/widgets/pokemon_list_card.dart';
import '../domain/region_info.dart';
import 'region_card.dart';
import 'region_map.dart';
import 'regions_providers.dart';

class RegionScreen extends ConsumerStatefulWidget {
  const RegionScreen({super.key, required this.region});

  final RegionInfo region;

  @override
  ConsumerState<RegionScreen> createState() => _RegionScreenState();
}

class _RegionScreenState extends ConsumerState<RegionScreen> {
  final _debouncer = Debouncer(AppConfig.searchDebounce);
  String _search = '';

  @override
  void dispose() {
    _debouncer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final region = widget.region;
    final saved =
        ref.watch(regionSavedCountProvider(region.generationId)).value ?? 0;
    final pokemon = ref.watch(
      regionPokemonProvider((
        generationId: region.generationId,
        search: _search,
      )),
    );
    return Scaffold(
      appBar: PokedexHeader(title: region.name),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(Gaps.screen),
            sliver: SliverList.list(
              children: [
                RegionMapHeader(region: region),
                const SizedBox(height: Gaps.sibling),
                RegionCard(region: region, saved: saved),
                const SizedBox(height: Gaps.sibling),
                _Progress(region: region, saved: saved),
                const SizedBox(height: Gaps.sibling),
                _SearchField(
                  onChanged: (text) => _debouncer.run(
                    () => setState(() => _search = text.trim()),
                  ),
                ),
                const SizedBox(height: Gaps.sibling),
              ],
            ),
          ),
          ...pokemon.when(
            data: (list) => list.isEmpty
                ? [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: StateMessage(
                        icon: Icons.search_off,
                        title: _search.isEmpty
                            ? l10n.perfilRegionEmptyTitle
                            : l10n.emptyResultsTitle,
                        body: _search.isEmpty
                            ? l10n.perfilRegionEmptyBody
                            : l10n.emptyResultsBody,
                      ),
                    ),
                  ]
                : [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        Gaps.screen,
                        0,
                        Gaps.screen,
                        Gaps.navClearance,
                      ),
                      sliver: SliverList.separated(
                        itemCount: list.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: Gaps.sibling),
                        itemBuilder: (context, i) => PokemonListCard(
                          pokemon: list[i],
                          onTap: () => DetailScreen.open(context, list[i].id),
                        ),
                      ),
                    ),
                  ],
            loading: () => const [SliverToBoxAdapter(child: SizedBox())],
            error: (e, _) => [
              SliverFillRemaining(
                hasScrollBody: false,
                child: StateMessage(
                  icon: Icons.error_outline,
                  title: l10n.errorTitle,
                  body: l10n.errorBody,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.region, required this.saved});

  final RegionInfo region;
  final int saved;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final percent = region.savedPercent(saved);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n.perfilRegionProgress(saved, region.size),
                style: context.text.labelLarge,
              ),
            ),
            Text(
              '$percent %',
              style: context.text.labelLarge?.copyWith(
                color: t.acTexto,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: percent / 100,
            minHeight: 6,
            backgroundColor: t.sf2,
            color: t.ac,
          ),
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    OutlineInputBorder border() => OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.pill),
      borderSide: BorderSide(color: t.ln, width: 1.5),
    );
    return SizedBox(
      height: 48,
      child: TextField(
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: context.text.bodyMedium?.copyWith(color: t.ink),
        decoration: InputDecoration(
          hintText: context.l10n.searchHint,
          hintStyle: context.text.bodyMedium?.copyWith(color: t.mute),
          prefixIcon: Icon(Icons.search, size: 20, color: t.ink),
          filled: true,
          fillColor: t.sf,
          contentPadding: EdgeInsets.zero,
          border: border(),
          enabledBorder: border(),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Radii.pill),
            borderSide: BorderSide(color: t.ac, width: 1.5),
          ),
        ),
      ),
    );
  }
}
