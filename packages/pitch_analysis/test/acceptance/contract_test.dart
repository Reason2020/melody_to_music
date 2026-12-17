// The public contract of PitchAnalyzer.analyze (pitch_analysis_types.dart,
// pitch_analyzer.dart; supports M11 acceptance criteria 1–5): deterministic,
// one F0Track frame per hop, notes only when the verdict is ok, confidence
// and voiced probability in 0–1, notes in time order with start < end, and
// settings (hop, minimum note length) honoured.
import 'dart:typed_data';

import 'package:pitch_analysis/pitch_analysis.dart';
import 'package:test/test.dart';

import '../support/note_matching.dart';
import '../support/signals.dart';

const melody = [
  SynthNote(60),
  SynthNote(64, vibratoRateHz: 6, vibratoDepthCents: 40),
  SynthNote(
    67,
    scoopCents: -150,
    scoopDuration: Duration(milliseconds: 80),
    gapAfter: Duration.zero,
  ),
  SynthNote(72, duration: Duration(milliseconds: 600)),
];

/// Inputs that exercise every verdict, at 16 kHz.
Map<String, Float32List> inputs() {
  final phrase = renderPhrase(melody, sampleRate: 16000);
  return {
    'melody': phrase.samples,
    'noisy melody (5 dB)': mixAtSnr(
      phrase.samples,
      whiteNoise(phrase.duration, sampleRate: 16000, seed: 8),
      5,
      sampleRate: 16000,
    ),
    'silence': silence(const Duration(seconds: 1), sampleRate: 16000),
    'breath': breathNoise(
      const Duration(seconds: 2),
      sampleRate: 16000,
      seed: 8,
    ),
    'white noise': whiteNoise(
      const Duration(seconds: 2),
      sampleRate: 16000,
      seed: 8,
    ),
    'quiet melody': scaleToPeakDbfs(phrase.samples, -50),
    'short tone': tone(
      440,
      sampleRate: 16000,
      duration: const Duration(milliseconds: 60),
      leadIn: Duration.zero,
      tail: Duration.zero,
    ).samples,
    'empty': Float32List(0),
  };
}

void main() {
  group('every input satisfies the contract', () {
    for (final entry in inputs().entries) {
      test(entry.key, () {
        final result = const PitchAnalyzer().analyze(entry.value, 16000);
        expectContract(
          result,
          inputDuration: durationOf(entry.value.length, 16000),
        );
      });
    }
  });

  group('determinism', () {
    for (final entry in inputs().entries) {
      test('${entry.key}: same input twice → equal results', () {
        final a = const PitchAnalyzer().analyze(entry.value, 16000);
        // A fresh analyzer and a copy of the samples: no hidden state.
        final b = const PitchAnalyzer().analyze(
          Float32List.fromList(entry.value),
          16000,
        );
        expect(b.verdict, a.verdict);
        expect(b.notes, a.notes);
        expect(b.tuningOffsetCents, a.tuningOffsetCents);
        expect(b.track.hz, a.track.hz);
        expect(b.track.voicedProbability, a.track.voicedProbability);
      });
    }

    test('the input buffer is not modified', () {
      final samples = renderPhrase(melody, sampleRate: 44100).samples;
      final copy = Float32List.fromList(samples);
      const PitchAnalyzer().analyze(samples, 44100);
      expect(samples, copy);
    });
  });

  group('F0Track', () {
    // Frame i is centred at hop × i, so a recording of length T has about
    // T / hop frames; allow 2 frames for how the ends are handled.
    for (final rate in inputRates) {
      test('$rate Hz: length ≈ duration / 10 ms', () {
        final phrase = renderPhrase(melody, sampleRate: rate);
        final result = analyzePhrase(phrase);
        final expected = phrase.duration.inMicroseconds / 10000;
        expect(result.track.hop, const Duration(milliseconds: 10));
        expect(
          (result.track.length - expected).abs(),
          lessThanOrEqualTo(2),
          reason: 'track length ${result.track.length}, expected ≈ $expected',
        );
      });
    }

    test('a 5 ms hop doubles the frames', () {
      const settings = PitchAnalysisSettings(hop: Duration(milliseconds: 5));
      final phrase = renderPhrase(melody, sampleRate: 16000);
      final result = analyzePhrase(phrase, settings: settings);
      expectContract(
        result,
        inputDuration: phrase.duration,
        settings: settings,
      );
      final expected = phrase.duration.inMicroseconds / 5000;
      expect((result.track.length - expected).abs(), lessThanOrEqualTo(2));
    });

    test('silence has no pitched frames', () {
      final result = const PitchAnalyzer().analyze(
        silence(const Duration(seconds: 1), sampleRate: 16000),
        16000,
      );
      expect(result.track.hz.every((hz) => hz == null), isTrue);
    });

    test(
      'a steady note is pitched in its middle, silence around it is not',
      () {
        final phrase = renderPhrase(
          const [SynthNote(69, duration: Duration(milliseconds: 600))],
          sampleRate: 16000,
          leadIn: const Duration(milliseconds: 300),
          tail: const Duration(milliseconds: 300),
        );
        final track = analyzePhrase(phrase).track;
        // Frames well inside the lead-in/tail (≥ 100 ms from the note) and
        // well inside the note (≥ 100 ms from its edges).
        for (final i in [5, 10, 15, 105, 110, 115]) {
          expect(track.hz[i], isNull, reason: 'frame $i is silence');
        }
        for (var i = 40; i <= 80; i += 5) {
          final hz = track.hz[i];
          expect(hz, isNotNull, reason: 'frame $i is sung');
          expect(
            (hzToMidi(hz!) - 69).abs() * 100,
            lessThanOrEqualTo(steadyCentsTolerance),
            reason: 'frame $i: $hz Hz',
          );
        }
      },
    );
  });

  group('settings are honoured', () {
    test('minNoteLength 200 ms drops a 150 ms note', () {
      const settings = PitchAnalysisSettings(
        minNoteLength: Duration(milliseconds: 200),
      );
      final phrase = renderPhrase(const [
        SynthNote(60),
        SynthNote(67, duration: Duration(milliseconds: 150)),
        SynthNote(64),
      ], sampleRate: 16000);
      final result = analyzePhrase(phrase, settings: settings);
      expectNotes(result, [phrase.notes[0], phrase.notes[2]]);
    });
  });
}
