// MusicalKey.spellMidi: naming a MIDI note (e.g. a sung pitch) in a key.
// Convention: docs/theory-conventions.md → "Naming a MIDI note in a key".
// Notes of the key are checked against music21 (key_spell.json); notes
// outside the key follow our own convention, which music21 has no function
// for, so they are hand-tested here.
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

import '../oracle/fixtures.dart';

MusicalKey key(String text) => MusicalKey.parse(text);

/// Spells each MIDI note in [keyName] and returns the ASCII names.
List<String> spell(String keyName, List<int> midis) => [
  for (final m in midis) key(keyName).spellMidi(m).toString(),
];

void main() {
  group('oracle: MIDI notes of the key (music21)', () {
    final cases = loadCases('key_spell.json');

    // 21 tonics × MIDI 21–108 (88 notes), only the pitches of the key: 7 of
    // 12 pitch classes in major, 9 in minor (natural + raised 6th and 7th).
    test('has cases', () {
      expect(cases, hasLength(2463));
      expect(cases.where((c) => c['mode'] == 'major'), hasLength(1078));
    });

    for (final c in cases) {
      final keyName = '${c['tonic']} ${c['mode']}';
      test('${c['midi']} in $keyName = ${c['note']}', () {
        final k = MusicalKey(
          Note.parse('${c['tonic']}4'),
          KeyMode.values.byName(c['mode']! as String),
        );
        final note = k.spellMidi(c['midi']! as int);
        expect(note.toString(), c['note']);
        expect(note.midi, c['midi']);
      });
    }
  });

  group('notes of the key take the key’s spelling', () {
    test('C major: the white keys', () {
      expect(spell('C major', [60, 62, 64, 65, 67, 69, 71, 72]), [
        'C4', 'D4', 'E4', 'F4', 'G4', 'A4', 'B4', 'C5', //
      ]);
    });

    test('A minor: natural minor plus raised 6th and 7th (F♯, G♯)', () {
      // Kostka/Payne; theory-conventions → Key signatures: the raised 6th
      // and 7th are written as accidentals, so G♯ (leading tone), not A♭.
      expect(spell('A minor', [65, 66, 67, 68]), ['F4', 'F#4', 'G4', 'G#4']);
    });

    test('G♯ minor: the raised 7th is F𝄪, not G', () {
      expect(key('G# minor').spellMidi(67).toString(), 'F##4');
      expect(key('G# minor').spellMidi(65).toString(), 'E#4');
    });

    test('E♭ minor: C♭ (natural 6th), C and D (raised 6th and 7th)', () {
      expect(spell('Eb minor', [71, 72, 73, 74]), [
        'Cb5', 'C5', 'Db5', 'D5', //
      ]);
    });

    test('D♯ minor: B♯ and C𝄪 (raised 6th and 7th)', () {
      expect(spell('D# minor', [59, 60, 61, 62]), [
        'B3', 'B#3', 'C#4', 'C##4', //
      ]);
    });
  });

  group('notes outside the key', () {
    // Convention: fewest accidentals; one sharp against one flat goes by the
    // key signature (sharps in sharp keys and C major / A minor, flats in
    // flat keys).
    test('C major: sharps', () {
      expect(spell('C major', [61, 63, 66, 68, 70]), [
        'C#4', 'D#4', 'F#4', 'G#4', 'A#4', //
      ]);
    });

    test('G major: sharps, and F (not E♯)', () {
      expect(spell('G major', [61, 63, 65, 68, 70]), [
        'C#4', 'D#4', 'F4', 'G#4', 'A#4', //
      ]);
    });

    test('D major: sharps, and F and C (not E♯ and B♯)', () {
      expect(spell('D major', [60, 63, 65, 68, 70]), [
        'C4', 'D#4', 'F4', 'G#4', 'A#4', //
      ]);
    });

    test('F major: flats, and B (not C♭)', () {
      expect(spell('F major', [61, 63, 66, 68, 71]), [
        'Db4', 'Eb4', 'Gb4', 'Ab4', 'B4', //
      ]);
    });

    test('B♭ major: flats, and B and E (not C♭ and F♭)', () {
      expect(spell('Bb major', [61, 64, 66, 68, 71]), [
        'Db4', 'E4', 'Gb4', 'Ab4', 'B4', //
      ]);
    });

    test('A minor (no signature): sharps', () {
      expect(spell('A minor', [61, 63, 70]), ['C#4', 'D#4', 'A#4']);
    });

    test('D minor (one flat): flats, even for the major 3rd', () {
      // The signature decides, not the harmony: F♯ as the 3rd of V/iv
      // would be written F♯, but a lone sung pitch has no harmony.
      expect(spell('D minor', [63, 66, 68]), ['Eb4', 'Gb4', 'Ab4']);
    });

    test('C minor: E (not F♭), D♭ and G♭', () {
      expect(spell('C minor', [61, 64, 66]), ['Db4', 'E4', 'Gb4']);
    });

    test('E♭ minor and D♯ minor: the same naturals outside the key', () {
      expect(spell('Eb minor', [64, 67, 69]), ['E4', 'G4', 'A4']);
      expect(spell('D# minor', [64, 67, 69]), ['E4', 'G4', 'A4']);
    });

    test('C♯ major: naturals, never 𝄪', () {
      expect(spell('C# major', [62, 64, 67, 69, 71]), [
        'D4', 'E4', 'G4', 'A4', 'B4', //
      ]);
    });

    test('C♭ major: naturals, never 𝄫', () {
      expect(spell('Cb major', [60, 62, 65, 67, 69]), [
        'C4', 'D4', 'F4', 'G4', 'A4', //
      ]);
    });
  });

  group('enharmonic and octave boundaries', () {
    // theory-conventions → Pitch and octaves: the octave belongs to the letter.
    test('B♯/C: 60 is B♯3 in C♯ major, C4 in C major and D major', () {
      expect(key('C# major').spellMidi(60).toString(), 'B#3');
      expect(key('C major').spellMidi(60).toString(), 'C4');
      expect(key('D major').spellMidi(60).toString(), 'C4');
    });

    test('E♯/F: 65 is E♯4 in F♯ major, F4 in F major and G major', () {
      expect(key('F# major').spellMidi(65).toString(), 'E#4');
      expect(key('F major').spellMidi(65).toString(), 'F4');
      expect(key('G major').spellMidi(65).toString(), 'F4');
    });

    test('C♭/B: 59 and 71 are C♭4 and C♭5 in G♭ major, B in G major', () {
      expect(spell('Gb major', [59, 71]), ['Cb4', 'Cb5']);
      expect(spell('G major', [59, 71]), ['B3', 'B4']);
    });

    test('F♭/E: 64 is F♭4 in C♭ major, E4 in C major', () {
      expect(key('Cb major').spellMidi(64).toString(), 'Fb4');
      expect(key('C major').spellMidi(64).toString(), 'E4');
    });

    test('MIDI 21 (lowest piano key)', () {
      expect(key('C major').spellMidi(21).toString(), 'A0');
      expect(key('Eb minor').spellMidi(21).toString(), 'A0'); // outside
      expect(key('Fb major').spellMidi(21).toString(), 'Bbb0');
    });

    test('MIDI 108 (highest piano key)', () {
      expect(key('C major').spellMidi(108).toString(), 'C8');
      expect(key('Cb major').spellMidi(108).toString(), 'C8'); // outside
      expect(key('C# major').spellMidi(108).toString(), 'B#7');
    });

    test('MIDI 0 and 127 are accepted', () {
      expect(key('C# major').spellMidi(0).toString(), 'B#-2');
      expect(key('C major').spellMidi(127).toString(), 'G9');
    });

    test('the tonic’s octave does not matter', () {
      final low = MusicalKey(Note.parse('Ab1'), KeyMode.major);
      final high = MusicalKey(Note.parse('Ab6'), KeyMode.major);
      for (var m = 0; m <= 127; m++) {
        expect(low.spellMidi(m), high.spellMidi(m));
      }
    });
  });

  group('invalid input', () {
    test('MIDI outside 0–127 is a RangeError', () {
      expect(() => key('C major').spellMidi(-1), throwsRangeError);
      expect(() => key('C major').spellMidi(128), throwsRangeError);
    });

    test('a degree that would need a triple sharp throws, not re-spells', () {
      // D𝄪 minor: the raised 7th would be C triple sharp. The other notes of
      // the key are still named.
      final k = MusicalKey(Note.parse('D##4'), KeyMode.minor);
      expect(
        () => k.spellMidi(63),
        throwsA(isA<SpellingOutOfRangeException>()),
      );
      expect(k.spellMidi(64).toString(), 'D##4');
      expect(k.spellMidi(73).toString(), 'B##4'); // raised 6th
    });

    test('a key whose scale cannot be spelled throws', () {
      final k = MusicalKey(Note.parse('B##4'), KeyMode.minor);
      expect(
        () => k.spellMidi(60),
        throwsA(isA<SpellingOutOfRangeException>()),
      );
    });
  });

  group('every key, every MIDI note 21–108 (properties)', () {
    const tonics = [
      'Cb', 'C', 'C#', 'Db', 'D', 'D#', 'Eb', 'E', 'E#', 'Fb', 'F', 'F#', //
      'Gb', 'G', 'G#', 'Ab', 'A', 'A#', 'Bb', 'B', 'B#', //
    ];
    for (final tonic in tonics) {
      for (final mode in KeyMode.values) {
        test('$tonic ${mode.name}', () {
          final k = MusicalKey(Note.parse('${tonic}4'), mode);
          final inKey = {
            for (final s in k.scaleForms)
              for (final n in s.notes) (n.letter, n.accidental),
          };
          final preferSharp = k.signatureCount >= 0;
          for (var m = 21; m <= 108; m++) {
            final note = k.spellMidi(m);
            expect(note.midi, m, reason: '$note');
            if (inKey.contains((note.letter, note.accidental))) continue;
            // Outside the key: no in-key spelling sounds like it…
            expect(
              inKey.any(
                (s) =>
                    (s.$1.naturalPitchClass + s.$2.alteration) % 12 == m % 12,
              ),
              isFalse,
              reason: '$m in $k → $note',
            );
            // …at most one accidental, in the signature's direction.
            final alteration = note.accidental.alteration;
            expect(alteration.abs(), lessThanOrEqualTo(1));
            if (alteration != 0) {
              expect(alteration > 0, preferSharp, reason: '$m in $k');
            }
            // A natural is used whenever one exists.
            expect(
              note.enharmonicSpellings.any(
                (n) => n.accidental == Accidental.natural,
              ),
              alteration == 0,
            );
          }
        });
      }
    }
  });
}
