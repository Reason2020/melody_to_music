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

  group('oracle: chord spelling', () {
    final cases = loadCases('chords.json');

    // 35 roots (C𝄫 … B𝄪) × 12 types.
    test('has cases', () => expect(cases, hasLength(420)));

    for (final c in cases) {
      final root = Note.parse(c['root']! as String);
      final type = ChordType.byId(c['type']! as String)!;
      final tones = (c['tones'] as List<Object?>?)?.cast<String>();
      test('${c['root']} ${c['type']}', () {
        if (tones == null) {
          expect(
            () => Chord(root, type),
            throwsA(isA<SpellingOutOfRangeException>()),
          );
          return;
        }
        final chord = Chord(root, type);
        expect([
          for (final n in chord.tones)
            '${n.letter.symbol}${n.accidental.ascii}',
        ], tones);
      });
    }
  });

  group('oracle: chord identification', () {
    final cases = loadCases('chord_identification.json');

    // 21 roots (single accidentals) × 10 tertian types × every inversion,
    // less the 11 voicings that need a triple accidental.
    test('has cases', () => expect(cases, hasLength(745)));

    for (final c in cases) {
      final notes = [
        for (final n in (c['notes']! as List<Object?>).cast<String>())
          Note.parse(n),
      ];
      final type = ChordType.byId(c['type']! as String)!;
      final inversion = c['inversion']! as int;
      test('${c['notes']} = ${c['root']} ${c['type']} inv $inversion', () {
        // music21 gives the root where it sounds in the voicing (an octave up
        // once it is no longer the bass); ours is the root-position root.
        final m21Root = Note.parse(c['root']! as String);
        final found = Chord.identify(notes);
        expect(found, hasLength(1));
        final chord = found.single;
        expect(chord.type, type);
        expect(chord.inversion, inversion);
        expect(
          chord.root,
          Note(
            m21Root.letter,
            m21Root.accidental,
            m21Root.octave - (inversion == 0 ? 0 : 1),
          ),
        );
        // Building the chord gives back the same voicing.
        expect(chord.notes, notes);
      });
    }
  });
  MusicalKey keyOf(Map<String, Object?> c) => MusicalKey(
    Note.parse('${c['tonic']}4'),
    KeyMode.values.byName(c['mode']! as String),
  );

  group('oracle: keys', () {
    final cases = loadCases('keys.json');

    // 21 tonics (≤ one accidental) × 2 modes.
    test('has cases', () => expect(cases, hasLength(42)));

    for (final c in cases) {
      test('${c['tonic']} ${c['mode']}', () {
        final key = keyOf(c);
        expect(key.signatureCount, c['sharps']);
        final r = key.relative.tonic;
        expect('${r.letter.symbol}${r.accidental.ascii}', c['relative']);
        // The relative key shares the signature.
        expect(key.relative.signatureCount, key.signatureCount);
        expect(key.relative.relative, key);
      });
    }
  });

  group('oracle: Roman numerals in a key', () {
    final cases = loadCases('roman_numerals.json');

    // 42 keys × every diatonic numeral in every inversion and the applied
    // chords V, V6, V7, V65, V42, vii°, vii°7, vii°65 (and viiø7 of major
    // targets) of every tonicizable triad.
    test('has cases', () => expect(cases, hasLength(4746)));

    for (final c in cases) {
      final notes = (c['notes'] as List<Object?>?)?.cast<String>();
      test('${c['numeral']} in ${c['tonic']} ${c['mode']}', () {
        final key = keyOf(c);
        final numeral = RomanNumeral.parse(c['numeral']! as String);
        expect(numeral.symbol, c['numeral']);
        if (notes == null) {
          expect(
            () => numeral.chordIn(key),
            throwsA(isA<SpellingOutOfRangeException>()),
          );
          return;
        }
        final chord = numeral.chordIn(key);
        expect([
          for (final n in chord.notes)
            '${n.letter.symbol}${n.accidental.ascii}',
        ], notes);
        final root = chord.root;
        expect('${root.letter.symbol}${root.accidental.ascii}', c['root']);
        expect(chord.inversion, c['inversion']);
        // The root lies in the octave from the tonic up.
        expect(
          root.staffPosition - key.tonic.staffPosition,
          inInclusiveRange(0, 6),
        );
        // Reading the chord back in the key finds the same numeral, unless
        // an applied chord is also a chord of the key (V/IV = I in major,
        // V/VII = IV in minor): then only the diatonic reading is given.
        final readings = RomanNumeral.identify(chord, key);
        if (!readings.contains(numeral)) {
          expect(numeral.isApplied, isTrue, reason: '$readings');
          expect(readings, isNotEmpty);
          for (final r in readings) {
            expect(r.isApplied, isFalse);
            expect(r.chordIn(key).notes, chord.notes);
          }
        }
      });
    }
  });

  group('oracle: naming a triad in a key', () {
    final cases = loadCases('roman_identification.json');

    test('has cases', () => expect(cases, hasLength(987)));

    for (final c in cases) {
      final notes = [
        for (final n in (c['notes']! as List<Object?>).cast<String>())
          Note.parse(n),
      ];
      test('${c['notes']} in ${c['tonic']} ${c['mode']} = ${c['numeral']}', () {
        final key = keyOf(c);
        final chord = Chord.identify(notes).single;
        expect(RomanNumeral.identify(chord, key).first.symbol, c['numeral']);
      });
    }
  });
}
