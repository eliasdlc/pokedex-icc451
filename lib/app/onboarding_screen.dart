import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/profile/domain/trainer_identity.dart';
import '../features/profile/presentation/profile_providers.dart';
import '../features/profile/presentation/trainer_form.dart';
import '../shared/l10n_x.dart';
import '../shared/widgets/pixel_icon.dart';
import '../shared/widgets/pokedex_header.dart';
import '../shared/widgets/pokedex_key.dart';
import 'di/providers.dart';
import 'theme/app_tokens.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _pageCount = 4;

  final _pages = PageController();
  late final _name = TextEditingController()
    ..addListener(() => setState(() {}));
  TrainerCharacter _character = TrainerCharacter.red;
  int _page = 0;

  bool get _last => _page == _pageCount - 1;

  @override
  void dispose() {
    _pages.dispose();
    _name.dispose();
    super.dispose();
  }

  void _skip() => ref.read(settingsProvider.notifier).completeOnboarding();

  Future<void> _finish() async {
    final name = validTrainerName(_name.text);
    if (name == null) return;
    await ref
        .read(trainerProvider.notifier)
        .save(TrainerIdentity(name: name, character: _character));
    await ref.read(settingsProvider.notifier).completeOnboarding();
  }

  void _next() => _pages.nextPage(
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final slides = [
      (
        const PixelIcon(kind: PixelIconKind.pokedex, scale: 6),
        l10n.navegacionOnb1Title,
        l10n.navegacionOnb1Body,
      ),
      (
        Icon(Icons.wifi_tethering, size: 80, color: context.tokens.ac),
        l10n.onbTitle2,
        l10n.onbBody2,
      ),
      (
        const PixelIcon(kind: PixelIconKind.play, scale: 6),
        l10n.navegacionOnb3Title,
        l10n.navegacionOnb3Body,
      ),
    ];
    return Scaffold(
      body: Column(
        children: [
          // "Saltar" conserva su sitio, invisible, en la última página.
          Visibility(
            visible: !_last,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: PokedexHeader.float(
              showLens: false,
              actions: [
                HeaderTextKey(label: l10n.navegacionSkip, onPressed: _skip),
              ],
            ),
          ),
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (i) => setState(() => _page = i),
              children: [
                for (final (art, title, body) in slides)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Gaps.screen,
                    ),
                    child: _OnboardingPage(art: art, title: title, body: body),
                  ),
                _TrainerPage(
                  name: _name,
                  character: _character,
                  onCharacter: (c) => setState(() => _character = c),
                  onSubmitted: _finish,
                ),
              ],
            ),
          ),
          _PageDots(current: _page, count: _pageCount),
          const SizedBox(height: Gaps.section),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(
              Gaps.screen,
              0,
              Gaps.screen,
              Gaps.section,
            ),
            child: SizedBox(
              width: double.infinity,
              child: PokedexKey(
                label: _last ? l10n.getStarted : l10n.baseContinue,
                // Sin un nombre válido la última tecla queda apagada.
                onPressed: !_last
                    ? _next
                    : validTrainerName(_name.text) == null
                    ? null
                    : _finish,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.art,
    required this.title,
    required this.body,
  });

  final Widget art;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          height: 200,
          child: Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                width: 240,
                height: 36,
                decoration: BoxDecoration(
                  color: t.sf2,
                  borderRadius: BorderRadius.circular(Radii.pill),
                ),
              ),
              Padding(padding: const EdgeInsets.only(bottom: 12), child: art),
            ],
          ),
        ),
        const SizedBox(height: Gaps.section),
        Text(
          title,
          textAlign: TextAlign.center,
          style: context.text.headlineMedium,
        ),
        const SizedBox(height: Gaps.sibling),
        Text(body, textAlign: TextAlign.center, style: context.text.bodyLarge),
      ],
    );
  }
}

class _TrainerPage extends StatelessWidget {
  const _TrainerPage({
    required this.name,
    required this.character,
    required this.onCharacter,
    required this.onSubmitted,
  });

  final TextEditingController name;
  final TrainerCharacter character;
  final ValueChanged<TrainerCharacter> onCharacter;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Con el teclado abierto o texto grande la página se desplaza en vez de desbordarse.
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: Gaps.screen),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.trainerPageTitle,
                textAlign: TextAlign.center,
                style: context.text.headlineMedium,
              ),
              const SizedBox(height: Gaps.sibling),
              Text(
                l10n.trainerPageBody,
                textAlign: TextAlign.center,
                style: context.text.bodyLarge,
              ),
              const SizedBox(height: Gaps.section),
              TrainerForm(
                name: name,
                character: character,
                onCharacter: onCharacter,
                onSubmitted: onSubmitted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({required this.current, required this.count});

  final int current;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      label: context.l10n.navegacionOnbPage(current + 1, count),
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.all(3),
              width: i == current ? 22 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == current ? t.ac : t.mute,
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
            ),
        ],
      ),
    );
  }
}
