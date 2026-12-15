import 'package:audio_engine/audio_engine.dart';
import 'package:melody_to_music/app/di/injection.dart';
import 'package:melody_to_music/features/learn/data/key_value_store.dart';
import 'package:melody_to_music/features/learn/data/local_progress_repository.dart';
import 'package:melody_to_music/features/learn/domain/progress_repository.dart';
import 'package:melody_to_music/features/settings/application/settings_cubit.dart';
import 'package:melody_to_music/features/settings/data/local_settings_repository.dart';
import 'package:melody_to_music/features/settings/domain/settings_repository.dart';

import 'fake_audio_engine.dart';

/// Registers fakes in the app's service locator: silent audio, in-memory
/// storage. With [onboardingDone] the app starts on Learn instead of the
/// welcome tour.
Future<FakeAudioEngine> registerTestDependencies({
  bool onboardingDone = true,
  InMemoryKeyValueStore? store,
}) async {
  await getIt.reset();
  final audio = FakeAudioEngine();
  getIt
    ..registerSingleton<AudioEngine>(audio)
    ..registerSingleton<KeyValueStore>(store ?? InMemoryKeyValueStore())
    ..registerSingleton<ProgressRepository>(
      LocalProgressRepository(getIt<KeyValueStore>()),
    )
    ..registerSingleton<SettingsRepository>(
      LocalSettingsRepository(getIt<KeyValueStore>()),
    )
    ..registerSingleton<SettingsCubit>(
      SettingsCubit(
        getIt<SettingsRepository>(),
        audio,
        getIt<ProgressRepository>(),
      ),
    );
  await getIt<SettingsCubit>().load();
  if (onboardingDone) await getIt<SettingsCubit>().setOnboardingDone();
  return audio;
}
