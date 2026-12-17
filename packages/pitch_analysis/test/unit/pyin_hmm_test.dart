// Unit tests for the pYIN HMM/Viterbi stage (lib/src/f0/pyin_hmm.dart) on
// hand-made candidate lists: continuity overrides isolated octave errors,
// real leaps are followed, frames without evidence are unvoiced.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pitch_analysis/src/f0/pyin_hmm.dart';
import 'package:pitch_analysis/src/f0/yin.dart';
import 'package:test/test.dart';

/// Builds candidates from per-frame lists of (Hz, probability).
YinCandidates candidates(List<List<(double, double)>> frames) {
  final start = Int32List(frames.length + 1);
  final freq = <double>[];
  final prob = <double>[];
  for (var f = 0; f < frames.length; f++) {
    start[f] = freq.length;
    for (final (hz, p) in frames[f]) {
      freq.add(hz);
      prob.add(p);
    }
  }
  start[frames.length] = freq.length;
  return YinCandidates(
    start: start,
    freq: Float64List.fromList(freq),
    prob: Float64List.fromList(prob),
    aperiodicity: Float64List(frames.length),
    power: Float64List(frames.length),
  );
}

void main() {
  final hmm = PitchHmm(minHz: 70, maxHz: 1000);

  test('grid: 20-cent bins from 70 to 1000 Hz', () {
    expect(hmm.bins, 231);
    expect(hmm.hzOf(0), closeTo(70, 1e-9));
    expect(hmm.binOf(140), closeTo(60, 1e-9));
  });

  test('an isolated octave-up frame is pulled back to the line', () {
    final frames = [
      for (var f = 0; f < 40; f++)
        f == 20 ? [(440.0, 0.6), (220.0, 0.3)] : [(220.0, 0.9), (440.0, 0.05)],
    ];
    final path = hmm.decode(candidates(frames));
    for (var f = 0; f < 40; f++) {
      expect(path.hz[f], 220, reason: 'frame $f');
    }
  });

  test('a real octave leap with consistent evidence is followed', () {
    final frames = [
      for (var f = 0; f < 60; f++) f < 30 ? [(220.0, 0.9)] : [(440.0, 0.9)],
    ];
    final path = hmm.decode(candidates(frames));
    expect(path.hz[25], 220);
    expect(path.hz[35], 440);
    // The jump happens within a frame or two of the change.
    final firstHigh = path.hz.indexWhere((h) => h == 440);
    expect(firstHigh, inInclusiveRange(30, 32));
  });

  test('frames with no candidates are unvoiced; output keeps the '
      'candidate frequency, not the bin centre', () {
    final frames = [
      for (var f = 0; f < 50; f++)
        f >= 20 && f < 30 ? <(double, double)>[] : [(261.7, 0.95)],
    ];
    final path = hmm.decode(candidates(frames));
    expect(path.hz[10], 261.7);
    for (var f = 21; f < 29; f++) {
      expect(path.hz[f].isNaN, isTrue, reason: 'frame $f');
    }
    expect(path.hz[40], 261.7);
    expect(path.voicedProbability[10], closeTo(0.95, 1e-12));
    expect(path.voicedProbability[25], 0);
  });

  test('weak, scattered evidence (noise) stays unvoiced', () {
    final frames = [
      for (var f = 0; f < 100; f++) [(80.0 + (f * 37) % 800, 0.01)],
    ];
    final path = hmm.decode(candidates(frames));
    expect(path.hz.where((h) => !h.isNaN), isEmpty);
  });

  test('vibrato (±50 cents at 6 Hz) is tracked without dropouts', () {
    final frames = [
      for (var f = 0; f < 100; f++)
        [
          (
            330.0 * math.pow(2, 50 * math.sin(2 * math.pi * f * 0.06) / 1200),
            0.9,
          ),
        ],
    ];
    final path = hmm.decode(candidates(frames));
    for (var f = 0; f < 100; f++) {
      expect(path.hz[f], frames[f].single.$1);
    }
  });
}
