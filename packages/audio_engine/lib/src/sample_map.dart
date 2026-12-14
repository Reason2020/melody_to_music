import 'dart:math' as math;

/// Which recorded sample plays a given MIDI note, and how much to speed it up
/// or slow it down to reach the right pitch.
///
/// The piano is recorded every minor third (A, C, D♯, F♯ in each octave), so
/// every note is at most one semitone from a recording. Shifting a sample by
/// one semitone changes its playback speed by 2^(1/12) ≈ 5.9%, which is
/// inaudible as a timbre change.
///
/// [tuningCorrectionCents] (per recorded note) compensates recordings that are
/// not exactly in equal temperament; it is added to every note played from
/// that recording.
final class SampleMap {
  SampleMap(
    Iterable<int> sampledMidiNotes, {
    Map<int, double> tuningCorrectionCents = const {},
  }) : _sampled = (sampledMidiNotes.toSet().toList()..sort()),
       _correction = tuningCorrectionCents {
    if (_sampled.isEmpty) {
      throw ArgumentError.value(sampledMidiNotes, 'sampledMidiNotes', 'empty');
    }
  }

  final List<int> _sampled;
  final Map<int, double> _correction;

  List<int> get sampledNotes => List.unmodifiable(_sampled);

  int get lowest => _sampled.first;
  int get highest => _sampled.last;

  /// The sample to use for [midi]: the nearest recording (ties go to the
  /// lower one, so shifts are upwards).
  SampleChoice choose(int midi) {
    var best = _sampled.first;
    for (final sampled in _sampled) {
      if ((sampled - midi).abs() < (best - midi).abs()) best = sampled;
    }
    final shift = midi - best;
    final cents = shift * 100 + (_correction[best] ?? 0);
    return SampleChoice(
      sampleMidi: best,
      semitoneShift: shift,
      playbackSpeed: math.pow(2, cents / 1200).toDouble(),
    );
  }
}

final class SampleChoice {
  const SampleChoice({
    required this.sampleMidi,
    required this.semitoneShift,
    required this.playbackSpeed,
  });

  final int sampleMidi;
  final int semitoneShift;

  /// Playback-rate multiplier; 1.0 = as recorded.
  final double playbackSpeed;
}

/// Maps a 0–1 velocity to a linear volume. Squared so that equal steps of
/// velocity sound like roughly equal steps of loudness.
double velocityToVolume(double velocity) {
  final v = velocity.clamp(0.0, 1.0);
  return v * v;
}
