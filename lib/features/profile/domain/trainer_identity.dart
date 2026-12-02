/// Los cuatro personajes de Quinta generación que se pueden elegir.
enum TrainerCharacter { red, hilbert, hilda, dawn }

class TrainerIdentity {
  const TrainerIdentity({this.name, this.character = TrainerCharacter.red});

  /// Null mientras no lo haya escrito: la ficha dice "Entrenador".
  final String? name;
  final TrainerCharacter character;
}

const trainerNameMax = 12;

/// Devuelve el nombre recortado si mide de 1 a 12 caracteres, o null si no vale.
String? validTrainerName(String raw) {
  final name = raw.trim();
  final length = name.runes.length;
  return length >= 1 && length <= trainerNameMax ? name : null;
}

abstract interface class TrainerRepository {
  Future<TrainerIdentity> read();

  Future<void> save(TrainerIdentity identity);
}
