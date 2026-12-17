import 'dart:math' as math;

/// The phrase's tuning offset in semitones (−0.5…0.5): the weighted
/// circular mean of the pitches' distances from the A440 equal-tempered grid.
///
/// Pitch is treated as an angle (one semitone = one turn), so 60.45 and
/// 61.45 agree, and 59.95 and 60.05 average to 60.00 rather than to 60.50.
/// This is the usual way to estimate a reference tuning from note pitches
/// (cf. the tuning estimation in Mauch et al., "Computer-aided melody note
/// transcription using the Tony software", TENOR 2015, and in librosa's
/// `estimate_tuning`, which histograms the same circular quantity).
///
/// If the pitches do not agree on an offset (resultant length below
/// [minConcentration], e.g. notes scattered all over the semitone), there
/// is no consistent tuning to correct for and 0 is returned.
double tuningOffsetSemitones(
  List<double> midiPitches,
  List<double> weights, {
  double minConcentration = 0.3,
}) {
  assert(midiPitches.length == weights.length, 'lengths differ');
  var sx = 0.0;
  var sy = 0.0;
  var total = 0.0;
  for (var i = 0; i < midiPitches.length; i++) {
    final p = midiPitches[i];
    final w = weights[i];
    if (p.isNaN || w <= 0) continue;
    final angle = 2 * math.pi * p;
    sx += w * math.cos(angle);
    sy += w * math.sin(angle);
    total += w;
  }
  if (total <= 0) return 0;
  final r = math.sqrt(sx * sx + sy * sy) / total;
  if (r < minConcentration) return 0;
  final offset = math.atan2(sy, sx) / (2 * math.pi);
  // atan2 gives (−0.5, 0.5]; keep it in that range.
  return offset;
}

/// The MIDI note a pitch is heard as, after allowing for [offsetSemitones].
int roundWithOffset(double midiPitch, double offsetSemitones) =>
    (midiPitch - offsetSemitones).round();
