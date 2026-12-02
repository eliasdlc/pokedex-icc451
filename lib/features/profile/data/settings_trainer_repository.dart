import '../../pokedex/data/local/pokedex_local_data_source.dart';
import '../domain/trainer_identity.dart';

/// Guarda el entrenador en la tabla de ajustes, sin cambiar el esquema.
class SettingsTrainerRepository implements TrainerRepository {
  SettingsTrainerRepository(this._local);

  final PokedexLocalDataSource _local;

  static const _name = 'trainer_name';
  static const _character = 'trainer_character';

  @override
  Future<TrainerIdentity> read() async {
    final name = await _local.readSetting(_name);
    final character = await _local.readSetting(_character);
    return TrainerIdentity(
      name: name == null ? null : validTrainerName(name),
      character:
          TrainerCharacter.values.asNameMap()[character] ??
          TrainerCharacter.red,
    );
  }

  @override
  Future<void> save(TrainerIdentity identity) async {
    final name = identity.name;
    if (name != null) await _local.writeSetting(_name, name);
    await _local.writeSetting(_character, identity.character.name);
  }
}
