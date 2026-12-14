import 'package:audio_engine/audio_engine.dart';
import 'package:get_it/get_it.dart';

import '../../features/learn/data/key_value_store.dart';
import '../../features/learn/data/local_progress_repository.dart';
import '../../features/learn/domain/progress_repository.dart';

/// The app-wide service locator.
///
/// Only composition-root code (this folder and route builders) should read from
/// it. Widgets and Cubits receive their dependencies through constructors.
final GetIt getIt = GetIt.instance;

/// Registers app dependencies. Grows as features add repositories and services.
void configureDependencies() {
  getIt.registerLazySingleton<AudioEngine>(
    SoloudAudioEngine.new,
    dispose: (engine) => engine.dispose(),
  );
  getIt
    ..registerLazySingleton<KeyValueStore>(SharedPreferencesStore.new)
    ..registerLazySingleton<ProgressRepository>(
      () => LocalProgressRepository(getIt<KeyValueStore>()),
    );
}
