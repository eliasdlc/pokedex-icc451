import 'trainer_identity.dart';

class TrainerProfile {
  const TrainerProfile({
    this.name,
    this.character = TrainerCharacter.red,
    required this.pokedexSaved,
    this.bestTrivia,
    required this.battlesWon,
    required this.medals,
  });

  /// Null mientras no exista el ajuste: la ficha escribe "Entrenador".
  final String? name;

  final TrainerCharacter character;

  final int pokedexSaved;

  final int? bestTrivia;
  final int battlesWon;

  final List<bool> medals;

  int get medalsEarned => medals.where((earned) => earned).length;

  int get stars => trainerStars(medalsEarned, medals.length);
}

const maxStars = 3;

/// Los logros conseguidos se reparten en tramos iguales: con 8 logros, 3 dan una estrella, 6 dos y 8 tres.
int trainerStars(int earned, int total) {
  if (total <= 0) return 0;
  return (earned * maxStars ~/ total).clamp(0, maxStars);
}
