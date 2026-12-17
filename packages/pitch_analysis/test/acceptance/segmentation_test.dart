// M11 acceptance criterion 2 (docs/milestones/M11-singing-input.md):
// "Vibrato (±50 cents) stays one note; slides into notes are trimmed;
// repeated same-pitch notes split at breaks; notes < 80 ms are dropped."
//
// Black-box through the public API, on synthetic voices
// (test/support/signals.dart). Pitch tolerance ±10 cents on the note's
// steady pitch (criterion 1), onsets ±50 ms and offsets max(50 ms, 20 %)
// (see test/support/note_matching.dart).
import 'package:pitch_analysis/pitch_analysis.dart';
import 'package:test/test.dart';

import '../support/note_matching.dart';
import '../support/signals.dart';

/// Analyses [phrase], checks the general contract and returns the result.
PitchAnalysis analyzeChecked(Phrase phrase) {
  final result = analyzePhrase(phrase);
  expectContract(result, inputDuration: phrase.duration);
  return result;
}

void main() {
  group('vibrato stays one note', () {
    // Typical sung vibrato: 5–7 Hz, up to about ±50 cents. The note's pitch
    // is the centre of the vibrato.
    for (final rate in [5.0, 6.0, 7.0]) {
      for (final midi in [48, 64, 76]) {
        test('$rate Hz, ±50 cents, MIDI $midi → one note at the centre', () {
          final phrase = renderPhrase([
            SynthNote(
              midi,
              duration: const Duration(seconds: 1),
              vibratoRateHz: rate,
              vibratoDepthCents: 50,
            ),
          ], sampleRate: 16000);
          expectNotes(analyzeChecked(phrase), phrase.notes);
        });
      }
    }

    test('a melody with vibrato on every note keeps its notes', () {
      final phrase = renderPhrase(const [
        SynthNote(
          60,
          duration: Duration(milliseconds: 700),
          vibratoRateHz: 5.5,
          vibratoDepthCents: 50,
        ),
        SynthNote(
          62,
          duration: Duration(milliseconds: 700),
          vibratoRateHz: 6,
          vibratoDepthCents: 50,
          gapAfter: Duration.zero,
        ),
        SynthNote(
          64,
          duration: Duration(milliseconds: 700),
          vibratoRateHz: 6.5,
          vibratoDepthCents: 50,
        ),
      ], sampleRate: 16000);
      expectNotes(analyzeChecked(phrase), phrase.notes);
    });
  });

  group('slides into notes are trimmed', () {
    // A scoop of −150 cents over 80 ms. If the scoop were averaged into a
    // 300 ms note its pitch would read about 20 cents flat (mean −75 cents
    // over 80 of 300 ms), outside ±10, so these tests tell whether the
    // slide was trimmed. The onset may be at the start of the scoop or of
    // the steady pitch.
    for (final length in [300, 600]) {
      test(
        'scoop −150 cents / 80 ms into E4, $length ms → one steady note',
        () {
          final phrase = renderPhrase([
            SynthNote(
              64,
              duration: Duration(milliseconds: length),
              scoopCents: -150,
              scoopDuration: const Duration(milliseconds: 80),
            ),
          ], sampleRate: 16000);
          expectNotes(
            analyzeChecked(phrase),
            phrase.notes,
            allowScoopOnset: true,
          );
        },
      );
    }

    test('falling into a note from above (+150 cents / 80 ms)', () {
      final phrase = renderPhrase(const [
        SynthNote(
          67,
          duration: Duration(milliseconds: 300),
          scoopCents: 150,
          scoopDuration: Duration(milliseconds: 80),
        ),
      ], sampleRate: 16000);
      expectNotes(analyzeChecked(phrase), phrase.notes, allowScoopOnset: true);
    });

    test('scoops on every note of a melody', () {
      const scoop = Duration(milliseconds: 80);
      final phrase = renderPhrase(const [
        SynthNote(60, scoopCents: -150, scoopDuration: scoop),
        SynthNote(64, scoopCents: -150, scoopDuration: scoop),
        SynthNote(67, scoopCents: -150, scoopDuration: scoop),
      ], sampleRate: 16000);
      expectNotes(analyzeChecked(phrase), phrase.notes, allowScoopOnset: true);
    });

    test('a legato glide C4 → E4 over 200 ms gives no in-between notes', () {
      // The glide passes D and D♯ for about 50 ms each: too short to be
      // notes. Expected: just C4 and E4.
      final phrase = renderPhrase(const [
        SynthNote(60, gapAfter: Duration.zero),
        SynthNote(
          64,
          duration: Duration(milliseconds: 500),
          scoopCents: -400,
          scoopDuration: Duration(milliseconds: 200),
        ),
      ], sampleRate: 16000);
      expectNotes(analyzeChecked(phrase), phrase.notes, allowScoopOnset: true);
    });
  });

  group('repeated same-pitch notes split at breaks', () {
    test('four D4s with 120 ms breaks → four notes', () {
      final phrase = renderPhrase([
        for (var i = 0; i < 4; i++)
          const SynthNote(
            62,
            duration: Duration(milliseconds: 250),
            gapAfter: Duration(milliseconds: 120),
          ),
      ], sampleRate: 16000);
      expectNotes(analyzeChecked(phrase), phrase.notes, checkOffsets: true);
    });

    test('staccato A3s, 150 ms notes with 120 ms breaks → five notes', () {
      final phrase = renderPhrase([
        for (var i = 0; i < 5; i++)
          const SynthNote(
            57,
            duration: Duration(milliseconds: 150),
            gapAfter: Duration(milliseconds: 120),
          ),
      ], sampleRate: 16000);
      expectNotes(analyzeChecked(phrase), phrase.notes);
    });
  });

  group('notes shorter than 80 ms are dropped', () {
    test('a 50 ms blip between two notes is dropped', () {
      final phrase = renderPhrase(const [
        SynthNote(60),
        SynthNote(67, duration: Duration(milliseconds: 50)),
        SynthNote(64),
      ], sampleRate: 16000);
      final notes = phrase.notes;
      expectNotes(analyzeChecked(phrase), [notes[0], notes[2]]);
    });

    test('a 70 ms note between two notes is dropped (under 80 ms)', () {
      final phrase = renderPhrase(const [
        SynthNote(60),
        SynthNote(67, duration: Duration(milliseconds: 70)),
        SynthNote(64),
      ], sampleRate: 16000);
      final notes = phrase.notes;
      expectNotes(analyzeChecked(phrase), [notes[0], notes[2]]);
    });

    test('a 40 ms blip before the first note is dropped', () {
      final phrase = renderPhrase(const [
        SynthNote(72, duration: Duration(milliseconds: 40)),
        SynthNote(65),
      ], sampleRate: 16000);
      expectNotes(analyzeChecked(phrase), [phrase.notes[1]]);
    });

    test('a 150 ms note (well above 80 ms) is kept', () {
      final phrase = renderPhrase(const [
        SynthNote(60),
        SynthNote(67, duration: Duration(milliseconds: 150)),
        SynthNote(64),
      ], sampleRate: 16000);
      expectNotes(analyzeChecked(phrase), phrase.notes);
    });
  });

  group('a 5-note melody: timing', () {
    // "Twinkle" opening shape with different lengths and breaks, including a
    // legato step.
    const melody = [
      SynthNote(60, duration: Duration(milliseconds: 350)),
      SynthNote(60, duration: Duration(milliseconds: 350)),
      SynthNote(
        67,
        duration: Duration(milliseconds: 450),
        gapAfter: Duration(milliseconds: 150),
      ),
      SynthNote(
        67,
        duration: Duration(milliseconds: 300),
        gapAfter: Duration.zero,
      ),
      SynthNote(69, duration: Duration(milliseconds: 600)),
    ];

    for (final rate in [16000, 44100]) {
      test(
        '$rate Hz: right notes, onsets ±50 ms, offsets within tolerance',
        () {
          final phrase = renderPhrase(melody, sampleRate: rate);
          expectNotes(analyzeChecked(phrase), phrase.notes, checkOffsets: true);
        },
      );
    }

    test('notes are in time order and do not overlap', () {
      final result = analyzeChecked(renderPhrase(melody, sampleRate: 16000));
      for (var i = 1; i < result.notes.length; i++) {
        expect(
          result.notes[i].start,
          greaterThanOrEqualTo(result.notes[i - 1].end),
          reason: describe(result),
        );
      }
    });
  });
}
