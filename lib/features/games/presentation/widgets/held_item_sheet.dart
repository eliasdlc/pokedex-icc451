import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../shared/l10n_x.dart';
import '../../domain/battle_items.dart';
import '../battle_labels.dart';

/// Elige el objeto que lleva un Pokémon; devuelve `Some(item)` y `null` si se cierra sin elegir.
Future<({HeldItem? item})?> showHeldItemSheet(
  BuildContext context, {
  required String pokemonName,
  required HeldItem? current,
}) => showModalBottomSheet<({HeldItem? item})>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _HeldItemSheet(pokemonName: pokemonName, current: current),
);

class _HeldItemSheet extends StatelessWidget {
  const _HeldItemSheet({required this.pokemonName, required this.current});

  final String pokemonName;
  final HeldItem? current;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(
          Gaps.screen,
          0,
          Gaps.screen,
          Gaps.section,
        ),
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.teamItemTitle(pokemonName),
              style: context.text.headlineMedium,
            ),
          ),
          const SizedBox(height: Gaps.sibling),
          for (final item in <HeldItem?>[null, ...HeldItem.values])
            _Option(
              item: item,
              selected: item == current,
              onTap: () => Navigator.pop(context, (item: item)),
            ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final HeldItem? item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final description = item == null ? null : heldItemDescription(l10n, item!);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? t.sf2 : t.sf,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.block),
          side: BorderSide(color: selected ? t.ac : t.ln),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.block),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(heldItemIcon(item), color: t.body),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          heldItemName(l10n, item),
                          style: context.text.titleMedium,
                        ),
                        if (description != null)
                          Text(description, style: context.text.bodyMedium),
                      ],
                    ),
                  ),
                  if (selected) Icon(Icons.check_circle, color: t.ac),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
