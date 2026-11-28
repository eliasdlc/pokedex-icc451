import 'package:flutter/material.dart';

import '../../../../shared/widgets/game_dialog_box.dart';

/// Revela el mensaje palabra por palabra: así lo ya mostrado no cambia de renglón.
/// Mide dos renglones como mínimo para que los botones no salten.
class BattleDialog extends StatefulWidget {
  const BattleDialog({
    super.key,
    required this.message,
    this.reduceMotion = false,
    this.showArrow = false,
  });

  final String message;
  final bool reduceMotion;

  final bool showArrow;

  static const _perWord = Duration(milliseconds: 110);

  static Duration revealTime(String message) =>
      _perWord * message.split(' ').length;

  @override
  State<BattleDialog> createState() => _BattleDialogState();
}

class _BattleDialogState extends State<BattleDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: BattleDialog.revealTime(widget.message),
  );

  @override
  void initState() {
    super.initState();
    _restart();
  }

  @override
  void didUpdateWidget(BattleDialog old) {
    super.didUpdateWidget(old);
    if (old.message != widget.message) _restart();
  }

  void _restart() {
    _controller.duration = BattleDialog.revealTime(widget.message);
    if (widget.reduceMotion) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = widget.message.split(' ');
    return Semantics(
      // Los lectores de pantalla leen el mensaje entero, no cada palabra.
      liveRegion: true,
      label: widget.message,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 98),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final shown = widget.reduceMotion
                ? words.length
                : (_controller.value * words.length).ceil().clamp(
                    1,
                    words.length,
                  );
            return GameDialogBox(
              text: words.take(shown).join(' '),
              showArrow: widget.showArrow,
            );
          },
        ),
      ),
    );
  }
}
