import 'dart:math' as math;
import 'dart:typed_data';

import 'low_pass.dart';

/// Band-limited sample-rate conversion with a Kaiser-windowed sinc filter
/// (J. O. Smith, "Digital Audio Resampling Home Page", CCRMA, 2002; Kaiser
/// window design formulas from Oppenheim & Schafer, *Discrete-Time Signal
/// Processing*, 3rd ed., §7.6).
///
/// The low-pass passes up to 40 % of the lower of the two rates (6.4 kHz
/// for 16 kHz output) and stops ([stopbandDb] attenuation) from 50 %, the
/// Nyquist frequency of the lower rate, so nothing folds back. The pitch
/// tracker only needs the voice's lower harmonics, so the gentle 40–50 %
/// transition keeps the filter short (about 140 taps for 44.1 → 16 kHz).
///
/// The filter is tabulated at [_tableResolution] points per input sample and
/// linearly interpolated, which works for any ratio, including 44.1 → 16 kHz
/// (160/441). Equal rates are copied unchanged.
Float64List resample(
  List<double> input,
  int fromRate,
  int toRate, {
  double stopbandDb = 80,
}) {
  if (fromRate <= 0 || toRate <= 0) {
    throw ArgumentError('sample rates must be positive: $fromRate, $toRate');
  }
  if (fromRate == toRate) return Float64List.fromList(input);

  final outLength = (input.length * toRate) ~/ fromRate;
  final out = Float64List(outLength);
  if (outLength == 0) return out;

  // Frequencies in cycles per *input* sample.
  final lowerRate = math.min(fromRate, toRate);
  final passEdge = 0.40 * lowerRate / fromRate;
  final stopEdge = 0.50 * lowerRate / fromRate;
  final cutoff = (passEdge + stopEdge) / 2;
  final transition = stopEdge - passEdge;

  // Kaiser design: taps and beta for the requested attenuation.
  final taps = ((stopbandDb - 7.95) / (14.36 * transition)).ceil() + 1;
  final halfLength = taps / 2; // in input samples
  final beta = stopbandDb > 50
      ? 0.1102 * (stopbandDb - 8.7)
      : 0.5842 * math.pow(stopbandDb - 21, 0.4) + 0.07886 * (stopbandDb - 21);
  final table = _filterTable(cutoff, halfLength, beta);

  final last = input.length - 1;
  for (var n = 0; n < outLength; n++) {
    // Exact position from integers, so long inputs do not drift.
    final t = n * fromRate / toRate;
    var kFirst = (t - halfLength).ceil();
    var kLast = (t + halfLength).floor();
    if (kFirst < 0) kFirst = 0;
    if (kLast > last) kLast = last;
    var acc = 0.0;
    for (var k = kFirst; k <= kLast; k++) {
      var x = (t - k).abs() * _tableResolution;
      final i = x.toInt();
      x -= i;
      final h = table[i] + x * (table[i + 1] - table[i]);
      acc += input[k] * h;
    }
    out[n] = acc;
  }
  return out;
}

const int _tableResolution = 512;

/// h(x) = 2·fc·sinc(2·fc·x)·kaiser(x / halfLength) for x in
/// [0, halfLength], sampled every 1/[_tableResolution] input samples.
/// Its sum over integer offsets is about 1, so the gain is unity.
Float64List _filterTable(double cutoff, double halfLength, double beta) {
  final size = (halfLength * _tableResolution).ceil() + 2;
  final table = Float64List(size);
  final i0Beta = besselI0(beta);
  for (var i = 0; i < size; i++) {
    final x = i / _tableResolution;
    if (x >= halfLength) {
      table[i] = 0;
      continue;
    }
    final arg = 2 * cutoff * x;
    final sinc = arg == 0 ? 1.0 : math.sin(math.pi * arg) / (math.pi * arg);
    final u = x / halfLength;
    final window = besselI0(beta * math.sqrt(1 - u * u)) / i0Beta;
    table[i] = 2 * cutoff * sinc * window;
  }
  return table;
}
