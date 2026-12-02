import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../shared/l10n_x.dart';
import '../../../shared/widgets/pokedex_key.dart';
import '../../pokedex/presentation/catalog/sheet_frame.dart';
import '../domain/trainer_identity.dart';
import 'profile_providers.dart';
import 'trainer_sprites.dart';

/// Nombre y personaje; lo usan la bienvenida y la hoja de editar de la ficha.
class TrainerForm extends StatelessWidget {
  const TrainerForm({
    super.key,
    required this.name,
    required this.character,
    required this.onCharacter,
    this.onSubmitted,
  });

  final TextEditingController name;
  final TrainerCharacter character;
  final ValueChanged<TrainerCharacter> onCharacter;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.block),
      borderSide: BorderSide(color: color, width: 1.5),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          maxLength: trainerNameMax,
          onSubmitted: (_) => onSubmitted?.call(),
          style: context.text.bodyLarge?.copyWith(color: t.ink),
          decoration: InputDecoration(
            labelText: l10n.trainerNameLabel,
            helperText: l10n.trainerNameHelp,
            filled: true,
            fillColor: t.sf,
            border: border(t.ln),
            enabledBorder: border(t.ln),
            focusedBorder: border(t.ac),
          ),
        ),
        const SizedBox(height: Gaps.sibling),
        Text(l10n.trainerCharacterLabel, style: context.text.titleSmall),
        const SizedBox(height: Gaps.sibling),
        Row(
          children: [
            for (final (i, c) in TrainerCharacter.values.indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _CharacterTile(
                  character: c,
                  selected: c == character,
                  onTap: () => onCharacter(c),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _CharacterTile extends StatelessWidget {
  const _CharacterTile({
    required this.character,
    required this.selected,
    required this.onTap,
  });

  final TrainerCharacter character;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final label = trainerLabel(context.l10n, character);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? t.acTinte : t.sf,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.block),
          side: BorderSide(
            color: selected ? t.ac : t.ln,
            width: selected ? 2.5 : 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.block),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: TrainerSprite(
                    character: character,
                    size: trainerSpriteSide,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.labelMedium?.copyWith(
                    color: selected ? t.acTexto : t.body,
                    fontWeight: selected ? FontWeight.w600 : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showTrainerSheet(BuildContext context) =>
    showCatalogSheet(context, (_) => const _TrainerSheet());

class _TrainerSheet extends ConsumerStatefulWidget {
  const _TrainerSheet();

  @override
  ConsumerState<_TrainerSheet> createState() => _TrainerSheetState();
}

class _TrainerSheetState extends ConsumerState<_TrainerSheet> {
  late final TrainerIdentity _saved =
      ref.read(trainerProvider).value ?? const TrainerIdentity();
  late final _name = TextEditingController(text: _saved.name ?? '')
    ..addListener(() => setState(() {}));
  late TrainerCharacter _character = _saved.character;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = validTrainerName(_name.text);
    if (name == null) return;
    await ref
        .read(trainerProvider.notifier)
        .save(TrainerIdentity(name: name, character: _character));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final valid = validTrainerName(_name.text) != null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SheetFrame(
        title: context.l10n.trainerEditTitle,
        body: TrainerForm(
          name: _name,
          character: _character,
          onCharacter: (c) => setState(() => _character = c),
          onSubmitted: valid ? _save : null,
        ),
        footer: SizedBox(
          width: double.infinity,
          child: PokedexKey(
            label: context.l10n.trainerSave,
            onPressed: valid ? _save : null,
          ),
        ),
      ),
    );
  }
}
