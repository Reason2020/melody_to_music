// Unit tests for the phrase tuning estimate (lib/src/notes/tuning.dart):
// a circular mean over the semitone, so it wraps correctly at ±50 cents.
import 'package:pitch_analysis/src/notes/tuning.dart';
import 'package:test/test.dart';

void main() {
  test('a phrase 30 cents flat → −0.30, rounding gives the intended notes', () {
    final pitches = [59.7, 61.72, 63.68, 64.7];
    final offset = tuningOffsetSemitones(pitches, [1, 1, 1, 1]);
    expect(offset, closeTo(-0.30, 0.01));
    expect(pitches.map((p) => roundWithOffset(p, offset)), [60, 62, 64, 65]);
  });

  test('wraps: 59.95 and 60.05 average to 0, not to ±0.5', () {
    expect(tuningOffsetSemitones([59.95, 60.05], [1, 1]), closeTo(0, 1e-9));
  });

  test('wraps near the half-semitone: 60.48 and 61.52 agree on ±0.5', () {
    final o = tuningOffsetSemitones([60.48, 61.52], [1, 1]);
    expect(o.abs(), closeTo(0.5, 0.001));
  });

  test('weights: the long note dominates', () {
    final o = tuningOffsetSemitones([60.2, 62.0], [9, 1]);
    expect(o, greaterThan(0.15));
  });

  test('scattered intonation (no agreement) → no offset', () {
    final o = tuningOffsetSemitones([60.0, 61.25, 62.5, 63.75], [1, 1, 1, 1]);
    expect(o, 0);
  });

  test('NaN and zero weights are ignored; nothing → 0', () {
    expect(tuningOffsetSemitones([double.nan, 60.1], [1, 0]), 0);
    expect(tuningOffsetSemitones([], []), 0);
  });
}
