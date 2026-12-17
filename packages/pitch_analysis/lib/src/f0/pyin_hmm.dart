import 'dart:math' as math;
import 'dart:typed_data';

import 'yin.dart';

/// The pitch track chosen by the HMM: Hz per frame (NaN = unvoiced) and the
/// frame's voiced probability (sum of its pYIN candidate probabilities).
final class PitchPath {
  PitchPath(this.hz, this.voicedProbability);

  final Float64List hz;
  final Float64List voicedProbability;

  int get length => hz.length;
}

/// pYIN's second stage (Mauch & Dixon 2014, §2.2): a hidden Markov model
/// whose states are pitch bins on a log-frequency grid, each in a voiced and
/// an unvoiced copy, decoded with Viterbi over the whole phrase.
///
/// - Observations: a voiced bin gets [yinTrust] × the probability of the
///   candidates that fall in it; every unvoiced bin gets
///   (1 − yinTrust × Σ p) / bins, as in pYIN.
/// - Pitch transitions are local: a triangle of ±[maxStepBins] bins per frame
///   (±240 cents per 10 ms by default, enough for vibrato and fast glides),
///   mixed with a small probability [jumpProbability] of jumping anywhere so
///   that leaps (octaves and more) are reachable in one frame when the
///   evidence supports them. Viterbi takes the larger of the two terms
///   rather than their sum (a max-product approximation).
/// - Voicing stays with probability [voicingStay] per frame (pYIN: 0.99).
///
/// The output frequency of a voiced frame is the candidate nearest to the
/// decoded bin, so the bin width does not limit precision.
final class PitchHmm {
  PitchHmm({
    required this.minHz,
    required this.maxHz,
    this.binCents = 20,
    this.maxStepBins = 12,
    this.jumpProbability = 1e-4,
    this.voicingStay = 0.99,
    this.yinTrust = 0.5,
  }) : bins = (1200 * _log2(maxHz / minHz) / binCents).floor() + 1;

  final double minHz;
  final double maxHz;
  final double binCents;
  final int maxStepBins;
  final double jumpProbability;
  final double voicingStay;
  final double yinTrust;
  final int bins;

  /// Bin index (may be fractional) of [hz].
  double binOf(double hz) => 1200 * _log2(hz / minHz) / binCents;

  /// Centre frequency of bin [b].
  double hzOf(int b) => minHz * math.pow(2, b * binCents / 1200);

  PitchPath decode(YinCandidates c) {
    final frames = c.frameCount;
    final n = bins;
    final states = 2 * n;
    final hz = Float64List(frames)..fillRange(0, frames, double.nan);
    final voicedP = Float64List(frames);
    if (frames == 0) return PitchPath(hz, voicedP);

    // Log transition weights for a pitch step of |Δ| bins (triangle).
    final k = maxStepBins;
    var triSum = 0.0;
    for (var dlt = -k; dlt <= k; dlt++) {
      triSum += k + 1 - dlt.abs();
    }
    final logStep = Float64List(k + 1);
    for (var dlt = 0; dlt <= k; dlt++) {
      logStep[dlt] = math.log((1 - jumpProbability) * (k + 1 - dlt) / triSum);
    }
    final logJump = math.log(jumpProbability / n);
    final logStay = math.log(voicingStay);
    final logSwitch = math.log(1 - voicingStay);
    const logFloor = -60.0; // ≈ log(1e-26): voiced bin with no candidate

    var delta = Float64List(states);
    var next = Float64List(states);
    final obs = Float64List(states);
    final moved = Float64List(states); // best after the pitch transition
    final movedFrom = Int32List(states);
    final back = Int16List(frames * states);

    void observe(int f) {
      for (var b = 0; b < n; b++) {
        obs[b] = 0;
      }
      var sum = 0.0;
      for (var i = c.start[f]; i < c.start[f + 1]; i++) {
        final b = binOf(c.freq[i]).round();
        if (b < 0 || b >= n) continue;
        obs[b] += yinTrust * c.prob[i];
        sum += c.prob[i];
      }
      voicedP[f] = sum.clamp(0, 1).toDouble();
      final unvoiced = math.log(math.max(1 - yinTrust * sum, 1e-12) / n);
      for (var b = 0; b < n; b++) {
        obs[b] = obs[b] > 0 ? math.log(obs[b]) : logFloor;
        obs[n + b] = unvoiced;
      }
    }

    observe(0);
    final logInit = math.log(1 / states);
    for (var s = 0; s < states; s++) {
      delta[s] = logInit + obs[s];
    }

    for (var f = 1; f < frames; f++) {
      // Pitch transition within each voicing copy.
      for (var v = 0; v < 2; v++) {
        final base = v * n;
        var bestAll = -double.infinity;
        var bestAllAt = base;
        for (var b = 0; b < n; b++) {
          if (delta[base + b] > bestAll) {
            bestAll = delta[base + b];
            bestAllAt = base + b;
          }
        }
        for (var b = 0; b < n; b++) {
          var best = bestAll + logJump;
          var from = bestAllAt;
          final lo = math.max(0, b - k);
          final hi = math.min(n - 1, b + k);
          for (var p = lo; p <= hi; p++) {
            final cand = delta[base + p] + logStep[(b - p).abs()];
            if (cand > best) {
              best = cand;
              from = base + p;
            }
          }
          moved[base + b] = best;
          movedFrom[base + b] = from;
        }
      }
      // Voicing transition (same pitch bin) and observation.
      observe(f);
      final row = f * states;
      for (var b = 0; b < n; b++) {
        for (var v = 0; v < 2; v++) {
          final target = v * n + b;
          final same = moved[target] + logStay;
          final other = moved[(1 - v) * n + b] + logSwitch;
          if (same >= other) {
            next[target] = same + obs[target];
            back[row + target] = movedFrom[target];
          } else {
            next[target] = other + obs[target];
            back[row + target] = movedFrom[(1 - v) * n + b];
          }
        }
      }
      final tmp = delta;
      delta = next;
      next = tmp;
    }

    // Backtrack.
    var state = 0;
    for (var s = 1; s < states; s++) {
      if (delta[s] > delta[state]) state = s;
    }
    for (var f = frames - 1; f >= 0; f--) {
      if (state < n) hz[f] = _nearestCandidate(c, f, state);
      if (f > 0) state = back[f * states + state];
    }
    return PitchPath(hz, voicedP);
  }

  /// The frame's candidate closest to bin [b] (within 1.5 bins), else NaN.
  double _nearestCandidate(YinCandidates c, int f, int b) {
    var best = double.nan;
    var bestDist = 1.5;
    for (var i = c.start[f]; i < c.start[f + 1]; i++) {
      final dist = (binOf(c.freq[i]) - b).abs();
      if (dist <= bestDist) {
        bestDist = dist;
        best = c.freq[i];
      }
    }
    return best;
  }
}

double _log2(double x) => math.log(x) / math.ln2;
