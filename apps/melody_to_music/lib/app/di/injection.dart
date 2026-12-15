import 'package:audio_engine/audio_engine.dart';
import 'package:get_it/get_it.dart';

import '../../features/learn/data/key_value_store.dart';
import '../../features/learn/data/local_progress_repository.dart';
import '../../features/learn/domain/progress_repository.dart';
import '../../features/settings/application/settings_cubit.dart';
import '../../features/settings/data/local_settings_repository.dart';
import '../../features/settings/domain/settings_repository.dart';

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
    )
    ..registerLazySingleton<SettingsRepository>(
      () => LocalSettingsRepository(getIt<KeyValueStore>()),
    )
    ..registerLazySingleton<SettingsCubit>(
      () => SettingsCubit(
        getIt<SettingsRepository>(),
        getIt<AudioEngine>(),
        getIt<ProgressRepository>(),
      ),
      dispose: (cubit) => cubit.close(),
    );
}
