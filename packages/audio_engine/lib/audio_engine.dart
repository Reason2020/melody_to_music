/// Note playback and microphone input for Melody to Music.
///
/// Features depend on [AudioEngine] and [AudioInput] only; [SoloudAudioEngine]
/// and [RecordAudioInput] are wired up in the app's composition root.
library;

export 'src/audio_engine.dart';
export 'src/audio_input.dart';
export 'src/licenses.dart';
export 'src/piano_samples.dart';
export 'src/record/record_audio_input.dart' show RecordAudioInput;
export 'src/sample_map.dart';
export 'src/scheduled_note.dart';
export 'src/soloud/soloud_audio_engine.dart';
