import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/l10n_x.dart';
import '../../../shared/widgets/pokedex_header.dart';
import '../domain/region_info.dart';
import 'region_card.dart';
import 'region_screen.dart';
import 'regions_providers.dart';

class RegionsScreen extends StatelessWidget {
  const RegionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PokedexHeader(title: context.l10n.regionsTitle),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          Gaps.screen,
          Gaps.screen,
          Gaps.screen,
          Gaps.navClearance,
        ),
        itemCount: regions.length,
        separatorBuilder: (_, _) => const SizedBox(height: Gaps.sibling),
        itemBuilder: (context, i) => _SavedRegionCard(region: regions[i]),
      ),
    );
  }
}

class _SavedRegionCard extends ConsumerWidget {
  const _SavedRegionCard({required this.region});
  final RegionInfo region;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(regionSavedCountProvider(region.generationId));
    return RegionCard(
      region: region,
      saved: saved.value ?? 0,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => RegionScreen(region: region)),
      ),
    );
  }
}
