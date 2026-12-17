// Checks the rhythm and meter engine against music21.
// Regenerate the fixtures with tools/theory_oracle/generate_fixtures.py.
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  group('oracle: rhythmic values', () {
    final cases = loadCases('rhythmic_values.json');

    test('has cases', () => expect(cases, hasLength(10)));

    for (final c in cases) {
      final dotted = c['dotted']! as bool;
      test('${dotted ? 'dotted ' : ''}${c['type']} = ${c['ticks']} ticks', () {
        final value = RhythmicValue(
          NoteValue.values.byName(c['type']! as String),
          dotted: dotted,
        );
        expect(value.ticks, c['ticks']);
        expect(RhythmicValue.all, contains(value));
      });
    }
  });

  group('oracle: time signatures', () {
    final cases = loadCases('time_signatures.json');

    // Tops 1–18 over 1, 2, 4, 8 and 16 (90), minus 3/8 and 3/16 (music21
    // calls them one-beat meters; we follow Kostka/Payne, hand-tested) and
    // the five compound meters over 1 (unsupported).
    test('has cases', () => expect(cases, hasLength(83)));

    for (final c in cases) {
      test('${c['signature']}', () {
        final ts = TimeSignature.parse(c['signature']! as String);
        expect(ts.toString(), c['signature']);
        expect(ts.ticksPerBar, c['barTicks']);
        expect(ts.beatCount, c['beatCount']);
        expect(ts.ticksPerBeat, c['beatTicks']);
        expect(ts.beatValue.ticks, c['beatTicks']);
        expect(ts.isCompound, c['compound']);
        if (c['beatDivisionCount'] != null) {
          expect(ts.beatDivisionCount, c['beatDivisionCount']);
        }
      });
    }
  });

  group('oracle: tempo', () {
    final cases = loadCases('tempi.json');

    test('has cases', () => expect(cases, hasLength(312)));

    const beats = {
      'quarter': RhythmicValue.quarter,
      'dottedQuarter': RhythmicValue.dottedQuarter,
      'half': RhythmicValue.half,
      'eighth': RhythmicValue.eighth,
    };

    for (final c in cases) {
      test('${c['beat']} = ${c['bpm']}, tick ${c['tick']}', () {
        final tempo = Tempo(c['bpm']! as int, beat: beats[c['beat']]!);
        final exactMicroseconds = (c['seconds']! as num) * 1e6;
        // Whole microseconds, rounded to the nearest
        // (docs/theory-conventions.md, "Rhythm and meter").
        expect(
          tempo.microsecondsAt(c['tick']! as int),
          closeTo(exactMicroseconds, 0.5 + 1e-6),
        );
      });
    }
  });
}
