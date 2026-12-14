import 'scheduled_note.dart';

/// Identifies one sounding note started with [AudioEngine.noteOn].
extension type const VoiceId(int value) {}

/// Plays notes. Deliberately small: the app talks to this interface only, so
/// the backend (currently SoLoud with piano samples) can change without
/// touching features, and tests can use a fake.
///
/// Notes are MIDI numbers: the theory engine decides spelling, the audio
/// engine only needs pitch.
abstract interface class AudioEngine {
  /// Loads the instrument and opens the audio device. Safe to call twice.
  Future<void> initialize();

  bool get isReady;

  /// Starts a note now and keeps it sounding until [noteOff] (or until the
  /// sample decays). Used for live playing on the keyboard.
  ///
  /// [velocity] is 0–1.
  VoiceId noteOn(int midi, {double velocity = 0.8});

  /// Releases a note started with [noteOn], with a short fade.
  void noteOff(VoiceId voice);

  /// Plays all [midis] together, now, for [duration]. Used for chords.
  void playNotes(
    List<int> midis, {
    Duration duration = const Duration(seconds: 2),
    double velocity = 0.8,
  });

  /// Schedules [notes] relative to "now" on the audio clock, so rhythm does
  /// not depend on Dart timers or frame rate. Returns a handle that can
  /// cancel everything not yet finished.
  ScheduledPlayback schedule(List<ScheduledNote> notes);

  /// Schedules metronome clicks. [accentEvery] = beats per bar (accent on beat
  /// 1); 0 disables accents.
  ScheduledPlayback scheduleClicks({
    required int count,
    required Duration interval,
    int accentEvery = 4,
    Duration startOffset = Duration.zero,
  });

  /// Silences everything immediately.
  void stopAll();

  Future<void> dispose();
}

/// Handle to a batch of scheduled sounds.
abstract interface class ScheduledPlayback {
  /// Stops every sound of this batch, including ones not started yet.
  void cancel();
}
