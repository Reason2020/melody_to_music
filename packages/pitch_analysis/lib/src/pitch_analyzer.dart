import 'dart:math' as math;
import 'dart:typed_data';

import 'dsp/low_pass.dart';
import 'dsp/resample.dart';
import 'f0/pyin_hmm.dart';
import 'f0/yin.dart';
import 'notes/segmenter.dart';
import 'notes/tuning.dart';
import 'pitch_analysis_types.dart';

/// Analyses a recorded, monophonic sung phrase (ADR 0011, M11 step B).
///
/// Pipeline:
/// 1. downsample to [PitchAnalysisSettings.analysisRate] with a
///    Kaiser-windowed sinc low-pass (no aliasing);
/// 2. pYIN pitch candidates (Mauch & Dixon, ICASSP 2014; YIN by de Cheveigné
///    & Kawahara, JASA 2002) every [PitchAnalysisSettings.hop];
/// 3. an HMM over 20-cent pitch bins × voiced/unvoiced, decoded with Viterbi
///    over the whole phrase, which settles octave errors and voicing;
/// 4. note segmentation (unvoiced gaps, stable semitone changes; vibrato,
///    scoops and blips do not make notes);
/// 5. a phrase tuning offset (circular mean of the note pitches), used to
///    round each note to a MIDI number;
/// 6. a verdict, so the app can explain an unusable recording.
///
/// Deterministic: the same samples always give the same result.
final class PitchAnalyzer {
  const PitchAnalyzer({this.settings = const PitchAnalysisSettings()});

  final PitchAnalysisSettings settings;

  /// Shortest recording analysed.
  static const Duration minRecording = Duration(milliseconds: 100);

  /// Peak level below which the recording is too quiet (≈ −45 dBFS).
  static const double quietPeakDb = -45;

  /// Estimated signal-to-noise ratio below which pitches are not trusted.
  ///
  /// Calibrated on synthetic melodies (60 noise seeds each, SNR against the
  /// active signal level): with white noise the notes stay right down to
  /// about 3 dB, but with swelling band-limited breath noise wrong notes
  /// appear at about 7 dB nominal, where the estimate is at most 6.4 dB;
  /// at 10 dB nominal the estimate is at least 8.1 dB. 7 dB sits between.
  static const double noisySnrDb = 7;

  /// Pre-filter for the pitch tracker: partials above about 3 kHz add
  /// nothing to a 70–1000 Hz pitch but make the difference function too
  /// sharp to sample at whole-sample lags (octave errors on bright voices).
  static const double yinPassHz = 2500;
  static const double yinStopHz = 3500;

  /// Notes whose mean voiced probability is below this are noise.
  static const double _minNoteConfidence = 0.02;

  /// Longest recording accepted. The app records phrases of up to about
  /// 15 s; the limit guards memory: the analysis keeps several 64-bit copies
  /// of the 16 kHz signal (resampled, pre-filtered, padded) plus the
  /// Viterbi back-pointers (2 × 231 states per 10 ms frame), roughly 0.5 MB
  /// per second of audio, so 60 s is already about 30 MB.
  static const Duration maxRecording = Duration(seconds: 60);

  /// Analyses mono [samples] (−1…1) recorded at [sampleRate] Hz.
  ///
  /// Expects a phrase of up to about 15 s. Throws [ArgumentError] for a
  /// non-positive [sampleRate], invalid [settings], more than
  /// [maxRecording] of audio, or NaN / infinite samples (a broken capture
  /// would otherwise turn every level and the noise check into NaN).
  PitchAnalysis analyze(Float32List samples, int sampleRate) {
    if (sampleRate <= 0) {
      throw ArgumentError.value(sampleRate, 'sampleRate', 'must be positive');
    }
    _checkSettings(settings);
    if (samples.length * 1e6 / sampleRate > maxRecording.inMicroseconds) {
      throw ArgumentError.value(
        samples.length,
        'samples',
        'longer than ${maxRecording.inSeconds} s at $sampleRate Hz',
      );
    }
    for (var i = 0; i < samples.length; i++) {
      if (!samples[i].isFinite) {
        throw ArgumentError.value(
          samples[i],
          'samples[$i]',
          'must be finite (no NaN or infinity)',
        );
      }
    }
    final rate = settings.analysisRate;
    final hopMicros = settings.hop.inMicroseconds;
    final hop = math.max(1, (rate * hopMicros / 1e6).round());
    final analysisLength = (samples.length * rate) ~/ sampleRate;
    final frameCount = analysisLength == 0
        ? 0
        : (analysisLength - 1) ~/ hop + 1;

    PitchAnalysis empty(AnalysisVerdict verdict) => PitchAnalysis(
      notes: const [],
      track: F0Track(
        hop: settings.hop,
        hz: List<double?>.filled(frameCount, null),
        voicedProbability: List<double>.filled(frameCount, 0),
      ),
      tuningOffsetCents: 0,
      verdict: verdict,
    );

    if (samples.length * 1e6 / sampleRate < minRecording.inMicroseconds) {
      return empty(AnalysisVerdict.tooShort);
    }
    var peak = 0.0;
    for (final s in samples) {
      final a = s.abs();
      if (a > peak) peak = a;
    }
    if (peak < math.pow(10, quietPeakDb / 20)) {
      return empty(AnalysisVerdict.tooQuiet);
    }

    // 1–3: pitch track.
    final signal = resample(samples, sampleRate, rate);
    final candidates = yinCandidates(
      lowPass(signal, rate, passHz: yinPassHz, stopHz: yinStopHz),
      powerSignal: signal,
      sampleRate: rate,
      hop: hop,
      minHz: settings.minHz,
      maxHz: settings.maxHz,
    );
    final path = PitchHmm(
      minHz: settings.minHz,
      maxHz: settings.maxHz,
    ).decode(candidates);
    final frames = path.length;
    final midi = Float64List(frames);
    for (var f = 0; f < frames; f++) {
      midi[f] = path.hz[f].isNaN ? double.nan : hzToMidi(path.hz[f]);
    }
    final track = F0Track(
      hop: settings.hop,
      hz: [for (final h in path.hz) h.isNaN ? null : h],
      voicedProbability: path.voicedProbability.toList(),
    );

    // 4: notes, quantised against a provisional tuning from all frames.
    final noiseFloor = _pauseNoisePower(candidates, path);
    final provisional = tuningOffsetSemitones(midi, path.voicedProbability);
    // Structural minimum for the segmenter (N frames span N − 1 hops); the
    // exact 80 ms rule is applied afterwards with sub-frame resolution.
    final minNoteFrames =
        math.max(
          0,
          (settings.minNoteLength.inMicroseconds / hopMicros).ceil(),
        ) +
        1;
    final segments =
        segmentNotes(
              midi,
              path.voicedProbability,
              minNoteFrames: minNoteFrames,
              offsetSemitones: provisional,
            )
            .where(
              (s) =>
                  s.confidence >= _minNoteConfidence &&
                  !_tooShort(
                    s,
                    path,
                    signal,
                    hop,
                    hopMicros,
                    noiseFloor,
                    settings.minNoteLength.inMicroseconds,
                  ),
            )
            .toList();

    if (segments.isEmpty) {
      return PitchAnalysis(
        notes: const [],
        track: track,
        tuningOffsetCents: 0,
        verdict: AnalysisVerdict.nothingSung,
      );
    }

    // 5: tuning from the notes, then rounding; neighbours that now round to
    // the same MIDI number without a gap are one note.
    final offset = tuningOffsetSemitones(
      [for (final s in segments) s.pitch],
      [for (final s in segments) s.length.toDouble()],
    );
    final merged = _mergeSameNote(segments, offset);

    // 6: is the noise too strong to trust these notes?
    final snr = _estimateSnrDb(candidates, merged, path);
    if (snr < noisySnrDb) {
      return PitchAnalysis(
        notes: const [],
        track: track,
        tuningOffsetCents: 0,
        verdict: AnalysisVerdict.tooNoisy,
      );
    }

    // Timing: frame i is centred at hop·i and its window spans about
    // ±23 ms, so a frame turns voiced roughly when its centre reaches the
    // sound (measured: onsets 0 to −10 ms, last voiced frame 0 to +10 ms
    // after the sound stops). A note therefore starts at its first frame's
    // centre and ends at its last frame's centre, or where the next note
    // starts when they are legato.
    Duration at(int frame) => Duration(microseconds: frame * hopMicros);
    final notes = <SungNote>[];
    for (var k = 0; k < merged.length; k++) {
      final s = merged[k];
      final legato = k + 1 < merged.length && merged[k + 1].start == s.end;
      final midi = roundWithOffset(s.pitch, offset);
      notes.add(
        SungNote(
          midi: midi,
          cents: (s.pitch - midi) * 100,
          start: at(s.start),
          end: at(legato ? s.end : s.end - 1),
          confidence: s.confidence,
        ),
      );
    }
    return PitchAnalysis(
      notes: notes,
      track: track,
      tuningOffsetCents: offset * 100,
      verdict: AnalysisVerdict.ok,
    );
  }
}

/// Checks [s] at run time (its constructor only asserts, and asserts are
/// off in release builds).
void _checkSettings(PitchAnalysisSettings s) {
  if (!(s.minHz > 0)) {
    throw ArgumentError.value(s.minHz, 'settings.minHz', 'must be positive');
  }
  if (!(s.maxHz > s.minHz)) {
    throw ArgumentError.value(s.maxHz, 'settings.maxHz', 'must be > minHz');
  }
  if (s.hop <= Duration.zero) {
    throw ArgumentError.value(s.hop, 'settings.hop', 'must be positive');
  }
  if (s.analysisRate < _minAnalysisRate) {
    throw ArgumentError.value(
      s.analysisRate,
      'settings.analysisRate',
      'must be at least $_minAnalysisRate Hz (the pitch pre-filter stops at '
          '${PitchAnalyzer.yinStopHz.round()} Hz, which needs a Nyquist '
          'frequency above it)',
    );
  }
  // At least 8 samples per period, so the period dip (and the octave above
  // it, searched to reject too-high pitches) can be found and interpolated;
  // and the fundamental must lie in the pre-filter's pass band.
  final limit = math.min(s.analysisRate / 8, PitchAnalyzer.yinPassHz);
  if (s.maxHz > limit) {
    throw ArgumentError.value(
      s.maxHz,
      'settings.maxHz',
      'must be at most ${limit.round()} Hz at ${s.analysisRate} Hz',
    );
  }
}

const int _minAnalysisRate = 8000;

/// Whether [s] is shorter than [PitchAnalysisSettings.minNoteLength]
/// (criterion 2: notes under 80 ms are dropped).
///
/// Two measures, and a note is dropped only when both call it short:
/// - [_effectiveFrames], from the voicing, which separates 70 ms from 80 ms
///   in clean recordings but reads short in noise (noise costs a note its
///   edge frames: a 90 ms note at 10 dB SNR reads like a clean 70 ms one);
/// - [_soundingMicros], from the energy envelope above the noise floor,
///   which is unaffected by steady noise. It measures between the
///   half-amplitude points, so it reads shorter than the note by the
///   attack and release below half amplitude (25 ms for the synthetic
///   test notes: 20 ms attack, 30 ms release); hence the 0.7 factor
///   (0.7 × 80 ms = 56 ms ≈ an 80 ms note). Swelling breath noise makes it
///   read longer, so in breath noise borderline notes tend to be kept.
///
/// Measured (synthetic, 16 kHz): clean 70 ms dropped, 80 ms and 90 ms kept;
/// white noise at 10 dB, 90 ms kept in 20 of 20 seeds. Real voices have
/// softer onsets; recheck on the recorded fixtures (M11 B5).
bool _tooShort(
  NoteSegment s,
  PitchPath path,
  Float64List signal,
  int hop,
  int hopMicros,
  double noiseFloor,
  int min,
) {
  if (_effectiveFrames(s, path.voicedProbability) * hopMicros >= min) {
    return false;
  }
  return _soundingMicros(s, signal, hop, hopMicros, noiseFloor) < 0.7 * min;
}

/// How many frames' worth of sound the note really has, with sub-frame
/// resolution: each frame counts min(1, p / p̂), where p is its voiced
/// probability and p̂ the note's typical (median inner-frame) value.
///
/// Whole frames cannot tell a 70 ms note from an 80 ms one (the ±23 ms
/// window makes both 10 voiced frames), but the edge frames' voicing rises
/// and falls with how much of their window the note fills. Measured on
/// synthetic notes: 70 ms → 7.4, 75 ms → 7.9, 80 ms → 8.4, 90 ms → 9.4.
/// Normalising by p̂ keeps the measure independent of noise, which lowers
/// every frame's probability alike.
double _effectiveFrames(NoteSegment s, Float64List voicedProbability) {
  final inner = s.length >= 7
      ? voicedProbability.sublist(s.start + 2, s.end - 2)
      : voicedProbability.sublist(s.start, s.end);
  final sorted = Float64List.fromList(inner)..sort();
  final typical = s.length >= 7 ? sorted[sorted.length ~/ 2] : sorted.last;
  if (typical <= 0) return 0;
  var sum = 0.0;
  for (var f = s.start; f < s.end; f++) {
    sum += math.min(1, voicedProbability[f] / typical);
  }
  return sum;
}

/// Time between the half-amplitude points of the note's energy envelope
/// (5 ms blocks, [noiseFloor] subtracted), searched up to 40 ms either side
/// of the note's frames.
double _soundingMicros(
  NoteSegment s,
  Float64List signal,
  int hop,
  int hopMicros,
  double noiseFloor,
) {
  final block = math.max(1, hop ~/ 2);
  final blockMicros = hopMicros / 2;
  final firstBlock = math.max(0, (s.start * hop - 4 * hop) ~/ block);
  final lastBlock = math.min(
    signal.length ~/ block - 1,
    ((s.end - 1) * hop + 4 * hop) ~/ block,
  );
  if (lastBlock < firstBlock) return 0;
  final power = Float64List(lastBlock - firstBlock + 1);
  for (var b = firstBlock; b <= lastBlock; b++) {
    var sum = 0.0;
    for (var i = b * block; i < (b + 1) * block; i++) {
      sum += signal[i] * signal[i];
    }
    power[b - firstBlock] = sum / block - noiseFloor;
  }
  // Typical level: median over the middle half of the note's frames.
  final from = ((s.start + s.length / 4) * hop / block).floor() - firstBlock;
  final to = ((s.end - 1 - s.length / 4) * hop / block).ceil() - firstBlock;
  final core = <double>[
    for (var b = math.max(0, from); b <= math.min(power.length - 1, to); b++)
      power[b],
  ]..sort();
  if (core.isEmpty) return 0;
  final typical = core[core.length ~/ 2];
  if (typical <= 0) return 0;
  final threshold = 0.25 * typical; // half amplitude
  var first = -1;
  var last = -1;
  for (var b = 0; b < power.length; b++) {
    if (power[b] >= threshold) {
      if (first < 0) first = b;
      last = b;
    }
  }
  return first < 0 ? 0 : (last - first + 1) * blockMicros;
}

/// Mean power of the frames well away from any voiced frame (pauses), or 0
/// when there are fewer than 10 of them.
double _pauseNoisePower(YinCandidates c, PitchPath path) {
  var sum = 0.0;
  var count = 0;
  for (var f = 0; f < c.frameCount; f++) {
    var nearVoiced = false;
    for (
      var g = math.max(0, f - 3);
      g <= math.min(c.frameCount - 1, f + 3);
      g++
    ) {
      if (!path.hz[g].isNaN) {
        nearVoiced = true;
        break;
      }
    }
    if (!nearVoiced) {
      sum += c.power[f];
      count++;
    }
  }
  return count >= 10 ? sum / count : 0;
}

List<NoteSegment> _mergeSameNote(List<NoteSegment> segments, double offset) {
  final out = <NoteSegment>[];
  for (final s in segments) {
    if (out.isNotEmpty) {
      final last = out.last;
      if (last.end == s.start &&
          roundWithOffset(last.pitch, offset) ==
              roundWithOffset(s.pitch, offset)) {
        final total = last.length + s.length;
        out[out.length - 1] = NoteSegment(
          start: last.start,
          end: s.end,
          pitch: (last.pitch * last.length + s.pitch * s.length) / total,
          confidence:
              (last.confidence * last.length + s.confidence * s.length) / total,
        );
        continue;
      }
    }
    out.add(s);
  }
  return out;
}

/// Estimated SNR of the sung notes in dB.
///
/// With enough frames outside the notes (pauses, the lead-in before
/// singing), noise power is the **mean** power of those frames and signal
/// power the mean over the notes, minus the noise. Means rather than
/// medians: breath-like noise swells and fades, so a median of the pause
/// frames lands in the quiet part of the swells and underestimates the
/// noise that sits under the notes (with medians, synthetic breath noise
/// at 10 dB was called too noisy in 6 of 20 seeds; with means in 0 of 60).
///
/// To recheck on real recordings (M11 B5): a singer's audible breaths in
/// the pauses raise the mean pause power, so a clean but breathy take could
/// read as noisier than it is.
///
/// Without pauses it falls back on YIN's aperiodicity: for a periodic
/// signal in white noise, d′ at the period ≈ noise / (signal + noise)
/// (de Cheveigné & Kawahara 2002, §II.C), so SNR ≈ (1 − a) / a.
double _estimateSnrDb(
  YinCandidates c,
  List<NoteSegment> notes,
  PitchPath path,
) {
  final inNote = List<bool>.filled(c.frameCount, false);
  final notePower = <double>[];
  final noteAperiodicity = <double>[];
  for (final n in notes) {
    for (var f = n.start; f < n.end; f++) {
      inNote[f] = true;
      notePower.add(c.power[f]);
      noteAperiodicity.add(c.aperiodicity[f]);
    }
  }
  final pausePower = <double>[];
  for (var f = 0; f < c.frameCount; f++) {
    // Skip frames next to a note: their window overlaps the singing.
    final nearNote =
        inNote[f] ||
        (f > 2 && inNote[f - 3]) ||
        (f + 3 < c.frameCount && inNote[f + 3]);
    if (!nearNote && path.hz[f].isNaN) pausePower.add(c.power[f]);
  }
  if (pausePower.length >= 10) {
    final noise = _mean(pausePower);
    final total = _mean(notePower);
    final signal = total - noise;
    if (noise <= 0) return double.infinity;
    if (signal <= 0) return double.negativeInfinity;
    return 10 * math.log(signal / noise) / math.ln10;
  }
  final a = _median(noteAperiodicity).clamp(1e-6, 1 - 1e-6);
  return 10 * math.log((1 - a) / a) / math.ln10;
}

double _mean(List<double> values) =>
    values.fold<double>(0, (a, b) => a + b) / values.length;

double _median(List<double> values) {
  final sorted = List<double>.of(values)..sort();
  final m = sorted.length ~/ 2;
  return sorted.length.isOdd ? sorted[m] : (sorted[m - 1] + sorted[m]) / 2;
}
