import 'dart:math' as math;
import 'dart:typed_data';

/// Linear-phase FIR low-pass (Kaiser-windowed sinc; Oppenheim & Schafer
/// §7.6), applied with zero delay (the output is aligned with the input).
///
/// [passHz] is the end of the pass band, [stopHz] the start of the stop band
/// with [stopbandDb] attenuation.
///
/// Used before YIN: de Cheveigné & Kawahara (2002, §IV.A) report fewer
/// errors after low-pass filtering, and keeping only the partials below
/// about 3 kHz makes the difference function smooth enough to sample at
/// whole-sample lags, which prevents octave errors on bright voices and on
/// high voices with a missing fundamental.
Float64List lowPass(
  Float64List x,
  int sampleRate, {
  required double passHz,
  required double stopHz,
  double stopbandDb = 60,
}) {
  final fc = (passHz + stopHz) / 2 / sampleRate; // cycles per sample
  final transition = (stopHz - passHz) / sampleRate;
  var taps = ((stopbandDb - 7.95) / (14.36 * transition)).ceil() + 1;
  if (taps.isEven) taps++;
  final half = taps ~/ 2;
  final beta = stopbandDb > 50
      ? 0.1102 * (stopbandDb - 8.7)
      : 0.5842 * math.pow(stopbandDb - 21, 0.4) + 0.07886 * (stopbandDb - 21);
  final h = Float64List(taps);
  final i0Beta = besselI0(beta);
  var sum = 0.0;
  for (var k = -half; k <= half; k++) {
    final arg = 2 * fc * k;
    final sinc = k == 0 ? 1.0 : math.sin(math.pi * arg) / (math.pi * arg);
    final u = k / half;
    h[k + half] =
        2 * fc * sinc * besselI0(beta * math.sqrt(1 - u * u)) / i0Beta;
    sum += h[k + half];
  }
  for (var k = 0; k < taps; k++) {
    h[k] /= sum; // unity gain at DC
  }

  final n = x.length;
  final out = Float64List(n);
  for (var i = 0; i < n; i++) {
    final lo = math.max(-half, -i);
    final hi = math.min(half, n - 1 - i);
    var acc = 0.0;
    for (var k = lo; k <= hi; k++) {
      acc += x[i + k] * h[k + half];
    }
    out[i] = acc;
  }
  return out;
}

/// Modified Bessel function of the first kind, order 0 (power series).
double besselI0(double x) {
  var sum = 1.0;
  var term = 1.0;
  final half = x / 2;
  for (var k = 1; k < 50; k++) {
    term *= (half / k) * (half / k);
    sum += term;
    if (term < sum * 1e-16) break;
  }
  return sum;
}
