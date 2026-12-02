import 'dart:math';

import '../../pokedex/domain/entities/poke_type.dart';
import '../../pokedex/domain/entities/pokemon_summary.dart';
import '../../pokedex/domain/repositories/pokedex_repository.dart';
import 'battle_engine.dart';
import 'battle_items.dart';
import 'battle_modes.dart';
import 'battle_session.dart';
import 'rival_team.dart';
import 'team.dart';

/// Arma los equipos de un combate con detalle de la base local.
class BattleSetup {
  BattleSetup._({
    required this.engine,
    required PokedexRepository repository,
    required Map<int, PokeType> types,
    required Random random,
    this.requestDetail,
  }) : _repository = repository,
       _types = types,
       _random = random,
       _builder = RivalTeamBuilder(random: random);

  /// Lee la tabla de tipos de la base: el combate no necesita red.
  static Future<BattleSetup> create({
    required PokedexRepository repository,
    required BattleEngine Function(Map<(int, int), int> efficacy) engineFor,
    Future<void> Function(int pokemonId)? requestDetail,
    Random? random,
  }) async {
    final efficacy = await repository.typeEfficacy();
    final types = await repository.watchTypes().first;
    final rng = random ?? Random();
    return BattleSetup._(
      engine: engineFor(efficacy),
      repository: repository,
      types: {for (final t in types) t.id: t},
      random: rng,
      requestDetail: requestDetail,
    );
  }

  final BattleEngine engine;
  final PokedexRepository _repository;
  final Map<int, PokeType> _types;
  final Random _random;
  final RivalTeamBuilder _builder;

  /// Con servicio, pide el detalle que falta; sin él, el rival usa lo que hay.
  final Future<void> Function(int pokemonId)? requestDetail;

  /// Hasta dónde espera por detalles que faltan antes de empezar.
  static const detailWait = Duration(seconds: 6);

  Future<Battler?> battler(
    int pokemonId, {
    int level = 50,
    HeldItem? heldItem,
  }) async {
    final detail = await _repository.getDetail(pokemonId);
    if (detail == null || !detail.isComplete) return null;
    return Battler(
      detail: detail,
      moves: engine.pickMoves(detail, _types),
      level: level,
      heldItem: heldItem,
    );
  }

  /// Tu equipo en el orden guardado; salta lo que ya no tiene detalle.
  Future<List<Battler>> playerTeam(List<TeamMember> members) async => [
    for (final m in members) ?await battler(m.pokemonId, heldItem: m.heldItem),
  ];

  /// Pokémon con detalle local, listos para pelear sin red.
  Future<List<PokemonSummary>> rivalPool() =>
      _repository.playablePokemon(requireDetail: true);

  /// Si faltan rivales con detalle y hay servicio, pide los que falten y espera
  /// un poco; nunca bloquea: pasado el plazo se sigue con lo que haya.
  Future<void> topUpDetails(int needed) async {
    final request = requestDetail;
    if (request == null) return;
    final have = (await rivalPool()).length;
    if (have >= needed) return;
    final withoutDetail = [
      for (final p in await _repository.playablePokemon()) p,
    ]..shuffle(_random);
    final missing = needed - have;
    final saved = {for (final p in await rivalPool()) p.id};
    final targets = [
      for (final p in withoutDetail)
        if (!saved.contains(p.id)) p.id,
    ].take(missing);
    try {
      await Future.wait([for (final id in targets) request(id)])
          .timeout(detailWait);
    } on Exception {
      // Sin red o sin respuesta a tiempo: se juega con lo guardado.
    }
  }

  /// El equipo rival de una etapa: del tamaño de [size], al nivel de la dificultad.
  Future<List<Battler>> rivalTeam({
    required int size,
    required Difficulty difficulty,
    required bool randomTeam,
    required Opponent opponent,
    required List<Battler> against,
    Set<int> exclude = const {},
  }) async {
    await topUpDetails(size + exclude.length);
    final picks = _builder.pick(
      pool: await rivalPool(),
      size: size,
      typeSlug: opponent.typeSlug,
      balancedTo: randomTeam
          ? null
          : [for (final b in against) b.detail.summary],
      exclude: exclude,
    );
    return [
      for (final p in picks) ?await battler(p.id, level: difficulty.rivalLevel),
    ];
  }

  Combatant rivalCombatant({
    required Opponent opponent,
    required List<Battler> team,
    required BattleMode mode,
    required Difficulty difficulty,
  }) => Combatant(
    name: opponent.name,
    team: team,
    // Solo el rival difícil usa objetos: dos Hiperpociones.
    bag: Bag({if (difficulty == Difficulty.hard) BagItem.hyperPotion: 2}),
  );
}
