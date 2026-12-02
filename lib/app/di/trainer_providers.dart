import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/profile/data/settings_trainer_repository.dart';
import '../../features/profile/domain/trainer_identity.dart';
import 'providers.dart';

final trainerRepositoryProvider = Provider<TrainerRepository>(
  (ref) => SettingsTrainerRepository(ref.watch(localDataSourceProvider)),
);
