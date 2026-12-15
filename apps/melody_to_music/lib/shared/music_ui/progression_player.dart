import 'dart:async';

import 'package:audio_engine/audio_engine.dart';

/// Plays chords one after another and reports which one is sounding, so the
/// UI can highlight it.
///
/// Sound is scheduled on the audio clock in one batch, so rhythm does not
/// depend on timers; the timer only moves the highlight.
class ProgressionPlayer {
  ProgressionPlayer(this._audio, {required this.onStep});

  final AudioEngine _audio;

  /// Called with the index of the chord that starts sounding, and with null
  /// when playback ends or is stopped.
  final void Function(int? index) onStep;

  ScheduledPlayback? _playback;
  Timer? _timer;

  /// How long the last chord rings after its slot.
  static const ring = Duration(milliseconds: 800);

  bool get isPlaying => _timer != null;

  /// Plays [chords] (MIDI notes, each played together), [chordLength] apart.
  /// Does nothing if the audio engine is not ready.
  void play(List<List<int>> chords, {required Duration chordLength}) {
    stop();
    if (chords.isEmpty || !_audio.isReady) return;
    _playback = _audio.schedule([
      for (final (i, chord) in chords.indexed)
        for (final midi in chord)
          ScheduledNote(
            midi: midi,
            offset: chordLength * i,
            duration: i == chords.length - 1 ? chordLength + ring : chordLength,
          ),
    ]);
    var step = 0;
    onStep(0);
    _timer = Timer.periodic(chordLength, (timer) {
      step++;
      if (step < chords.length) {
        onStep(step);
      } else {
        timer.cancel();
        _timer = null;
        onStep(null);
      }
    });
  }

  /// Plays one chord now (e.g. when it is tapped), without a highlight.
  void playChord(
    List<int> chord, {
    Duration length = const Duration(milliseconds: 1500),
  }) {
    stop();
    if (chord.isEmpty || !_audio.isReady) return;
    _playback = _audio.schedule([
      for (final midi in chord)
        ScheduledNote(midi: midi, offset: Duration.zero, duration: length),
    ]);
  }

  /// Stops the sound and the highlight.
  void stop() {
    _playback?.cancel();
    _playback = null;
    if (_timer != null) {
      _timer!.cancel();
      _timer = null;
      onStep(null);
    }
  }

  void dispose() {
    _playback?.cancel();
    _timer?.cancel();
    _timer = null;
  }
}
