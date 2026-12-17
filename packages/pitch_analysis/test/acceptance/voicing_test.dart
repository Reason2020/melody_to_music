// M11 acceptance criterion 3 (docs/milestones/M11-singing-input.md):
// "Silence, breath and noise (10 dB SNR) give no false notes. At 5 dB SNR it
// says 'too noisy' rather than guessing." Also the verdicts for input that
// is too short or too quiet, and clipping (M11 → Tests).
//
// Verdicts follow the API docs in pitch_analysis_types.dart:
// - tooShort: under 100 ms of audio;
// - tooQuiet: loudest part below about −45 dBFS (digital silence included);
// - nothingSung: loud enough, but no sung notes (speech, noise, clapping);
// - tooNoisy: noise too strong to trust the pitches, no notes returned.
// Thresholds are tested clear of the "about": −50 dBFS must be tooQuiet and
// −40 dBFS must still be analysed.
//
// SNR is measured against the melody's *active* level (SnrReference.active
// in test/support/signals.dart), so it holds while notes sound. Noisy
// melodies are matched with criterion 5's rule (right MIDI, i.e. within
// ±50 cents of the true pitch, onsets ±50 ms); clean and clipped ones with
// criterion 1's ±10 cents.
import 'dart:typed_data';

import 'package:pitch_analysis/pitch_analysis.dart';
import 'package:test/test.dart';

import '../support/note_matching.dart';
import '../support/signals.dart';

const rate = 16000;

/// Three seeds per noisy case, so a pass is not one lucky noise draw.
const seeds = [1, 2, 3];

const melody = [
  SynthNote(57),
  SynthNote(60),
  SynthNote(64, duration: Duration(milliseconds: 500)),
  SynthNote(62),
  SynthNote(60, duration: Duration(milliseconds: 600)),
];

/// Analyses [samples] at [rate], checks the contract, returns the result.
PitchAnalysis analyzeSamples(Float32List samples, {int sampleRate = rate}) {
  final result = const PitchAnalyzer().analyze(samples, sampleRate);
  expectContract(result, inputDuration: durationOf(samples.length, sampleRate));
  return result;
}

/// Expects [verdict] and no notes.
void expectVerdict(PitchAnalysis result, AnalysisVerdict verdict) {
  expect(result.verdict, verdict, reason: describe(result));
  expect(result.notes, isEmpty, reason: describe(result));
}

/// [phrase] with white noise mixed in at [snrDb].
Phrase withWhiteNoise(Phrase phrase, double snrDb, int seed) =>
    phrase.withSamples(
      mixAtSnr(
        phrase.samples,
        whiteNoise(phrase.duration, sampleRate: phrase.sampleRate, seed: seed),
        snrDb,
        sampleRate: phrase.sampleRate,
      ),
    );

/// [phrase] with breath noise mixed in at [snrDb].
Phrase withBreathNoise(Phrase phrase, double snrDb, int seed) =>
    phrase.withSamples(
      mixAtSnr(
        phrase.samples,
        breathNoise(phrase.duration, sampleRate: phrase.sampleRate, seed: seed),
        snrDb,
        sampleRate: phrase.sampleRate,
      ),
    );

void main() {
  final clean = renderPhrase(melody, sampleRate: rate);

  group('no false notes from silence, breath or noise', () {
    test('digital silence (2 s) → tooQuiet, no notes', () {
      expectVerdict(
        analyzeSamples(silence(const Duration(seconds: 2), sampleRate: rate)),
        AnalysisVerdict.tooQuiet,
      );
    });

    test('very faint noise (peak about −60 dBFS) → tooQuiet, no notes', () {
      final faint = scaleToPeakDbfs(
        whiteNoise(const Duration(seconds: 2), sampleRate: rate, seed: 9),
        -60,
      );
      expectVerdict(analyzeSamples(faint), AnalysisVerdict.tooQuiet);
    });

    for (final seed in seeds) {
      test('breath noise alone (peak −12 dBFS, seed $seed) → nothingSung', () {
        expectVerdict(
          analyzeSamples(
            breathNoise(
              const Duration(seconds: 3),
              sampleRate: rate,
              seed: seed,
            ),
          ),
          AnalysisVerdict.nothingSung,
        );
      });

      test('white noise alone (RMS −20 dBFS, seed $seed) → nothingSung', () {
        expectVerdict(
          analyzeSamples(
            whiteNoise(
              const Duration(seconds: 3),
              sampleRate: rate,
              seed: seed,
            ),
          ),
          AnalysisVerdict.nothingSung,
        );
      });
    }

    test('breath noise at 44.1 kHz → nothingSung', () {
      expectVerdict(
        analyzeSamples(
          breathNoise(const Duration(seconds: 3), sampleRate: 44100, seed: 4),
          sampleRate: 44100,
        ),
        AnalysisVerdict.nothingSung,
      );
    });
  });

  group('melody in noise', () {
    test('clean melody → ok, ±10 cents, onsets ±50 ms', () {
      expectNotes(analyzeSamples(clean.samples), clean.notes);
    });

    for (final seed in seeds) {
      test('white noise at 20 dB SNR (seed $seed) → ok, right notes', () {
        final noisy = withWhiteNoise(clean, 20, seed);
        expectNotes(
          analyzeSamples(noisy.samples),
          noisy.notes,
          centsTolerance: null,
        );
      });

      test('white noise at 10 dB SNR (seed $seed) → ok, right notes', () {
        final noisy = withWhiteNoise(clean, 10, seed);
        expectNotes(
          analyzeSamples(noisy.samples),
          noisy.notes,
          centsTolerance: null,
        );
      });

      test('breath noise at 10 dB SNR (seed $seed) → ok, right notes', () {
        final noisy = withBreathNoise(clean, 10, seed);
        expectNotes(
          analyzeSamples(noisy.samples),
          noisy.notes,
          centsTolerance: null,
        );
      });

      test('white noise at 5 dB SNR (seed $seed) → tooNoisy, no notes', () {
        // Criterion 3: "At 5 dB SNR it says 'too noisy' rather than
        // guessing."
        final noisy = withWhiteNoise(clean, 5, seed);
        expectVerdict(analyzeSamples(noisy.samples), AnalysisVerdict.tooNoisy);
      });
    }
  });

  group('clipping', () {
    test('melody driven 12 dB into hard clipping → same notes, ±10 cents', () {
      // Clipping keeps the period, so the pitch is unchanged.
      final clipped = clean.withSamples(hardClip(clean.samples, gainDb: 12));
      expectNotes(analyzeSamples(clipped.samples), clipped.notes);
    });

    test('melody driven 24 dB (nearly square) → same notes, ±10 cents', () {
      final clipped = clean.withSamples(hardClip(clean.samples, gainDb: 24));
      expectNotes(analyzeSamples(clipped.samples), clipped.notes);
    });
  });

  group('too short', () {
    test('empty input → tooShort', () {
      expectVerdict(analyzeSamples(Float32List(0)), AnalysisVerdict.tooShort);
    });

    for (final ms in [50, 99]) {
      test('$ms ms loud tone → tooShort', () {
        final short = tone(
          440,
          sampleRate: rate,
          duration: Duration(milliseconds: ms),
          leadIn: Duration.zero,
          tail: Duration.zero,
        );
        expectVerdict(analyzeSamples(short.samples), AnalysisVerdict.tooShort);
      });
    }

    test('90 ms at 48 kHz → tooShort', () {
      final short = tone(
        440,
        sampleRate: 48000,
        duration: const Duration(milliseconds: 90),
        leadIn: Duration.zero,
        tail: Duration.zero,
      );
      expectVerdict(
        analyzeSamples(short.samples, sampleRate: 48000),
        AnalysisVerdict.tooShort,
      );
    });
  });

  group('too quiet', () {
    test('melody with peak −50 dBFS → tooQuiet, no notes', () {
      final quiet = scaleToPeakDbfs(clean.samples, -50);
      expectVerdict(analyzeSamples(quiet), AnalysisVerdict.tooQuiet);
    });

    test('melody with peak −40 dBFS is still analysed → ok, right notes', () {
      final soft = clean.withSamples(scaleToPeakDbfs(clean.samples, -40));
      expectNotes(analyzeSamples(soft.samples), soft.notes);
    });
  });
}
