// Unit tests for the band-limited resampler and the YIN pre-filter
// (lib/src/dsp/): unity gain in the pass band, no aliasing from above the
// new Nyquist frequency, 16 kHz passes through unchanged.
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pitch_analysis/src/dsp/low_pass.dart';
import 'package:pitch_analysis/src/dsp/resample.dart';
import 'package:test/test.dart';

Float32List sine(double hz, int rate, {double seconds = 0.5}) {
  final n = (seconds * rate).round();
  return Float32List.fromList([
    for (var i = 0; i < n; i++) 0.5 * math.sin(2 * math.pi * hz * i / rate),
  ]);
}

/// RMS of the middle half (away from the filter's edge effects).
double middleRms(List<double> x) {
  final a = x.length ~/ 4;
  final b = x.length - a;
  var sum = 0.0;
  for (var i = a; i < b; i++) {
    sum += x[i] * x[i];
  }
  return math.sqrt(sum / (b - a));
}

double db(double ratio) => 20 * math.log(ratio) / math.ln10;

void main() {
  const inputRms = 0.5 / math.sqrt2;

  group('resample to 16 kHz', () {
    for (final rate in [8000, 11025, 22050, 32000, 44100, 48000]) {
      test('$rate Hz: 1 kHz passes at unity gain (±0.1 dB)', () {
        final out = resample(sine(1000, rate), rate, 16000);
        expect(out.length, (0.5 * rate).round() * 16000 ~/ rate);
        expect(db(middleRms(out) / inputRms).abs(), lessThan(0.1));
      });
    }

    test('44.1 kHz: a 1 kHz tone keeps its frequency (zero crossings)', () {
      final out = resample(sine(1000, 44100, seconds: 1), 44100, 16000);
      var crossings = 0;
      for (var i = 1; i < out.length; i++) {
        if (out[i - 1] < 0 && out[i] >= 0) crossings++;
      }
      expect(crossings, inInclusiveRange(999, 1001));
    });

    for (final (rate, hz) in [
      (44100, 9000.0),
      (44100, 12000.0),
      (44100, 20000.0),
      (48000, 8500.0),
      (48000, 15000.0),
    ]) {
      test('$rate Hz: $hz Hz (above 8 kHz) is removed, not aliased', () {
        final out = resample(sine(hz, rate), rate, 16000);
        expect(db(middleRms(out) / inputRms), lessThan(-60));
      });
    }

    test('6 kHz (pass band edge region) still passes within 1 dB', () {
      final out = resample(sine(6000, 44100), 44100, 16000);
      expect(db(middleRms(out) / inputRms).abs(), lessThan(1));
    });

    test('16 kHz input passes through unchanged', () {
      final input = sine(440, 16000);
      final out = resample(input, 16000, 16000);
      expect(out.length, input.length);
      for (var i = 0; i < input.length; i++) {
        expect(out[i], input[i]);
      }
    });

    test('empty input gives empty output', () {
      expect(resample(Float32List(0), 44100, 16000), isEmpty);
    });
  });

  group('YIN pre-filter (low pass 2.5/3.5 kHz)', () {
    Float64List f64(Float32List x) => Float64List.fromList(x);

    test('1 kHz passes, 5 kHz is attenuated by at least 55 dB', () {
      final pass = lowPass(
        f64(sine(1000, 16000)),
        16000,
        passHz: 2500,
        stopHz: 3500,
      );
      final stop = lowPass(
        f64(sine(5000, 16000)),
        16000,
        passHz: 2500,
        stopHz: 3500,
      );
      expect(db(middleRms(pass) / inputRms).abs(), lessThan(0.05));
      expect(db(middleRms(stop) / inputRms), lessThan(-55));
    });

    test('is zero-phase: a 500 Hz sine is not delayed', () {
      final input = f64(sine(500, 16000));
      final out = lowPass(input, 16000, passHz: 2500, stopHz: 3500);
      for (var i = 4000; i < 4100; i++) {
        expect(out[i], closeTo(input[i], 1e-3));
      }
    });
  });
}
