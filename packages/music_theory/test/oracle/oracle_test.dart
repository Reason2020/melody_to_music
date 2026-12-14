// Checks the engine against answers produced independently by music21.
// Regenerate the fixtures with tools/theory_oracle/generate_fixtures.py.
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

import 'fixtures.dart';

void main() {
  group('oracle: notes', () {
    final cases = loadCases('notes.json');

    test('has cases', () => expect(cases, hasLength(315)));

    for (final c in cases) {
      test('${c['note']} → MIDI ${c['midi']}', () {
        final note = Note.parse(c['note']! as String);
        expect(note.midi, c['midi']);
        expect(note.frequency(), closeTo(c['frequency']! as num, 1e-9));
        expect(note.toString(), c['note']);
      });
    }
  });

  group('oracle: interval between notes', () {
    final cases = loadCases('intervals_between.json');

    test('has cases', () => expect(cases.length, greaterThan(2500)));

    for (final c in cases) {
      test('${c['lower']} → ${c['upper']} = ${c['name']}', () {
        final lower = Note.parse(c['lower']! as String);
        final upper = Note.parse(c['upper']! as String);
        final interval = Interval.between(lower, upper);
        expect(interval.name, c['name']);
        expect(interval.semitones, c['semitones']);
        // Argument order must not matter.
        expect(Interval.between(upper, lower), interval);
        // Parsing the name must give back the same interval.
        expect(Interval.parse(c['name']! as String), interval);
      });
    }
  });

  group('oracle: interval properties', () {
    for (final c in loadCases('interval_properties.json')) {
      test('${c['name']}', () {
        final interval = Interval.parse(c['name']! as String);
        expect(interval.semitones, c['semitones']);
        expect(interval.inversion.name, c['inversion']);
        expect(interval.semiSimple.name, c['semiSimple']);
        expect(interval.simple.name, c['simple']);
      });
    }
  });

  group('oracle: transposition', () {
    final cases = loadCases('transpositions.json');

    test('has cases', () => expect(cases, hasLength(1225)));

    for (final c in cases) {
      final start = Note.parse(c['start']! as String);
      final interval = Interval.parse(c['interval']! as String);
      for (final (descending, key) in [(false, 'up'), (true, 'down')]) {
        final expected = c[key] as String?;
        test(
          '${c['start']} $key ${c['interval']} = ${expected ?? 'unspellable'}',
          () {
            if (expected == null) {
              expect(
                () => start.transpose(interval, descending: descending),
                throwsA(isA<SpellingOutOfRangeException>()),
              );
            } else {
              expect(
                start.transpose(interval, descending: descending).toString(),
                expected,
              );
            }
          },
        );
      }
    }
  });

  group('oracle: scales', () {
    final cases = loadCases('scales.json');

    // 35 tonics (C𝄫 … B𝄪) × 9 types. Jazz melodic minor and the pentatonic
    // scales have no music21 class and are covered in scale_test.dart.
    test('has cases', () => expect(cases, hasLength(315)));

    for (final c in cases) {
      final tonic = Note.parse(c['tonic']! as String);
      final type = ScaleType.byId(c['type']! as String)!;
      final up = (c['ascending'] as List<Object?>?)?.cast<String>();
      final down = (c['descending'] as List<Object?>?)?.cast<String>();
      test('${c['tonic']} ${c['type']}', () {
        // The engine rejects a scale if either direction needs a triple
        // accidental.
        if (up == null || down == null) {
          expect(
            () => Scale(tonic, type),
            throwsA(isA<SpellingOutOfRangeException>()),
          );
          return;
        }
        final scale = Scale(tonic, type);
        expect([for (final n in scale.ascending()) '$n'], up);
        expect([for (final n in scale.descending()) '$n'], down);
      });
    }
  });
}
