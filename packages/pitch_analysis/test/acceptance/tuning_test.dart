// M11 acceptance criterion 4 (docs/milestones/M11-singing-input.md):
// "A phrase sung 30 cents flat throughout is still read as the right notes,
// and the tuning offset is reported."
//
// Convention (pitch_analysis_types.dart): SungNote.cents and
// PitchAnalysis.tuningOffsetCents are measured from A4 = 440 Hz equal
// temperament, negative = flat; SungNote.midi is rounded after allowing for
// the phrase's offset. Tolerance ±10 cents (criterion 1) for both the
// per-note cents and the offset.
import 'package:test/test.dart';

import '../support/note_matching.dart';
import '../support/signals.dart';

/// C D E F G F E D C: includes the E–F semitone, the smallest step, both
/// ways.
const scale = [60, 62, 64, 65, 67, 65, 64, 62, 60];

Phrase detunedPhrase(double cents, {int sampleRate = 16000}) => renderPhrase([
  for (final midi in scale)
    SynthNote(midi, cents: cents, duration: const Duration(milliseconds: 350)),
], sampleRate: sampleRate);

void main() {
  group('a whole phrase out of tune is read as the right notes', () {
    for (final detune in [-30.0, 20.0, 0.0]) {
      final label = detune == 0
          ? 'in tune'
          : '${detune.abs().toStringAsFixed(0)} cents '
                '${detune < 0 ? 'flat' : 'sharp'}';
      test('$label → right MIDI, cents ≈ $detune, offset ≈ $detune (±10)', () {
        final phrase = detunedPhrase(detune);
        final result = analyzePhrase(phrase);
        expectContract(result, inputDuration: phrase.duration);
        // expectNotes checks each note's sung pitch against midi + detune.
        expectNotes(result, phrase.notes);
        for (final note in result.notes) {
          expect(
            note.cents,
            closeTo(detune, steadyCentsTolerance),
            reason: '$note',
          );
        }
        expect(
          result.tuningOffsetCents,
          closeTo(detune, steadyCentsTolerance),
          reason: describe(result),
        );
      });
    }

    test('30 cents flat at 44.1 kHz behaves the same', () {
      final phrase = detunedPhrase(-30, sampleRate: 44100);
      final result = analyzePhrase(phrase);
      expectNotes(result, phrase.notes);
      expect(result.tuningOffsetCents, closeTo(-30, steadyCentsTolerance));
    });

    test('40 cents flat with ±10 cents scatter per note (seeded)', () {
      // A real singer is not uniformly off: each note −40 ± 10 cents, so
      // some notes are 50 cents flat, exactly between two semitones without
      // the phrase offset.
      final random = SeededRandom(2026);
      final notes = [
        for (final midi in scale)
          SynthNote(
            midi,
            cents: -40 + random.nextRange(-10, 10),
            duration: const Duration(milliseconds: 350),
          ),
      ];
      final phrase = renderPhrase(notes, sampleRate: 16000);
      final result = analyzePhrase(phrase);
      expectNotes(result, phrase.notes);
      expect(result.tuningOffsetCents, closeTo(-40, steadyCentsTolerance));
    });
  });
}
