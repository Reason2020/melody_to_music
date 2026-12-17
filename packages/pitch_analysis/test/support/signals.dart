/// Deterministic synthetic signals for testing `pitch_analysis` (M11 step B,
/// task B2).
///
/// Everything here is pure Dart with no dependencies and no randomness except
/// through [SeededRandom], so every test signal is bit-for-bit reproducible.
///
/// Conventions used throughout:
/// - Pitch: 12-tone equal temperament, A4 = 440 Hz = MIDI 69 (the same
///   reference as `SungNote`).
/// - Levels: samples are −1…1 full scale; dBFS means `20·log10(amplitude)`
///   relative to 1.0 (so a full-scale peak is 0 dBFS).
/// - Frequency changes (vibrato, scoops, glides, note changes) are
///   phase-continuous: the phase is integrated sample by sample, so there are
///   no clicks from phase jumps.
/// - Signals can be rendered at any sample rate (e.g. 8000, 16000, 44100,
///   48000 Hz); harmonics are faded out before they reach the Nyquist
///   frequency so nothing aliases.
library;

import 'dart:math' as math;
import 'dart:typed_data';

/// Frequency in Hz of a (possibly fractional) MIDI number, A4 = 440 Hz = 69.
double midiToHz(double midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

/// Fractional MIDI number of a frequency in Hz, A4 = 440 Hz = 69.
double hzToMidi(double hz) => 69 + 12 * math.log(hz / 440) / math.ln2;

/// Linear amplitude of a level in dB (e.g. −6 dB → 0.501).
double dbToAmplitude(double db) => math.pow(10, db / 20).toDouble();

/// Level in dBFS of a linear amplitude; `-infinity` for 0.
double amplitudeToDb(double amplitude) => amplitude <= 0
    ? double.negativeInfinity
    : 20 * math.log(amplitude) / math.ln10;

/// Number of samples in [duration] at [sampleRate], rounded to the nearest
/// sample.
int samplesIn(Duration duration, int sampleRate) =>
    (duration.inMicroseconds * sampleRate / Duration.microsecondsPerSecond)
        .round();

/// Duration of [sampleCount] samples at [sampleRate].
Duration durationOf(int sampleCount, int sampleRate) => Duration(
  microseconds: (sampleCount * Duration.microsecondsPerSecond / sampleRate)
      .round(),
);

/// A small seeded pseudo-random generator (xorshift32), so noise is the same
/// on every run and every platform. Not for cryptography.
final class SeededRandom {
  /// Creates a generator; equal seeds give equal sequences.
  SeededRandom(int seed) : _state = _initialState(seed);

  int _state;
  double? _spareGaussian;

  static int _initialState(int seed) {
    // Spread the seed's bits (golden-ratio multiplier); xorshift needs a
    // non-zero state.
    final mixed = ((seed & 0xFFFFFFFF) * 0x9E3779B1 + 0x7F4A7C15) & 0xFFFFFFFF;
    return mixed == 0 ? 0x6D2B79F5 : mixed;
  }

  /// Next unsigned 32-bit value (Marsaglia's xorshift32: 13, 17, 5).
  int nextUint32() {
    var x = _state;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= x >> 17;
    x ^= (x << 5) & 0xFFFFFFFF;
    _state = x;
    return x;
  }

  /// Uniform in [0, 1).
  double nextDouble() => nextUint32() / 4294967296.0;

  /// Uniform in [min, max).
  double nextRange(double min, double max) => min + (max - min) * nextDouble();

  /// Standard normal (mean 0, standard deviation 1), by Box–Muller.
  double nextGaussian() {
    final spare = _spareGaussian;
    if (spare != null) {
      _spareGaussian = null;
      return spare;
    }
    // 1 − u keeps the logarithm's argument in (0, 1].
    final u1 = 1 - nextDouble();
    final u2 = nextDouble();
    final radius = math.sqrt(-2 * math.log(u1));
    _spareGaussian = radius * math.sin(2 * math.pi * u2);
    return radius * math.cos(2 * math.pi * u2);
  }
}

/// The tone colour of a synthetic voice: the relative amplitude of each
/// harmonic, starting with the fundamental.
final class Timbre {
  /// [harmonics]`[k]` is the amplitude of harmonic `k + 1` (index 0 is the
  /// fundamental). Amplitudes are relative; the rendered phrase is scaled to
  /// the requested peak level afterwards.
  const Timbre(this.harmonics);

  /// The harmonic amplitudes, fundamental first.
  final List<double> harmonics;

  /// A pure sine: the fundamental only.
  static const sine = Timbre([1]);

  /// A voice-like tone with 8 falling harmonics (roughly −3 dB per harmonic),
  /// like the synthetic voice used in the ADR 0011 spike.
  static const voice = Timbre([1, 0.7, 0.5, 0.35, 0.25, 0.18, 0.12, 0.08]);

  /// The fundamental 20 dB weaker than the strongest (2nd) harmonic, as in
  /// some low male voices and small phone microphones.
  static const weakFundamental = Timbre([0.1, 1, 0.8, 0.6, 0.4, 0.3, 0.2, 0.1]);

  /// No energy at all at the fundamental (the "missing fundamental"): the
  /// pitch heard is still the fundamental, from the harmonics' spacing.
  static const missingFundamental = Timbre([
    0,
    1,
    0.8,
    0.6,
    0.4,
    0.3,
    0.2,
    0.1,
  ]);
}

/// One note in a synthetic phrase. Durations include any scoop; [gapAfter]
/// is the silence before the next note.
final class SynthNote {
  /// A note at [midi] (equal temperament, A4 = 69), detuned by [cents].
  const SynthNote(
    this.midi, {
    this.cents = 0,
    this.duration = const Duration(milliseconds: 400),
    this.gapAfter = const Duration(milliseconds: 100),
    this.vibratoRateHz = 0,
    this.vibratoDepthCents = 0,
    this.scoopCents = 0,
    this.scoopDuration = Duration.zero,
    this.level = 1,
  });

  /// A note at an exact frequency: [midi] becomes the nearest MIDI note and
  /// [cents] the remainder (−50…50).
  factory SynthNote.atHz(
    double hz, {
    Duration duration = const Duration(milliseconds: 400),
    Duration gapAfter = const Duration(milliseconds: 100),
  }) {
    final exact = hzToMidi(hz);
    final midi = exact.round();
    return SynthNote(
      midi,
      cents: (exact - midi) * 100,
      duration: duration,
      gapAfter: gapAfter,
    );
  }

  /// The intended MIDI note.
  final int midi;

  /// Detuning of the steady pitch from [midi], in cents (negative is flat).
  final double cents;

  /// How long the note sounds, including the scoop.
  final Duration duration;

  /// Silence after the note. [Duration.zero] means *legato*: the next note
  /// follows without a gap and without a dip in loudness (the pitch changes
  /// phase-continuously).
  final Duration gapAfter;

  /// Vibrato rate in Hz (0 = no vibrato). Sung vibrato is typically 5–7 Hz.
  final double vibratoRateHz;

  /// Vibrato depth in cents: the pitch swings ±this around the steady pitch
  /// (a sine, starting at the steady pitch and going up).
  final double vibratoDepthCents;

  /// Where a scoop (portamento into the note) starts, in cents relative to
  /// the steady pitch: −150 starts 1.5 semitones below and slides up. The
  /// slide is linear in cents (i.e. exponential in Hz) over [scoopDuration].
  final double scoopCents;

  /// How long the scoop lasts; the steady pitch starts after it.
  final Duration scoopDuration;

  /// Relative loudness of this note (1 = same as the others).
  final double level;

  /// The steady pitch as a fractional MIDI number.
  double get steadyMidi => midi + cents / 100;
}

/// Ground truth for one rendered note.
final class ExpectedNote {
  /// Creates the ground truth of a rendered note.
  const ExpectedNote({
    required this.midi,
    required this.cents,
    required this.start,
    required this.steadyStart,
    required this.end,
  });

  /// The intended MIDI note.
  final int midi;

  /// The steady pitch's detuning from [midi], in cents.
  final double cents;

  /// When the note (including its scoop) starts sounding.
  final Duration start;

  /// When the steady pitch starts (after the scoop; equals [start] without
  /// one).
  final Duration steadyStart;

  /// When the note stops sounding (end of its release ramp).
  final Duration end;

  /// The steady pitch as a fractional MIDI number.
  double get steadyMidi => midi + cents / 100;

  /// How long the note sounds.
  Duration get duration => end - start;

  @override
  String toString() =>
      'ExpectedNote($midi ${cents >= 0 ? '+' : ''}${cents.toStringAsFixed(1)}c, '
      '${start.inMilliseconds}–${end.inMilliseconds} ms)';
}

/// A rendered synthetic phrase: the samples plus the ground truth.
final class Phrase {
  /// Creates a phrase from samples and its ground truth.
  const Phrase({
    required this.samples,
    required this.sampleRate,
    required this.notes,
  });

  /// Mono samples, −1…1.
  final Float32List samples;

  /// Samples per second.
  final int sampleRate;

  /// What was "sung", in time order.
  final List<ExpectedNote> notes;

  /// Length of the recording.
  Duration get duration => durationOf(samples.length, sampleRate);

  /// The same phrase with different samples (e.g. after mixing in noise or
  /// clipping); the ground truth is unchanged.
  Phrase withSamples(Float32List newSamples) {
    if (newSamples.length != samples.length) {
      throw ArgumentError.value(
        newSamples.length,
        'newSamples',
        'must keep the length ${samples.length}',
      );
    }
    return Phrase(samples: newSamples, sampleRate: sampleRate, notes: notes);
  }
}

/// Renders [notes] as a monophonic "sung" phrase.
///
/// - [timbre]: harmonic amplitudes ([Timbre.voice] by default; [Timbre.sine]
///   for pure tones).
/// - [leadIn] / [tail]: digital silence before the first and after the last
///   note.
/// - [attack] / [release]: raised-cosine fades at the start and end of each
///   note (or of each legato group, see [SynthNote.gapAfter]) so notes do not
///   click. They are clamped to half the note length.
/// - [peakDbfs]: the whole phrase is scaled so its loudest sample is at this
///   level (−6 dBFS by default, a healthy recording level).
///
/// Pitch is phase-continuous across vibrato, scoops and legato note changes.
Phrase renderPhrase(
  List<SynthNote> notes, {
  required int sampleRate,
  Timbre timbre = Timbre.voice,
  Duration leadIn = const Duration(milliseconds: 200),
  Duration tail = const Duration(milliseconds: 200),
  Duration attack = const Duration(milliseconds: 20),
  Duration release = const Duration(milliseconds: 30),
  double peakDbfs = -6,
}) {
  if (sampleRate <= 0) {
    throw ArgumentError.value(sampleRate, 'sampleRate', 'must be positive');
  }
  final sr = sampleRate.toDouble();

  // Lay the notes out on the sample grid.
  final starts = <int>[];
  final ends = <int>[];
  var cursor = samplesIn(leadIn, sampleRate);
  for (final note in notes) {
    starts.add(cursor);
    cursor += samplesIn(note.duration, sampleRate);
    ends.add(cursor);
    cursor += samplesIn(note.gapAfter, sampleRate);
  }
  // The last note's gapAfter is replaced by the tail.
  if (notes.isNotEmpty) cursor = ends.last;
  final total = cursor + samplesIn(tail, sampleRate);

  // Per-sample instantaneous frequency (0 = silent) and amplitude envelope.
  final freq = Float64List(total);
  final envelope = Float64List(total);
  final attackSamples = samplesIn(attack, sampleRate);
  final releaseSamples = samplesIn(release, sampleRate);
  for (var i = 0; i < notes.length; i++) {
    final note = notes[i];
    final s0 = starts[i];
    final s1 = ends[i];
    final length = s1 - s0;
    final legatoIn = i > 0 && notes[i - 1].gapAfter == Duration.zero;
    final legatoOut = i < notes.length - 1 && note.gapAfter == Duration.zero;
    final scoopSamples = samplesIn(note.scoopDuration, sampleRate);
    final steadyHz = midiToHz(note.steadyMidi);
    final fadeIn = math.min(attackSamples, length ~/ 2);
    final fadeOut = math.min(releaseSamples, length ~/ 2);
    for (var n = 0; n < length; n++) {
      final t = n / sr;
      var offsetCents = 0.0;
      if (n < scoopSamples) {
        offsetCents += note.scoopCents * (1 - n / scoopSamples);
      }
      if (note.vibratoRateHz > 0) {
        offsetCents +=
            note.vibratoDepthCents *
            math.sin(2 * math.pi * note.vibratoRateHz * t);
      }
      freq[s0 + n] = steadyHz * math.pow(2, offsetCents / 1200);

      var gain = note.level;
      if (!legatoIn && n < fadeIn) {
        gain *= 0.5 - 0.5 * math.cos(math.pi * n / fadeIn);
      }
      final fromEnd = length - 1 - n;
      if (!legatoOut && fromEnd < fadeOut) {
        gain *= 0.5 - 0.5 * math.cos(math.pi * fromEnd / fadeOut);
      }
      envelope[s0 + n] = gain;
    }
  }

  // Integrate the phase and add the harmonics, fading each one out between
  // 0.40 and 0.45 of the sample rate so nothing aliases.
  final out = Float32List(total);
  var phase = 0.0;
  final fadeStart = 0.40 * sr;
  final fadeEnd = 0.45 * sr;
  for (var n = 0; n < total; n++) {
    final f = freq[n];
    if (f > 0) {
      var value = 0.0;
      for (var k = 0; k < timbre.harmonics.length; k++) {
        final a = timbre.harmonics[k];
        if (a == 0) continue;
        final fk = f * (k + 1);
        if (fk >= fadeEnd) break;
        final taper = fk <= fadeStart
            ? 1.0
            : (fadeEnd - fk) / (fadeEnd - fadeStart);
        value += a * taper * math.sin((k + 1) * phase);
      }
      out[n] = value * envelope[n];
      phase += 2 * math.pi * f / sr;
      if (phase > 2 * math.pi) phase -= 2 * math.pi;
    }
  }

  final scaled = peak(out) > 0 ? scaleToPeakDbfs(out, peakDbfs) : out;
  return Phrase(
    samples: scaled,
    sampleRate: sampleRate,
    notes: [
      for (var i = 0; i < notes.length; i++)
        ExpectedNote(
          midi: notes[i].midi,
          cents: notes[i].cents,
          start: durationOf(starts[i], sampleRate),
          steadyStart: durationOf(
            math.min(
              starts[i] + samplesIn(notes[i].scoopDuration, sampleRate),
              ends[i],
            ),
            sampleRate,
          ),
          end: durationOf(ends[i], sampleRate),
        ),
    ],
  );
}

/// A single steady tone at [hz] lasting [duration], with [leadIn] and [tail]
/// silence (shortcut for [renderPhrase] with one [SynthNote.atHz]).
Phrase tone(
  double hz, {
  required int sampleRate,
  Duration duration = const Duration(milliseconds: 500),
  Timbre timbre = Timbre.sine,
  Duration leadIn = const Duration(milliseconds: 200),
  Duration tail = const Duration(milliseconds: 200),
  double peakDbfs = -6,
}) => renderPhrase(
  [SynthNote.atHz(hz, duration: duration)],
  sampleRate: sampleRate,
  timbre: timbre,
  leadIn: leadIn,
  tail: tail,
  peakDbfs: peakDbfs,
);

/// Digital silence (all zeros).
Float32List silence(Duration duration, {required int sampleRate}) =>
    Float32List(samplesIn(duration, sampleRate));

/// Gaussian white noise (flat spectrum) with an RMS level of [rmsDbfs].
///
/// The level is set exactly on the generated samples, so the RMS is
/// [rmsDbfs] regardless of the seed. Peaks are about 11 dB above the RMS.
Float32List whiteNoise(
  Duration duration, {
  required int sampleRate,
  required int seed,
  double rmsDbfs = -20,
}) {
  final random = SeededRandom(seed);
  final out = Float32List(samplesIn(duration, sampleRate));
  for (var n = 0; n < out.length; n++) {
    out[n] = random.nextGaussian();
  }
  return scaleToRmsDbfs(out, rmsDbfs);
}

/// Breath-like noise: white noise band-passed around [centreHz] (two RBJ
/// biquad band-pass stages, quality [q]) and slowly amplitude-modulated like
/// breathing in and out ([breathsPerSecond] swells per second, each swell
/// `sin²`-shaped, with a little seeded random flutter). Scaled so its peak is
/// [peakDbfs].
///
/// It has no periodic structure, so a pitch tracker must not hear notes in
/// it. [centreHz] is clamped below 0.45 × [sampleRate].
Float32List breathNoise(
  Duration duration, {
  required int sampleRate,
  required int seed,
  double centreHz = 1500,
  double q = 0.7,
  double breathsPerSecond = 0.8,
  double peakDbfs = -12,
}) {
  final random = SeededRandom(seed);
  final sr = sampleRate.toDouble();
  final white = Float32List(samplesIn(duration, sampleRate));
  for (var n = 0; n < white.length; n++) {
    white[n] = random.nextGaussian();
  }
  final fc = math.min(centreHz, 0.45 * sr);
  final band = _bandPass(_bandPass(white, fc, q, sr), fc, q, sr);

  // Slow flutter: one-pole low-passed noise (≈ 8 Hz), ±20 % of the level.
  final flutterCoefficient = math.exp(-2 * math.pi * 8 / sr);
  var flutter = 0.0;
  for (var n = 0; n < band.length; n++) {
    flutter =
        flutterCoefficient * flutter +
        (1 - flutterCoefficient) * random.nextGaussian();
    final swell = math
        .pow(math.sin(math.pi * breathsPerSecond * n / sr), 2)
        .toDouble();
    final gain = swell * (1 + (4 * flutter).clamp(-0.2, 0.2));
    band[n] = band[n] * gain;
  }
  return peak(band) > 0 ? scaleToPeakDbfs(band, peakDbfs) : band;
}

/// RBJ cookbook band-pass biquad (constant 0 dB peak gain), direct form I.
Float32List _bandPass(Float32List input, double centreHz, double q, double sr) {
  final w0 = 2 * math.pi * centreHz / sr;
  final alpha = math.sin(w0) / (2 * q);
  final a0 = 1 + alpha;
  final b0 = alpha / a0;
  const b1 = 0.0;
  final b2 = -alpha / a0;
  final a1 = -2 * math.cos(w0) / a0;
  final a2 = (1 - alpha) / a0;
  final out = Float32List(input.length);
  var x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0;
  for (var n = 0; n < input.length; n++) {
    final x0 = input[n].toDouble();
    final y0 = b0 * x0 + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2;
    out[n] = y0;
    x2 = x1;
    x1 = x0;
    y2 = y1;
    y1 = y0;
  }
  return out;
}

/// How [mixAtSnr] measures the signal's power.
enum SnrReference {
  /// Over the whole buffer, silences included (lenient for phrases with
  /// gaps: the noise ends up quieter than the nominal SNR during notes).
  whole,

  /// Over the *active* part only: the 10 ms blocks within 20 dB of the
  /// loudest block (like an "active speech level"). The SNR then holds while
  /// the notes sound, which is the stricter test.
  active,
}

/// Mean power of [signal] measured as [reference] says (see [SnrReference]).
double signalPower(
  Float32List signal, {
  required int sampleRate,
  SnrReference reference = SnrReference.active,
}) {
  if (signal.isEmpty) return 0;
  if (reference == SnrReference.whole) {
    return _meanSquare(signal, 0, signal.length);
  }
  final block = math.max(
    1,
    samplesIn(const Duration(milliseconds: 10), sampleRate),
  );
  final powers = <double>[];
  for (var s = 0; s < signal.length; s += block) {
    powers.add(_meanSquare(signal, s, math.min(s + block, signal.length)));
  }
  final loudest = powers.reduce(math.max);
  if (loudest == 0) return 0;
  final threshold = loudest * 0.01; // −20 dB in power
  final active = powers.where((p) => p >= threshold).toList();
  return active.reduce((a, b) => a + b) / active.length;
}

/// Adds [noise] to [signal] so the signal-to-noise ratio is [snrDb] dB:
/// `10·log10(P_signal / P_noise)`, with the signal's power measured as
/// [reference] says and the noise's over the whole buffer.
///
/// Both must have the same length. The sum is not clipped (it can exceed
/// ±1); pass it through [hardClip] if needed.
Float32List mixAtSnr(
  Float32List signal,
  Float32List noise,
  double snrDb, {
  required int sampleRate,
  SnrReference reference = SnrReference.active,
}) {
  if (signal.length != noise.length) {
    throw ArgumentError(
      'signal (${signal.length}) and noise (${noise.length}) lengths differ',
    );
  }
  final ps = signalPower(signal, sampleRate: sampleRate, reference: reference);
  final pn = _meanSquare(noise, 0, noise.length);
  if (ps == 0 || pn == 0) {
    throw ArgumentError('signal and noise must both be non-silent');
  }
  final gain = math.sqrt(ps / (pn * math.pow(10, snrDb / 10)));
  final out = Float32List(signal.length);
  for (var n = 0; n < out.length; n++) {
    out[n] = signal[n] + gain * noise[n];
  }
  return out;
}

/// Amplifies [signal] by [gainDb] and hard-clips it at ±[limit], like an
/// overloaded microphone input. Clipping keeps the period (and so the pitch)
/// but adds harmonics.
Float32List hardClip(
  Float32List signal, {
  double gainDb = 12,
  double limit = 1,
}) {
  final gain = dbToAmplitude(gainDb);
  final out = Float32List(signal.length);
  for (var n = 0; n < out.length; n++) {
    out[n] = (signal[n] * gain).clamp(-limit, limit);
  }
  return out;
}

/// [signal] scaled so its loudest sample is at [dbfs] (e.g. −50 for a very
/// quiet recording). A silent signal is returned unchanged.
Float32List scaleToPeakDbfs(Float32List signal, double dbfs) {
  final p = peak(signal);
  return p == 0
      ? Float32List.fromList(signal)
      : _scaled(signal, dbToAmplitude(dbfs) / p);
}

/// [signal] scaled so its RMS is at [dbfs]. A silent signal is returned
/// unchanged.
Float32List scaleToRmsDbfs(Float32List signal, double dbfs) {
  final r = rms(signal);
  return r == 0
      ? Float32List.fromList(signal)
      : _scaled(signal, dbToAmplitude(dbfs) / r);
}

/// The buffers one after another.
Float32List concat(List<Float32List> parts) {
  final out = Float32List(parts.fold(0, (sum, p) => sum + p.length));
  var offset = 0;
  for (final part in parts) {
    out.setAll(offset, part);
    offset += part.length;
  }
  return out;
}

/// Largest absolute sample value.
double peak(Float32List signal) {
  var max = 0.0;
  for (final x in signal) {
    final a = x.abs();
    if (a > max) max = a;
  }
  return max;
}

/// Root-mean-square level of the whole buffer.
double rms(Float32List signal) =>
    signal.isEmpty ? 0 : math.sqrt(_meanSquare(signal, 0, signal.length));

Float32List _scaled(Float32List signal, double gain) {
  final out = Float32List(signal.length);
  for (var n = 0; n < out.length; n++) {
    out[n] = signal[n] * gain;
  }
  return out;
}

double _meanSquare(Float32List x, int from, int to) {
  var sum = 0.0;
  for (var n = from; n < to; n++) {
    sum += x[n] * x[n];
  }
  return to > from ? sum / (to - from) : 0;
}
