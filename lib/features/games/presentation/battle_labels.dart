import 'package:flutter/material.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../domain/battle_items.dart';
import '../domain/battle_modes.dart';

String heldItemName(AppLocalizations l10n, HeldItem? item) => switch (item) {
  null => l10n.battleItemNone,
  HeldItem.oranBerry => l10n.battleItemOranBerry,
  HeldItem.sitrusBerry => l10n.battleItemSitrusBerry,
  HeldItem.leftovers => l10n.battleItemLeftovers,
  HeldItem.focusSash => l10n.battleItemFocusSash,
  HeldItem.choiceBand => l10n.battleItemChoiceBand,
};

String heldItemDescription(AppLocalizations l10n, HeldItem item) =>
    switch (item) {
      HeldItem.oranBerry => l10n.battleItemOranBerryDesc,
      HeldItem.sitrusBerry => l10n.battleItemSitrusBerryDesc,
      HeldItem.leftovers => l10n.battleItemLeftoversDesc,
      HeldItem.focusSash => l10n.battleItemFocusSashDesc,
      HeldItem.choiceBand => l10n.battleItemChoiceBandDesc,
    };

IconData heldItemIcon(HeldItem? item) => switch (item) {
  null => Icons.block,
  HeldItem.oranBerry || HeldItem.sitrusBerry => Icons.spa_outlined,
  HeldItem.leftovers => Icons.restaurant_outlined,
  HeldItem.focusSash => Icons.shield_outlined,
  HeldItem.choiceBand => Icons.fitness_center,
};

String bagItemName(AppLocalizations l10n, BagItem item) => switch (item) {
  BagItem.potion => l10n.battleBagPotion,
  BagItem.superPotion => l10n.battleBagSuperPotion,
  BagItem.hyperPotion => l10n.battleBagHyperPotion,
  BagItem.revive => l10n.battleBagRevive,
  BagItem.fullRestore => l10n.battleBagFullRestore,
};

String bagItemDescription(AppLocalizations l10n, BagItem item) =>
    switch (item) {
      BagItem.potion => l10n.battleBagPotionDesc,
      BagItem.superPotion => l10n.battleBagSuperPotionDesc,
      BagItem.hyperPotion => l10n.battleBagHyperPotionDesc,
      BagItem.revive => l10n.battleBagReviveDesc,
      BagItem.fullRestore => l10n.battleBagFullRestoreDesc,
    };

String difficultyName(AppLocalizations l10n, Difficulty d) => switch (d) {
  Difficulty.easy => l10n.battleDifficultyEasy,
  Difficulty.normal => l10n.battleDifficultyNormal,
  Difficulty.hard => l10n.battleDifficultyHard,
};

String modeTitle(AppLocalizations l10n, BattleMode m) => switch (m) {
  BattleMode.quick => l10n.battleModeQuick,
  BattleMode.team => l10n.battleModeTeam,
  BattleMode.tournament => l10n.battleModeTournament,
  BattleMode.league => l10n.battleModeLeague,
};

String modeBody(AppLocalizations l10n, BattleMode m) => switch (m) {
  BattleMode.quick => l10n.battleModeQuickBody,
  BattleMode.team => l10n.battleModeTeamBody,
  BattleMode.tournament => l10n.battleModeTournamentBody,
  BattleMode.league => l10n.battleModeLeagueBody,
};

IconData modeIcon(BattleMode m) => switch (m) {
  BattleMode.quick => Icons.bolt_outlined,
  BattleMode.team => Icons.groups_outlined,
  BattleMode.tournament => Icons.emoji_events_outlined,
  BattleMode.league => Icons.workspace_premium_outlined,
};

/// "Ronda 2 de 3", "Alto Mando 1 de 4" o "Campeón de la Liga"; null en un combate único.
String? stageLabel(AppLocalizations l10n, BattleRun run) {
  if (run.stageCount == 1) return null;
  final n = run.stage + 1;
  if (run.mode == BattleMode.league) {
    return n == run.stageCount
        ? l10n.battleLeagueChampion
        : l10n.battleLeagueElite(n, run.stageCount - 1);
  }
  return l10n.battleRound(n, run.stageCount);
}
