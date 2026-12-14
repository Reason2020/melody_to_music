import 'package:audio_engine/audio_engine.dart';
import 'package:melody_to_music/app/di/injection.dart';
import 'package:melody_to_music/features/learn/data/key_value_store.dart';
import 'package:melody_to_music/features/learn/data/local_progress_repository.dart';
import 'package:melody_to_music/features/learn/domain/progress_repository.dart';

import 'fake_audio_engine.dart';

/// Registers fakes in the app's service locator: silent audio, in-memory
/// storage.
Future<FakeAudioEngine> registerTestDependencies() async {
  await getIt.reset();
  final audio = FakeAudioEngine();
  getIt
    ..registerSingleton<AudioEngine>(audio)
    ..registerSingleton<KeyValueStore>(InMemoryKeyValueStore())
    ..registerSingleton<ProgressRepository>(
      LocalProgressRepository(getIt<KeyValueStore>()),
    );
  return audio;
}
