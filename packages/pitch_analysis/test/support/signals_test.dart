// Sanity tests for the synthetic signal generator (test/support/signals.dart),
// so the acceptance tests can trust their input. Expected values come from
// the definitions (A4 = 440 Hz equal temperament, dBFS = 20·log10 of full
// scale, SNR = 10·log10 of the power ratio), measured independently of the
// generator: zero crossings for frequency, Goertzel for single partials.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:test/test.dart';

import 'signals.dart';

const rates = [8000, 16000, 44100, 48000];

/// Frequency from rising zero crossings in samples [from, to), with linear
/// interpolation between samples (exact for a sine up to rounding).
double zeroCrossingHz(Float32List x, int sampleRate, int from, int to) {
  final crossings = <double>[];
  for (var n = from + 1; n < to; n++) {
    final a = x[n - 1];
    final b = x[n];
    if (a < 0 && b >= 0) crossings.add(n - 1 + a / (a - b));
  }
  if (crossings.length < 2) return double.nan;
  final periods = crossings.length - 1;
  return sampleRate * periods / (crossings.last - crossings.first);
}

/// Magnitude of the partial at [hz] in samples [from, to) (Goertzel),
/// normalised so a sine of amplitude A gives about A.
double partialAmplitude(
  Float32List x,
  int sampleRate,
  double hz,
  int from,
  int to,
) {
  final w = 2 * math.pi * hz / sampleRate;
  final coefficient = 2 * math.cos(w);
  var s1 = 0.0, s2 = 0.0;
  for (var n = from; n < to; n++) {
    final s0 = x[n] + coefficient * s1 - s2;
    s2 = s1;
    s1 = s0;
  }
  final power = s1 * s1 + s2 * s2 - coefficient * s1 * s2;
  return 2 * math.sqrt(math.max(0, power)) / (to - from);
}

double cents(double measuredHz, double trueHz) =>
    1200 * math.log(measuredHz / trueHz) / math.ln2;

void main() {
  group('pitch conversions (A4 = 440 Hz = MIDI 69)', () {
    test('known pitches', () {
      expect(midiToHz(69), 440);
      expect(midiToHz(81), closeTo(880, 1e-9));
      expect(midiToHz(60), closeTo(261.6256, 1e-4)); // middle C
      expect(midiToHz(40), closeTo(82.4069, 1e-4)); // bass E2
      expect(hzToMidi(440), closeTo(69, 1e-12));
      expect(hzToMidi(midiToHz(37.17)), closeTo(37.17, 1e-12));
    });

    test('SynthNote.atHz splits into nearest note and cents', () {
      final note = SynthNote.atHz(70);
      expect(note.midi, 37); // C♯2 = 69.30 Hz
      // 1200 · log2(70 / 69.2957) = 17.51 cents.
      expect(note.cents, closeTo(17.51, 0.01));
      expect(midiToHz(note.steadyMidi), closeTo(70, 1e-9));
    });
  });

  group('SeededRandom', () {
    test('same seed gives the same sequence; another seed does not', () {
      final a = SeededRandom(42);
      final b = SeededRandom(42);
      final c = SeededRandom(43);
      final sa = [for (var i = 0; i < 100; i++) a.nextUint32()];
      final sb = [for (var i = 0; i < 100; i++) b.nextUint32()];
      final sc = [for (var i = 0; i < 100; i++) c.nextUint32()];
      expect(sa, sb);
      expect(sa, isNot(sc));
    });

    test('seed 0 works and values stay in range', () {
      final r = SeededRandom(0);
      for (var i = 0; i < 10000; i++) {
        final u = r.nextDouble();
        expect(u, inInclusiveRange(0, 1));
        expect(u, lessThan(1));
      }
    });

    test('uniform mean ≈ 0.5, Gaussian mean ≈ 0 and sd ≈ 1', () {
      final r = SeededRandom(7);
      const n = 100000;
      var uniformSum = 0.0;
      for (var i = 0; i < n; i++) {
        uniformSum += r.nextDouble();
      }
      var sum = 0.0, sumSq = 0.0;
      for (var i = 0; i < n; i++) {
        final g = r.nextGaussian();
        sum += g;
        sumSq += g * g;
      }
      final mean = sum / n;
      // Standard error of the mean is 1/√n ≈ 0.003; allow about 5 of them.
      expect(uniformSum / n, closeTo(0.5, 0.005));
      expect(mean, closeTo(0, 0.015));
      expect(math.sqrt(sumSq / n - mean * mean), closeTo(1, 0.015));
    });
  });

  group('tones', () {
    for (final rate in rates) {
      test('sine at $rate Hz: frequency, length and level', () {
        const hz = 220.0;
        final phrase = tone(
          hz,
          sampleRate: rate,
          leadIn: Duration.zero,
          tail: Duration.zero,
        );
        final x = phrase.samples;
        expect(x.length, samplesIn(const Duration(milliseconds: 500), rate));
        // Steady middle, away from the fades.
        final measured = zeroCrossingHz(
          x,
          rate,
          x.length ~/ 4,
          x.length * 3 ~/ 4,
        );
        expect(cents(measured, hz).abs(), lessThan(0.5));
        expect(amplitudeToDb(peak(x)), closeTo(-6, 0.01));
      });
    }

    test('tones near the edges of the range: 70 Hz and 1000 Hz at 8 kHz', () {
      for (final hz in [70.0, 1000.0]) {
        final x = tone(
          hz,
          sampleRate: 8000,
          duration: const Duration(seconds: 1),
        ).samples;
        final measured = zeroCrossingHz(x, 8000, 3000, 7000);
        expect(cents(measured, hz).abs(), lessThan(0.5), reason: '$hz Hz');
      }
    });

    test('leadIn, tail and ground-truth times', () {
      final phrase = renderPhrase(const [
        SynthNote(60, duration: Duration(milliseconds: 300)),
        SynthNote(
          64,
          duration: Duration(milliseconds: 400),
          scoopCents: -150,
          scoopDuration: Duration(milliseconds: 80),
        ),
      ], sampleRate: 16000);
      final n = phrase.notes;
      expect(n.map((e) => e.midi), [60, 64]);
      expect(n[0].start, const Duration(milliseconds: 200));
      expect(n[0].end, const Duration(milliseconds: 500));
      expect(n[1].start, const Duration(milliseconds: 600)); // 100 ms gap
      expect(n[1].steadyStart, const Duration(milliseconds: 680));
      expect(n[1].end, const Duration(milliseconds: 1000));
      expect(phrase.duration, const Duration(milliseconds: 1200));
      // Digital silence before, between and after the notes.
      final x = phrase.samples;
      expect(x.sublist(0, 3200).every((s) => s == 0), isTrue);
      expect(x.sublist(8000, 9600).every((s) => s == 0), isTrue);
      expect(x.sublist(16000).every((s) => s == 0), isTrue);
    });

    test('fades: notes start and end near zero (no clicks)', () {
      final phrase = renderPhrase(const [SynthNote(69)], sampleRate: 16000);
      final x = phrase.samples;
      final start = samplesIn(phrase.notes.first.start, 16000);
      final end = samplesIn(phrase.notes.first.end, 16000);
      expect(x[start].abs(), lessThan(1e-3));
      expect(x[end - 1].abs(), lessThan(1e-3));
    });

    test('a voice tone has its harmonics in the given proportions', () {
      const hz = 200.0;
      final x = tone(
        hz,
        sampleRate: 16000,
        duration: const Duration(seconds: 1),
        timbre: Timbre.voice,
        leadIn: Duration.zero,
        tail: Duration.zero,
      ).samples;
      // 0.25–0.75 s holds exactly 100 periods of 200 Hz.
      final h = [
        for (var k = 1; k <= 8; k++)
          partialAmplitude(x, 16000, hz * k, 4000, 12000),
      ];
      for (var k = 1; k < 8; k++) {
        expect(
          h[k] / h[0],
          closeTo(Timbre.voice.harmonics[k], 0.01),
          reason: 'harmonic ${k + 1}',
        );
      }
      // Fundamental frequency is still the period.
      expect(
        cents(zeroCrossingHz(x, 16000, 4000, 12000), hz).abs(),
        lessThan(1),
      );
    });

    test('weak and missing fundamental', () {
      const hz = 110.0;
      Float32List render(Timbre t) => tone(
        hz,
        sampleRate: 16000,
        duration: const Duration(seconds: 1),
        timbre: t,
        leadIn: Duration.zero,
        tail: Duration.zero,
      ).samples;
      final weak = render(Timbre.weakFundamental);
      final f1 = partialAmplitude(weak, 16000, hz, 4000, 12000);
      final f2 = partialAmplitude(weak, 16000, 2 * hz, 4000, 12000);
      expect(amplitudeToDb(f1 / f2), closeTo(-20, 0.2));

      final missing = render(Timbre.missingFundamental);
      final m1 = partialAmplitude(missing, 16000, hz, 4000, 12000);
      final m2 = partialAmplitude(missing, 16000, 2 * hz, 4000, 12000);
      expect(m1 / m2, lessThan(1e-3));
    });

    test('harmonics above 0.45 × sample rate are left out (no aliasing)', () {
      // 1000 Hz at 8 kHz: harmonics fade out between 3.2 and 3.6 kHz, so the
      // 3rd (3 kHz) stays at full strength and the 4th and above are left out.
      final x = tone(
        1000,
        sampleRate: 8000,
        duration: const Duration(seconds: 1),
        timbre: Timbre.voice,
        leadIn: Duration.zero,
        tail: Duration.zero,
      ).samples;
      final h3 = partialAmplitude(x, 8000, 3000, 2000, 6000);
      final h1 = partialAmplitude(x, 8000, 1000, 2000, 6000);
      expect(h3 / h1, closeTo(Timbre.voice.harmonics[2], 0.01));
      // The 5th harmonic (5 kHz) would alias to 3 kHz and the 7th (7 kHz)
      // to 1 kHz; with them left out, every other bin is empty.
      for (final f in [500.0, 1500.0, 2500.0, 3500.0]) {
        expect(partialAmplitude(x, 8000, f, 2000, 6000) / h1, lessThan(1e-3));
      }
    });
  });

  group('pitch movement is phase-continuous', () {
    test('vibrato swings ±depth around the steady pitch at the given rate', () {
      const rate = 16000;
      final phrase = renderPhrase(
        const [
          SynthNote(
            64,
            duration: Duration(seconds: 2),
            vibratoRateHz: 5,
            vibratoDepthCents: 50,
          ),
        ],
        sampleRate: rate,
        timbre: Timbre.sine,
        leadIn: Duration.zero,
        tail: Duration.zero,
      );
      final x = phrase.samples;
      final centre = midiToHz(64);
      // Pitch every 20 ms (zero-crossing over a 20 ms window: about 6
      // periods of E4, short against the 200 ms vibrato cycle).
      final window = samplesIn(const Duration(milliseconds: 20), rate);
      final deviations = <double>[];
      for (
        var s = rate ~/ 10;
        s + window < x.length - rate ~/ 10;
        s += window
      ) {
        deviations.add(cents(zeroCrossingHz(x, rate, s, s + window), centre));
      }
      final maxDev = deviations.reduce(math.max);
      final minDev = deviations.reduce(math.min);
      // Windowed averaging shaves a little off the peaks (≤ 2 %).
      expect(maxDev, inInclusiveRange(45, 51));
      expect(minDev, inInclusiveRange(-51, -45));
      // Over whole cycles (0.2–1.8 s = 8 cycles) the mean pitch is the centre.
      final mean = zeroCrossingHz(x, rate, rate ~/ 5, rate * 9 ~/ 5);
      expect(cents(mean, centre).abs(), lessThan(1));
    });

    test('scoop starts below and settles on the steady pitch', () {
      const rate = 48000;
      final phrase = renderPhrase(
        const [
          SynthNote(
            64,
            duration: Duration(milliseconds: 600),
            scoopCents: -150,
            scoopDuration: Duration(milliseconds: 80),
          ),
        ],
        sampleRate: rate,
        timbre: Timbre.sine,
        leadIn: Duration.zero,
        tail: Duration.zero,
      );
      final x = phrase.samples;
      final target = midiToHz(64);
      const ms = rate ~/ 1000;
      // 25–35 ms into the scoop: 150 × (1 − 30/80) ≈ 94 cents below.
      expect(
        cents(zeroCrossingHz(x, rate, 25 * ms, 35 * ms), target),
        closeTo(-94, 5),
      );
      expect(
        cents(zeroCrossingHz(x, rate, 100 * ms, 500 * ms), target).abs(),
        lessThan(0.5),
      );
    });

    test('no jumps: sample-to-sample steps stay within a smooth bound', () {
      // For Σ aₖ sin(k·φ) the slope is at most Σ k·aₖ · 2πf/sr per sample
      // (times the overall gain), plus a little for the fades. A phase jump
      // would break this bound.
      const rate = 16000;
      final phrase = renderPhrase(
        const [
          SynthNote(55, gapAfter: Duration.zero),
          SynthNote(
            67,
            gapAfter: Duration.zero,
            scoopCents: -300,
            scoopDuration: Duration(milliseconds: 100),
          ),
          SynthNote(60, vibratoRateHz: 6, vibratoDepthCents: 50),
        ],
        sampleRate: rate,
        timbre: Timbre.sine,
        peakDbfs: 0,
      );
      final x = phrase.samples;
      final fMax = midiToHz(67.5);
      final bound = 2 * math.pi * fMax / rate * 1.05;
      var maxStep = 0.0;
      for (var n = 1; n < x.length; n++) {
        maxStep = math.max(maxStep, (x[n] - x[n - 1]).abs());
      }
      expect(maxStep, lessThan(bound));
      // Legato: no gap and no fade between the three notes.
      final joint = samplesIn(phrase.notes[1].start, rate);
      expect(
        peak(Float32List.sublistView(x, joint - 80, joint + 80)),
        greaterThan(0.9),
      );
    });
  });

  group('noise', () {
    test('white noise: RMS level and determinism', () {
      Float32List make(int seed) => whiteNoise(
        const Duration(seconds: 1),
        sampleRate: 16000,
        seed: seed,
        rmsDbfs: -20,
      );
      final a = make(1);
      expect(amplitudeToDb(rms(a)), closeTo(-20, 0.01));
      expect(make(1), a);
      expect(make(2), isNot(a));
    });

    test('white noise is roughly flat across the spectrum', () {
      final x = whiteNoise(
        const Duration(seconds: 2),
        sampleRate: 16000,
        seed: 3,
      );
      // Average Goertzel magnitude over 20 bins near each frequency.
      double band(double centre) {
        var sum = 0.0;
        for (var i = 0; i < 20; i++) {
          sum += partialAmplitude(x, 16000, centre + i * 3.7, 0, x.length);
        }
        return sum / 20;
      }

      final low = band(300);
      final high = band(5000);
      expect(amplitudeToDb(high / low).abs(), lessThan(3));
    });

    test('breath noise: band-passed around its centre, peak level, swells', () {
      const rate = 16000;
      final x = breathNoise(
        const Duration(seconds: 2),
        sampleRate: rate,
        seed: 5,
        centreHz: 1500,
      );
      expect(amplitudeToDb(peak(x)), closeTo(-12, 0.01));
      double band(double centre) {
        var sum = 0.0;
        for (var i = 0; i < 20; i++) {
          sum += partialAmplitude(x, rate, centre + i * 3.7, 0, x.length);
        }
        return sum / 20;
      }

      // Two band-pass stages, Q 0.7: well down an octave and a half away.
      expect(amplitudeToDb(band(200) / band(1500)), lessThan(-12));
      expect(amplitudeToDb(band(6000) / band(1500)), lessThan(-12));
      // Amplitude modulation: the quietest 100 ms is far below the loudest.
      const block = rate ~/ 10;
      final levels = [
        for (var s = 0; s + block <= x.length; s += block)
          rms(Float32List.sublistView(x, s, s + block)),
      ];
      expect(
        amplitudeToDb(levels.reduce(math.min) / levels.reduce(math.max)),
        lessThan(-20),
      );
      expect(
        breathNoise(const Duration(seconds: 2), sampleRate: rate, seed: 5),
        x,
      );
    });
  });

  group('mixing, clipping, levels', () {
    for (final reference in SnrReference.values) {
      for (final snr in [20.0, 10.0, 5.0, 0.0]) {
        test('mixAtSnr gives $snr dB (${reference.name})', () {
          final phrase = renderPhrase(const [
            SynthNote(60),
            SynthNote(64),
            SynthNote(67),
          ], sampleRate: 16000);
          final noise = whiteNoise(
            phrase.duration,
            sampleRate: 16000,
            seed: 11,
          );
          final mixed = mixAtSnr(
            phrase.samples,
            noise,
            snr,
            sampleRate: 16000,
            reference: reference,
          );
          final added = Float32List(mixed.length);
          for (var n = 0; n < mixed.length; n++) {
            added[n] = mixed[n] - phrase.samples[n];
          }
          final ps = signalPower(
            phrase.samples,
            sampleRate: 16000,
            reference: reference,
          );
          final pn = rms(added) * rms(added);
          expect(10 * math.log(ps / pn) / math.ln10, closeTo(snr, 0.01));
        });
      }
    }

    test('active power ignores silences; whole power does not', () {
      final phrase = renderPhrase(
        const [SynthNote(69, duration: Duration(milliseconds: 500))],
        sampleRate: 16000,
        leadIn: const Duration(milliseconds: 500),
        tail: const Duration(milliseconds: 1000),
        timbre: Timbre.sine,
        peakDbfs: 0,
      );
      final active = signalPower(phrase.samples, sampleRate: 16000);
      final whole = signalPower(
        phrase.samples,
        sampleRate: 16000,
        reference: SnrReference.whole,
      );
      // A full-scale sine has power 1/2, less the fades: 50 ms of the 500
      // are raised-cosine ramps, whose mean square is 3/8. The note is 1/4
      // of the buffer.
      const notePower = 0.5 * (450 + 50 * 3 / 8) / 500;
      expect(active, closeTo(notePower, 0.002));
      expect(whole, closeTo(notePower / 4, 0.002));
    });

    test('mixAtSnr rejects different lengths', () {
      expect(
        () => mixAtSnr(Float32List(10), Float32List(11), 10, sampleRate: 16000),
        throwsArgumentError,
      );
    });

    test('hardClip limits the peak and keeps the period', () {
      final x = tone(
        220,
        sampleRate: 16000,
        leadIn: Duration.zero,
        tail: Duration.zero,
      ).samples;
      final clipped = hardClip(x, gainDb: 20, limit: 0.9);
      expect(peak(clipped), closeTo(0.9, 1e-6));
      final flat = clipped.where((s) => s.abs() >= 0.9 - 1e-6).length;
      expect(flat / clipped.length, greaterThan(0.5)); // heavily clipped
      expect(
        cents(zeroCrossingHz(clipped, 16000, 2000, 6000), 220).abs(),
        lessThan(0.5),
      );
    });

    test('scaleToPeakDbfs and silence', () {
      final x = tone(440, sampleRate: 16000).samples;
      expect(amplitudeToDb(peak(scaleToPeakDbfs(x, -50))), closeTo(-50, 1e-3));
      final quiet = silence(
        const Duration(milliseconds: 250),
        sampleRate: 44100,
      );
      expect(quiet.length, 11025);
      expect(peak(quiet), 0);
      expect(amplitudeToDb(0), double.negativeInfinity);
      expect(concat([quiet, x]).length, quiet.length + x.length);
    });

    test('rendering is deterministic', () {
      Phrase make() => renderPhrase(const [
        SynthNote(60, vibratoRateHz: 6, vibratoDepthCents: 40),
        SynthNote(
          62,
          scoopCents: -100,
          scoopDuration: Duration(milliseconds: 60),
        ),
      ], sampleRate: 44100);
      expect(make().samples, make().samples);
    });
  });
}
