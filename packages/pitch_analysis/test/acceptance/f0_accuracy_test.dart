// M11 acceptance criterion 1 (docs/milestones/M11-singing-input.md):
// "Pure tones and synthetic voices from 70–1000 Hz are detected within
// ±10 cents, with no octave errors."
//
// Black-box: only the public API (package:pitch_analysis). Pitches are
// equal temperament with A4 = 440 Hz = MIDI 69 (the SungNote convention);
// expected values come from that definition, not from the analyzer.
//
// Range ends: the default search range is 70–1000 Hz. A soprano's C6
// (1046.5 Hz) is above it by design (PitchAnalysisSettings.maxHz), so the
// "high soprano" case is B5 (987.8 Hz), the highest note inside the range.
// The lowest note inside it is D2 (73.4 Hz); 70 Hz and 1000 Hz themselves
// are tested as exact frequencies.
import 'package:pitch_analysis/pitch_analysis.dart';
import 'package:test/test.dart';

import '../support/note_matching.dart';
import '../support/signals.dart';

/// Every 5 semitones from bass E2 (40) to B5 (83, the last one ≤ 1000 Hz)
/// plus the lowest note in range, D2 (38).
const sweep = [38, 40, 45, 50, 55, 60, 65, 70, 75, 80, 83];

void main() {
  group('steady tones across 70–1000 Hz → one note, ±10 cents', () {
    for (final timbre in {
      'pure sine': Timbre.sine,
      'voice': Timbre.voice,
    }.entries) {
      for (final midi in sweep) {
        test(
          '${timbre.key}, MIDI $midi (${midiToHz(midi.toDouble()).toStringAsFixed(1)} Hz)',
          () {
            final phrase = renderPhrase(
              [SynthNote(midi, duration: const Duration(milliseconds: 500))],
              sampleRate: 16000,
              timbre: timbre.value,
            );
            expectNotes(analyzePhrase(phrase), phrase.notes);
          },
        );
      }
    }

    // Exact frequencies at the edges of the search range. Only the sung
    // pitch is checked (SungNote.sungMidi); which semitone it rounds to
    // depends on the phrase's tuning offset, which is criterion 4's job.
    for (final hz in [70.0, 1000.0]) {
      test('range end $hz Hz (voice) → one note at $hz Hz ±10 cents', () {
        final phrase = tone(hz, sampleRate: 16000, timbre: Timbre.voice);
        final result = analyzePhrase(phrase);
        expect(result.verdict, AnalysisVerdict.ok, reason: describe(result));
        expect(result.notes, hasLength(1), reason: describe(result));
        expect(
          centsError(result.notes.single, phrase.notes.single).abs(),
          lessThanOrEqualTo(steadyCentsTolerance),
          reason: describe(result),
        );
      });
    }

    test('very low bass E2 (82.4 Hz), voice timbre', () {
      final phrase = renderPhrase(const [
        SynthNote(40, duration: Duration(milliseconds: 800)),
      ], sampleRate: 16000);
      expectNotes(analyzePhrase(phrase), phrase.notes);
    });

    test('high soprano B5 (987.8 Hz), voice timbre', () {
      final phrase = renderPhrase(const [
        SynthNote(83, duration: Duration(milliseconds: 800)),
      ], sampleRate: 16000);
      expectNotes(analyzePhrase(phrase), phrase.notes);
    });
  });

  group('weak or missing fundamental: no octave error', () {
    // The pitch heard is the fundamental even when it is weak or absent
    // (the harmonics are spaced by f0). An octave-up answer is the classic
    // failure here.
    for (final timbre in {
      'weak fundamental (−20 dB)': Timbre.weakFundamental,
      'missing fundamental': Timbre.missingFundamental,
    }.entries) {
      for (final midi in [40, 45, 52, 57, 60, 69]) {
        test('${timbre.key}, MIDI $midi', () {
          final phrase = renderPhrase(
            [SynthNote(midi, duration: const Duration(milliseconds: 500))],
            sampleRate: 16000,
            timbre: timbre.value,
          );
          expectNotes(analyzePhrase(phrase), phrase.notes);
        });
      }
    }
  });

  group('real octave leaps stay octaves', () {
    test('C3 → C4 with a short break → two notes an octave apart', () {
      final phrase = renderPhrase(const [
        SynthNote(48, gapAfter: Duration(milliseconds: 100)),
        SynthNote(60),
      ], sampleRate: 16000);
      final result = analyzePhrase(phrase);
      expectNotes(result, phrase.notes);
      expect(result.notes[1].midi - result.notes[0].midi, 12);
    });

    test('C3 → C4 → C3 legato (no break) → three notes', () {
      final phrase = renderPhrase(const [
        SynthNote(48, gapAfter: Duration.zero),
        SynthNote(60, gapAfter: Duration.zero),
        SynthNote(48),
      ], sampleRate: 16000);
      expectNotes(analyzePhrase(phrase), phrase.notes);
    });

    test('A4 → A5 legato, pure sines → two notes', () {
      final phrase = renderPhrase(
        const [SynthNote(69, gapAfter: Duration.zero), SynthNote(81)],
        sampleRate: 16000,
        timbre: Timbre.sine,
      );
      expectNotes(analyzePhrase(phrase), phrase.notes);
    });
  });

  group('input sample rate does not change the notes', () {
    // A low, a middle and a high note, so the 8 kHz case also checks that
    // downsampling and the reduced bandwidth keep high notes right.
    const melody = [
      SynthNote(43), // G2
      SynthNote(62), // D4
      SynthNote(79, gapAfter: Duration.zero), // G5
      SynthNote(76), // E5
    ];
    for (final rate in inputRates) {
      test('$rate Hz → the same notes, ±10 cents, onsets ±50 ms', () {
        final phrase = renderPhrase(melody, sampleRate: rate);
        final result = analyzePhrase(phrase);
        expectNotes(result, phrase.notes);
      });
    }

    test('all rates agree on MIDI numbers', () {
      final perRate = {
        for (final rate in inputRates)
          rate: analyzePhrase(renderPhrase(melody, sampleRate: rate)).notes
              .map((n) => n.midi)
              .toList(),
      };
      for (final rate in inputRates) {
        expect(perRate[rate], [43, 62, 79, 76], reason: '$rate Hz');
      }
    });
  });
}
