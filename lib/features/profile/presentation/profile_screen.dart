import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/l10n_x.dart';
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Gaps.screen,
          Gaps.screen,
          Gaps.screen,
          Gaps.navClearance,
        ),
        children: [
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
          const SizedBox(height: Gaps.section),
          Text(l10n.achievementsTitle, style: context.text.titleMedium),
          const SizedBox(height: Gaps.sibling),
          for (final progress in achievements) ...[
            AchievementTile(progress: progress),
            const SizedBox(height: Gaps.sibling),
          ],
        ],
      ),
    );
  }
}
