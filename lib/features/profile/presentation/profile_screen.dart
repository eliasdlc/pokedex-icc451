import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/l10n_x.dart';
import '../../../shared/layout/wide_layout.dart';
import '../../../shared/widgets/pokedex_header.dart';
import '../../../shared/widgets/pokedex_key.dart';
import '../../games/presentation/games_providers.dart';
import '../../settings/presentation/settings_screen.dart';
import 'achievement_tile.dart';
import 'profile_providers.dart';
import 'trainer_card.dart';
import 'trainer_form.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final profile = ref.watch(trainerProfileProvider);
    final achievements = ref.watch(achievementsProvider).value ?? const [];
    return Scaffold(
      appBar: PokedexHeader(
        title: l10n.baseNavProfile,
        detail: profile.name,
        actions: [
          HeaderKey(
            icon: HeaderIcon.settings,
            tooltip: l10n.navSettings,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, box) {
          final bottom = WideLayout.navClearance(context);
          final trainer = [
            Center(
              child: GestureDetector(
                onTap: () => showTrainerSheet(context),
                child: TrainerCard(profile: profile),
              ),
            ),
            const SizedBox(height: Gaps.sibling),
            PokedexKey(
              label: l10n.trainerEdit,
              kind: PokedexKeyKind.outline,
              onPressed: () => showTrainerSheet(context),
            ),
          ];
          final medals = [
            Text(l10n.achievementsTitle, style: context.text.titleMedium),
            const SizedBox(height: Gaps.sibling),
            for (final progress in achievements) ...[
              AchievementTile(progress: progress),
              const SizedBox(height: Gaps.sibling),
            ],
          ];
          if (!WideLayout.fits(box)) {
            return ListView(
              padding: EdgeInsets.fromLTRB(
                Gaps.screen,
                Gaps.screen,
                Gaps.screen,
                bottom,
              ),
              children: [
                ...trainer,
                const SizedBox(height: Gaps.section),
                ...medals,
              ],
            );
          }
          // Horizontal: la ficha de entrenador a la izquierda y los logros al lado.
          return TwoPane(
            startWidth: box.maxWidth / 2,
            start: ListView(
              padding: EdgeInsets.fromLTRB(
                WideLayout.start(context),
                Gaps.screen,
                Gaps.screen,
                bottom,
              ),
              children: trainer,
            ),
            end: ListView(
              padding: EdgeInsets.fromLTRB(
                Gaps.screen,
                Gaps.screen,
                Gaps.screen + MediaQuery.paddingOf(context).right,
                bottom,
              ),
              children: medals,
            ),
          );
        },
      ),
    );
  }
}
