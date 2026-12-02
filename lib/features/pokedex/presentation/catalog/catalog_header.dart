import 'package:flutter/material.dart';

import '../../../../app/theme/app_tokens.dart';
import '../../../../shared/l10n_x.dart';
import '../widgets/control_fill.dart';

class CatalogSearchField extends StatelessWidget {
  const CatalogSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
    this.enabled = true,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.pill),
      borderSide: BorderSide(color: color, width: 1.5),
    );
    return SizedBox(
      height: 48,
      child: TextField(
        controller: controller,
        enabled: enabled,
        textInputAction: TextInputAction.search,
        textAlignVertical: TextAlignVertical.center,
        style: context.text.bodyMedium?.copyWith(color: t.ink),
        decoration: InputDecoration(
          hintText: l10n.searchHint,
          hintStyle: context.text.bodyMedium?.copyWith(color: t.mute),
          filled: true,
          fillColor: t.sf,
          isDense: true,
          contentPadding: EdgeInsets.zero,
          prefixIcon: Icon(Icons.search, size: 20, color: t.mute),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: l10n.clearFilters,
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: onClear,
                ),
          border: border(t.ln),
          enabledBorder: border(t.ln),
          disabledBorder: border(t.ln),
          focusedBorder: border(t.ac),
        ),
        onChanged: onChanged,
      ),
    );
  }
}

/// Tecla cuadrada de 48 junto al buscador; el número dice cuántos filtros hay puestos.
class FilterButton extends StatelessWidget {
  const FilterButton({super.key, required this.active, required this.onTap});

  final int active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    final enabled = onTap != null;
    final label = active == 0
        ? l10n.filterButton
        : l10n.filterButtonActive(active);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Material(
          color: controlFill(context).withValues(alpha: enabled ? 1 : 0.35),
          borderRadius: BorderRadius.circular(Radii.block),
          child: InkWell(
            borderRadius: BorderRadius.circular(Radii.block),
            onTap: onTap,
            child: SizedBox.square(
              dimension: 48,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 22,
                    color: onControlFill(context),
                  ),
                  if (active > 0)
                    Positioned(
                      top: -6,
                      right: -6,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 20,
                          minHeight: 20,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: t.ac,
                          borderRadius: BorderRadius.circular(Radii.pill),
                          border: Border.all(color: t.bg, width: 2),
                        ),
                        child: Text(
                          '$active',
                          // El contador no crece con el texto del sistema: lo dice la semántica.
                          textScaler: TextScaler.noScaling,
                          style: context.text.labelSmall?.copyWith(
                            color: t.on,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
