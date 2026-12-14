/// The bundled piano: Salamander Grand Piano V3 (Yamaha C5) by Alexander Holm,
/// CC BY 3.0. One velocity layer, trimmed and encoded by
/// tools/audio_assets/prepare_piano.sh.
abstract final class PianoSamples {
  static const String assetDir = 'packages/audio_engine/assets/piano';

  /// Recorded notes: every minor third from A0 (21) to C8 (108).
  static final List<int> sampledMidi = [for (var m = 21; m <= 108; m += 3) m];

  static String assetFor(int midi) => '$assetDir/$midi.ogg';

  /// Cents to add to each recording so it plays in 12-TET at A4 = 440 Hz.
  ///
  /// The recordings follow a real piano's *stretch tuning* (treble up to
  /// +39 cents sharp at A7); the recording labelled C8 sounds +99.6 cents
  /// sharp, i.e. almost C♯8. These values are the negated measurements from
  /// tools/audio_assets/measure_pitch.py (FFT of the fundamental, ±0.5 cent).
  ///
  /// Below A2 (MIDI 45) a fundamental measurement does not reflect perceived
  /// pitch (weak fundamental, inharmonic overtones), so those notes are left
  /// as recorded.
  static const Map<int, double> tuningCorrectionCents = {
    45: 5.9,
    48: 14.8,
    51: 1.8,
    54: 4.9,
    57: -0.7,
    60: 0.7,
    63: -1.7,
    66: 3.3,
    69: -0.2,
    72: -5.3,
    75: -2.9,
    78: -5.3,
    81: -7.5,
    84: -7.1,
    87: -6.9,
    90: -13.6,
    93: -14.0,
    96: -23.6,
    99: -18.5,
    102: -23.9,
    105: -39.1,
    108: -99.6,
  };

  static const String attribution =
      'Salamander Grand Piano V3 by Alexander Holm, licensed under CC BY 3.0 '
      '(https://creativecommons.org/licenses/by/3.0/). Samples trimmed, '
      'converted to Ogg Vorbis and reduced to one velocity layer.';
}
