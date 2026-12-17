import 'dart:math' as math;
import 'dart:typed_data';

/// Pitch candidates for every frame, from the probabilistic first stage of
/// pYIN (M. Mauch and S. Dixon, "pYIN: A fundamental frequency estimator
/// using probabilistic threshold distributions", ICASSP 2014), built on YIN
/// (A. de Cheveigné and H. Kawahara, "YIN, a fundamental frequency estimator
/// for speech and music", JASA 111(4), 2002).
///
/// Candidates are stored flat: frame `i` owns `freq[start[i]..start[i+1])`
/// and the matching `prob` entries.
final class YinCandidates {
  YinCandidates({
    required this.start,
    required this.freq,
    required this.prob,
    required this.aperiodicity,
    required this.power,
  });

  /// Offsets into [freq] / [prob]; length = frames + 1.
  final Int32List start;

  /// Candidate frequencies in Hz (parabolically interpolated).
  final Float64List freq;

  /// Candidate probabilities; per frame they sum to at most 1.
  final Float64List prob;

  /// Per frame: the smallest value of the cumulative mean normalised
  /// difference d′ in the search range (1 where the frame was not analysed).
  /// For a periodic signal in white noise d′ at the period is about
  /// noise power / total power, so this doubles as an SNR estimate.
  final Float64List aperiodicity;

  /// Per frame: mean square of the analysis window (of `powerSignal` when
  /// given, so levels are measured before any pre-filtering).
  final Float64List power;

  int get frameCount => start.length - 1;
}

/// The pYIN threshold prior: 100 thresholds 0.01…1.00 with probabilities
/// from a Beta(2, 18) distribution (mean 0.1), the paper's default.
Float64List betaThresholdPrior({double alpha = 2, double beta = 18}) {
  final p = Float64List(_thresholdCount);
  var sum = 0.0;
  for (var i = 0; i < _thresholdCount; i++) {
    final s = (i + 1) / _thresholdCount;
    // Evaluate at s − 0.005 (bin centre) so that s = 1 does not give 0.
    final x = s - 0.5 / _thresholdCount;
    final v = math.pow(x, alpha - 1) * math.pow(1 - x, beta - 1);
    p[i] = v.toDouble();
    sum += p[i];
  }
  for (var i = 0; i < _thresholdCount; i++) {
    p[i] /= sum;
  }
  return p;
}

const int _thresholdCount = 100;

/// Probability given to the global minimum for thresholds that no dip falls
/// below (pYIN's p_a = 0.01).
const double _absoluteMinimumWeight = 0.01;

/// Runs the YIN difference function on frames centred at `i * hop` and turns
/// each frame's dips into pYIN candidates.
///
/// Window: [windowSize] samples for the sum, plus the largest lag, centred
/// on the frame. Frames quieter than [silenceFloor] (mean square) or more
/// than [relativeFloorDb] below the loudest frame get no candidates: they
/// cannot be sung notes and d′ is meaningless on digital silence.
YinCandidates yinCandidates(
  Float64List signal, {
  Float64List? powerSignal,
  required int sampleRate,
  required int hop,
  required double minHz,
  required double maxHz,
  int? windowSize,
  double silenceFloor = 1e-8, // −80 dBFS mean square
  double relativeFloorDb = 45,
}) {
  final tauMax = (sampleRate / minHz).ceil() + 1;
  // Dips are searched up to an octave above maxHz so that a pitch above the
  // range is recognised (and dropped) instead of its period's double being
  // taken as the first dip, which would fold it down an octave.
  final tauSearch = math.max(2, (sampleRate / (2 * maxHz)).floor());
  // Range check with one 20-cent HMM bin of slack (the HMM's bin grid makes
  // the exact cut), so a tone at exactly maxHz is not lost to rounding.
  const slack = 1.0116; // 2^(20/1200)
  final maxPeriod = sampleRate / minHz * slack;
  final minPeriod = sampleRate / maxHz / slack;
  final w = windowSize ?? math.max((0.032 * sampleRate).round(), tauMax);
  final span = w + tauMax;
  final frames = signal.isEmpty ? 0 : (signal.length - 1) ~/ hop + 1;

  // Zero-padded copy so frames near the edges need no bounds checks.
  final pad = span;
  final x = Float64List(signal.length + 2 * pad)..setAll(pad, signal);

  // Prefix sums of squares for the frame powers.
  final levels = powerSignal ?? signal;
  assert(levels.length == signal.length, 'powerSignal length differs');
  final sq = Float64List(x.length + 1);
  for (var i = 0; i < x.length; i++) {
    final v = i >= pad && i - pad < levels.length ? levels[i - pad] : 0.0;
    sq[i + 1] = sq[i] + v * v;
  }

  final power = Float64List(frames);
  var loudest = 0.0;
  for (var f = 0; f < frames; f++) {
    final s = pad + f * hop - span ~/ 2;
    power[f] = (sq[s + span] - sq[s]) / span;
    if (power[f] > loudest) loudest = power[f];
  }
  final gate = math.max(
    silenceFloor,
    loudest * math.pow(10, -relativeFloorDb / 10),
  );

  final prior = betaThresholdPrior();
  final d = Float64List(tauMax + 1);
  final dn = Float64List(tauMax + 1);
  final dipTau = Int32List(tauMax);
  final dipProb = Float64List(tauMax);
  final dipValue = Float64List(tauMax);
  final aperiodicity = Float64List(frames)..fillRange(0, frames, 1);

  final starts = Int32List(frames + 1);
  final freqOut = <double>[];
  final probOut = <double>[];

  for (var f = 0; f < frames; f++) {
    starts[f] = freqOut.length;
    if (power[f] < gate) continue;

    // Difference function d(τ) = Σ (x_j − x_{j+τ})², YIN step 2.
    d[0] = 0;
    // Each lag's window pair is centred on the frame centre c: x_j runs
    // over [c − (w + τ)/2, …) and x_{j+τ} over the same span shifted by τ,
    // so the frame is centred at hop·i whatever the pitch.
    final c = pad + f * hop;
    for (var tau = 1; tau <= tauMax; tau++) {
      final b = c - (w + tau) ~/ 2;
      final o = b + tau;
      // Four independent sums: shorter dependency chains (faster in AOT).
      var a0 = 0.0, a1 = 0.0, a2 = 0.0, a3 = 0.0;
      var j = 0;
      for (; j + 3 < w; j += 4) {
        final e0 = x[b + j] - x[o + j];
        final e1 = x[b + j + 1] - x[o + j + 1];
        final e2 = x[b + j + 2] - x[o + j + 2];
        final e3 = x[b + j + 3] - x[o + j + 3];
        a0 += e0 * e0;
        a1 += e1 * e1;
        a2 += e2 * e2;
        a3 += e3 * e3;
      }
      for (; j < w; j++) {
        final e = x[b + j] - x[o + j];
        a0 += e * e;
      }
      d[tau] = (a0 + a1) + (a2 + a3);
    }

    // Cumulative mean normalised difference d′, YIN step 3.
    dn[0] = 1;
    var running = 0.0;
    for (var tau = 1; tau <= tauMax; tau++) {
      running += d[tau];
      dn[tau] = running > 0 ? d[tau] * tau / running : 1;
    }

    // Dips (local minima) in the search range, in order of lag.
    var dips = 0;
    var globalMin = double.infinity;
    var globalTau = -1;
    for (var tau = tauSearch; tau < tauMax; tau++) {
      final v = dn[tau];
      if (v < dn[tau - 1] && v <= dn[tau + 1]) {
        dipTau[dips] = tau;
        dipValue[dips] = _vertexValue(dn, tau);
        dipProb[dips] = 0;
        dips++;
      }
    }
    for (var k = 0; k < dips; k++) {
      if (dipValue[k] < globalMin) {
        globalMin = dipValue[k];
        globalTau = dipTau[k];
      }
    }
    if (globalTau < 0) continue;
    aperiodicity[f] = globalMin.clamp(0, 1).toDouble();

    // pYIN: for each threshold, the first dip below it takes the prior
    // mass; thresholds below every dip give p_a × mass to the global minimum.
    var fallback = 0.0;
    for (var i = 0; i < _thresholdCount; i++) {
      final threshold = (i + 1) / _thresholdCount;
      var k = 0;
      while (k < dips && dipValue[k] >= threshold) {
        k++;
      }
      if (k < dips) {
        dipProb[k] += prior[i];
      } else {
        fallback += prior[i] * _absoluteMinimumWeight;
      }
    }

    // Every threshold's mass went to a dip or to the fallback; globalTau
    // is itself a dip, so the fallback joins it. Candidates outside
    // [minHz, maxHz] are dropped with their mass (a pitch above the range
    // leaves the frame without in-range evidence, so it reads as unvoiced).
    // A clearly periodic dip above the range (d′ < 0.2) means the pitch is
    // too high; its multiples (2–4 × the lag, ±3 %) are subharmonics, not
    // a lower note, so they are dropped too.
    var highPeriod = 0.0;
    for (var k = 0; k < dips; k++) {
      if (dipValue[k] >= _clearDip) continue;
      final period = _refineLag(d, dipTau[k], tauMax);
      if (period < minPeriod) highPeriod = period;
      break;
    }
    for (var k = 0; k < dips; k++) {
      final p = dipProb[k] + (dipTau[k] == globalTau ? fallback : 0);
      if (p <= 0) continue;
      final period = _refineLag(d, dipTau[k], tauMax);
      if (period < minPeriod || period > maxPeriod) continue;
      if (highPeriod > 0 && _isMultiple(period, highPeriod)) continue;
      freqOut.add(sampleRate / period);
      probOut.add(p);
    }
  }
  starts[frames] = freqOut.length;

  return YinCandidates(
    start: starts,
    freq: Float64List.fromList(freqOut),
    prob: Float64List.fromList(probOut),
    aperiodicity: aperiodicity,
    power: power,
  );
}

/// d′ below this marks a clearly periodic dip.
const double _clearDip = 0.2;

/// Whether [period] is 2, 3 or 4 times [base], within 3 %.
bool _isMultiple(double period, double base) {
  for (var m = 2; m <= 4; m++) {
    if ((period / (m * base) - 1).abs() <= 0.03) return true;
  }
  return false;
}

/// The minimum of the parabola through d′ at [tau] − 1, [tau], [tau] + 1.
///
/// At short lags (high voices) the true period falls between samples and
/// d′ at the nearest integer lag can be far above the real minimum, which
/// would hand the threshold stage to the octave below; judging each dip by
/// its interpolated minimum avoids that.
double _vertexValue(Float64List dn, int tau) {
  final a = dn[tau - 1];
  final b = dn[tau];
  final c = dn[tau + 1];
  final denom = a - 2 * b + c;
  if (denom <= 0) return b;
  final v = b - (a - c) * (a - c) / (8 * denom);
  return v < 0 ? 0 : v;
}

/// Parabolic interpolation around lag [tau] (YIN step 5). Done on the raw
/// difference d(τ), which is symmetric about the true period; d′ carries a
/// slope from its normalisation that would bias the vertex.
double _refineLag(Float64List d, int tau, int tauMax) {
  if (tau <= 1 || tau >= tauMax) return tau.toDouble();
  final a = d[tau - 1];
  final b = d[tau];
  final c = d[tau + 1];
  final denom = a - 2 * b + c;
  if (denom <= 0) return tau.toDouble();
  final shift = 0.5 * (a - c) / denom;
  return tau + shift.clamp(-1, 1);
}
