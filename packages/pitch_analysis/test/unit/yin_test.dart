// Unit tests for the pYIN candidate stage (lib/src/f0/yin.dart): the
// Beta(2, 18) threshold prior (Mauch & Dixon 2014), candidates on pure and
// harmonic tones, and no voicing evidence on silence and noise. YIN runs
// here without the analyzer's 3 kHz pre-filter.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pitch_analysis/src/f0/yin.dart';
import 'package:test/test.dart';

import '../support/signals.dart';

const rate = 16000;

YinCandidates analyse(Float32List x) => yinCandidates(
  Float64List.fromList(x),
  sampleRate: rate,
  hop: 160,
  minHz: 70,
  maxHz: 1000,
);

/// A steady tone with no silence around it.
Float32List steady(
  double hz, {
  Timbre timbre = Timbre.sine,
  Duration duration = const Duration(milliseconds: 500),
}) => tone(
  hz,
  sampleRate: rate,
  timbre: timbre,
  duration: duration,
  leadIn: Duration.zero,
  tail: Duration.zero,
).samples;

double cents(double hz, double reference) =>
    1200 * math.log(hz / reference) / math.ln2;

/// The most probable candidate of frame [f] (Hz), or null.
double? best(YinCandidates c, int f) {
  double? hz;
  var p = 0.0;
  for (var i = c.start[f]; i < c.start[f + 1]; i++) {
    if (c.prob[i] > p) {
      p = c.prob[i];
      hz = c.freq[i];
    }
  }
  return hz;
}

double voicedSum(YinCandidates c, int f) {
  var s = 0.0;
  for (var i = c.start[f]; i < c.start[f + 1]; i++) {
    s += c.prob[i];
  }
  return s;
}

void main() {
  test('threshold prior: 100 values summing to 1 with mean ≈ 0.1', () {
    final p = betaThresholdPrior();
    expect(p.length, 100);
    var sum = 0.0;
    var mean = 0.0;
    for (var i = 0; i < 100; i++) {
      sum += p[i];
      mean += p[i] * (i + 1) / 100;
    }
    expect(sum, closeTo(1, 1e-9));
    expect(mean, closeTo(0.1, 0.01));
  });

  for (final hz in [70.0, 82.41, 130.81, 261.63, 440.0, 880.0, 1000.0]) {
    test('pure sine at $hz Hz: best candidate within 1 cent', () {
      final c = analyse(steady(hz));
      expect(c.frameCount, (8000 - 1) ~/ 160 + 1);
      for (var f = 5; f < c.frameCount - 5; f++) {
        expect(cents(best(c, f)!, hz).abs(), lessThan(1), reason: 'frame $f');
        expect(voicedSum(c, f), greaterThan(0.95));
      }
    });
  }

  for (final hz in [1046.5, 1100.0, 1500.0]) {
    test('$hz Hz (above maxHz): no candidates, in particular none an octave '
        'down', () {
      final c = analyse(steady(hz, timbre: Timbre.voice));
      for (var f = 5; f < c.frameCount - 5; f++) {
        expect(voicedSum(c, f), lessThan(0.05), reason: 'frame $f');
      }
    });
  }

  test('frame i is centred at hop·i: a tone starting at 0.3 s is first '
      'voiced around frame 30', () {
    final x = tone(
      220,
      sampleRate: rate,
      leadIn: const Duration(milliseconds: 300),
      duration: const Duration(milliseconds: 300),
    ).samples;
    final c = analyse(x);
    final firstVoiced = [
      for (var f = 0; f < c.frameCount; f++)
        if (voicedSum(c, f) > 0.5) f,
    ].first;
    expect(firstVoiced, inInclusiveRange(28, 32));
  });

  test('digital silence: no candidates, aperiodicity 1', () {
    final c = analyse(
      silence(const Duration(milliseconds: 500), sampleRate: rate),
    );
    expect(c.freq, isEmpty);
    expect(c.aperiodicity.every((a) => a == 1), isTrue);
  });

  test('white noise: voicing evidence stays tiny', () {
    final c = analyse(
      whiteNoise(const Duration(seconds: 1), sampleRate: rate, seed: 1),
    );
    for (var f = 0; f < c.frameCount; f++) {
      expect(voicedSum(c, f), lessThan(0.05), reason: 'frame $f');
    }
  });

  test('aperiodicity ≈ noise / total power for a tone in white noise', () {
    // 10 dB SNR → a ≈ 1/11 ≈ 0.09 (de Cheveigné & Kawahara 2002).
    final clean = steady(220, duration: const Duration(seconds: 1));
    final noise = whiteNoise(
      const Duration(seconds: 1),
      sampleRate: rate,
      seed: 7,
    );
    final c = analyse(mixAtSnr(clean, noise, 10, sampleRate: rate));
    final a = [for (var f = 10; f < c.frameCount - 10; f++) c.aperiodicity[f]]
      ..sort();
    expect(a[a.length ~/ 2], closeTo(1 / 11, 0.03));
  });

  test('missing fundamental: the period, not the 2nd harmonic', () {
    final c = analyse(steady(200, timbre: Timbre.missingFundamental));
    expect(cents(best(c, 25)!, 200).abs(), lessThan(2));
  });

  test('deterministic', () {
    final clean = steady(330, timbre: Timbre.voice);
    final noise = whiteNoise(
      const Duration(milliseconds: 500),
      sampleRate: rate,
      seed: 3,
    );
    final x = mixAtSnr(clean, noise, 10, sampleRate: rate);
    final a = analyse(x);
    final b = analyse(x);
    expect(a.freq, isNotEmpty);
    expect(a.freq, b.freq);
    expect(a.prob, b.prob);
  });
}
