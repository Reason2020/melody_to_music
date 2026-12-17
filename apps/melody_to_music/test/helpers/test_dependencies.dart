import 'package:audio_engine/audio_engine.dart';
import 'package:melody_to_music/app/di/injection.dart';
import 'package:melody_to_music/features/learn/data/key_value_store.dart';
import 'package:melody_to_music/features/learn/data/local_progress_repository.dart';
import 'package:melody_to_music/features/learn/domain/progress_repository.dart';
import 'package:melody_to_music/features/playground/progression_explorer/domain/saved_progression_repository.dart';

import 'fake_audio_engine.dart';
import 'fake_audio_input.dart';
import 'in_memory_saved_progressions.dart';

/// Registers fakes in the app's service locator: silent audio, a fake
/// microphone, in-memory storage.
Future<FakeAudioEngine> registerTestDependencies() async {
  await getIt.reset();
  final audio = FakeAudioEngine();
  getIt
    ..registerSingleton<AudioEngine>(audio)
    ..registerSingleton<AudioInput>(FakeAudioInput())
    ..registerSingleton<KeyValueStore>(InMemoryKeyValueStore())
    ..registerSingleton<ProgressRepository>(
      LocalProgressRepository(getIt<KeyValueStore>()),
    )
    ..registerSingleton<SavedProgressionRepository>(
      InMemorySavedProgressions(),
    );
  return audio;
}
