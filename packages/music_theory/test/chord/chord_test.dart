// Hand tests for chords. Expected spellings and qualities are the standard
// ones in Open Music Theory ("Triads", "Seventh chords") and Kostka/Payne,
// *Tonal Harmony*, ch. 3. Lead-sheet symbols follow docs/theory-conventions.md
// → Chords. Spelling and identification of every tertian chord are also
// checked against music21 in oracle_test.dart; this file covers what music21
// cannot (suspended chords) and the engine's own API.
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

Chord chord(String root, ChordType type, {int inversion = 0}) =>
    Chord(Note.parse(root), type, inversion: inversion);

List<String> names(List<Note> notes) => [for (final n in notes) '$n'];

List<Note> parse(List<String> notes) => [for (final n in notes) Note.parse(n)];

void main() {
  group('spelling: tones skip one letter, spelled from intervals', () {
    test('E major is E G♯ B, not E A♭ B', () {
      expect(names(chord('E4', ChordType.major).tones), ['E4', 'G#4', 'B4']);
    });

    test('the four triads on C', () {
      expect(names(chord('C4', ChordType.major).tones), ['C4', 'E4', 'G4']);
      expect(names(chord('C4', ChordType.minor).tones), ['C4', 'Eb4', 'G4']);
      expect(names(chord('C4', ChordType.diminished).tones), [
        'C4', 'Eb4', 'Gb4', //
      ]);
      expect(names(chord('C4', ChordType.augmented).tones), [
        'C4', 'E4', 'G#4', //
      ]);
    });

    test('B°7 is B D F A♭: the 7th is a diminished 7th, not G♯', () {
      expect(names(chord('B3', ChordType.diminishedSeventh).tones), [
        'B3', 'D4', 'F4', 'Ab4', //
      ]);
    });

    test('G7 is G B D F; Bø7 is B D F A', () {
      expect(names(chord('G3', ChordType.dominantSeventh).tones), [
        'G3', 'B3', 'D4', 'F4', //
      ]);
      expect(names(chord('B3', ChordType.halfDiminishedSeventh).tones), [
        'B3', 'D4', 'F4', 'A4', //
      ]);
    });

    test('sus chords replace the third', () {
      expect(names(chord('D4', ChordType.sus2).tones), ['D4', 'E4', 'A4']);
      expect(names(chord('D4', ChordType.sus4).tones), ['D4', 'G4', 'A4']);
    });

    test('a tone needing a triple accidental is rejected, not re-spelled', () {
      // B♯ augmented would need F triple sharp.
      expect(
        () => chord('B#4', ChordType.augmented),
        throwsA(
          isA<SpellingOutOfRangeException>().having(
            (e) => e.message,
            'message',
            contains('B♯+'),
          ),
        ),
      );
    });
  });

  group('every tertian type stacks thirds in root position', () {
    for (final type in ChordType.values.where((t) => t.isTertian)) {
      test(type.name, () {
        for (final letter in NoteLetter.values) {
          for (final accidental in [
            Accidental.flat,
            Accidental.natural,
            Accidental.sharp,
          ]) {
            final Chord c;
            try {
              c = Chord(Note(letter, accidental, 4), type);
            } on SpellingOutOfRangeException {
              continue;
            }
            for (var i = 0; i + 1 < c.tones.length; i++) {
              expect(Interval.between(c.tones[i], c.tones[i + 1]).number, 3);
            }
          }
        }
      });
    }
  });

  group('symbols and names', () {
    test('lead-sheet symbols for every type on C', () {
      expect(
        [for (final t in ChordType.values) chord('C4', t).symbol],
        [
          'C', 'Cm', 'C°', 'C+', 'Csus2', 'Csus4', //
          'Cmaj7', 'C7', 'Cm7', 'Cø7', 'C°7', 'Cm(maj7)', //
        ],
      );
    });

    test('accidentals use display symbols', () {
      expect(chord('F#4', ChordType.minorSeventh).symbol, 'F♯m7');
      expect(chord('Bb3', ChordType.major).name, 'B♭ major triad');
    });

    test('inversions add the bass after a slash', () {
      expect(chord('C4', ChordType.major, inversion: 1).symbol, 'C/E');
      expect(chord('C4', ChordType.major, inversion: 2).symbol, 'C/G');
      expect(
        chord('G3', ChordType.dominantSeventh, inversion: 3).symbol,
        'G7/F',
      );
      expect(chord('Ab3', ChordType.minor, inversion: 1).symbol, 'A♭m/C♭');
    });

    test('tone names', () {
      expect(
        [for (var i = 0; i < 4; i++) ChordType.dominantSeventh.toneName(i)],
        ['root', 'third', 'fifth', 'seventh'],
      );
      expect(ChordType.sus2.toneName(1), 'second');
      expect(ChordType.sus4.toneName(1), 'fourth');
    });

    test('ids are unique and look up their type', () {
      final ids = {for (final t in ChordType.values) t.id};
      expect(ids, hasLength(ChordType.values.length));
      for (final t in ChordType.values) {
        expect(ChordType.byId(t.id), same(t));
      }
      expect(ChordType.byId('power'), isNull);
    });
  });

  group('inversions', () {
    test('each inversion moves the lowest tone up an octave', () {
      final c = chord('C4', ChordType.major);
      expect(names(c.notes), ['C4', 'E4', 'G4']);
      expect(names(c.inverted(1).notes), ['E4', 'G4', 'C5']);
      expect(names(c.inverted(2).notes), ['G4', 'C5', 'E5']);
      expect(c.inverted(1).bass, Note.parse('E4'));
      expect(c.inverted(2).inversionName, 'second inversion');
    });

    test('seventh chords have a third inversion; triads do not', () {
      final g7 = chord('G3', ChordType.dominantSeventh, inversion: 3);
      expect(names(g7.notes), ['F4', 'G4', 'B4', 'D5']);
      expect(g7.inversionName, 'third inversion');
      expect(
        () => chord('C4', ChordType.major, inversion: 3),
        throwsRangeError,
      );
    });

    test('an inversion keeps the root, tones and pitch classes', () {
      final c = chord('Eb4', ChordType.minorSeventh);
      for (var i = 0; i < 4; i++) {
        final inv = c.inverted(i);
        expect(inv.root, c.root);
        expect(inv.tones, c.tones);
        expect(inv.pitchClasses, c.pitchClasses);
      }
    });
  });

  group('identify (by spelling)', () {
    test('root position and inversions', () {
      expect(Chord.identify(parse(['C4', 'E4', 'G4'])), [
        chord('C4', ChordType.major),
      ]);
      expect(Chord.identify(parse(['E4', 'G4', 'C5'])), [
        chord('C4', ChordType.major, inversion: 1),
      ]);
    });

    test('open voicings and doubled notes', () {
      final found = Chord.identify(parse(['G2', 'F3', 'B3', 'D4', 'G4']));
      expect(found, [chord('G2', ChordType.dominantSeventh)]);
    });

    test('order of the input does not matter; the lowest note is the bass', () {
      expect(Chord.identify(parse(['C5', 'G4', 'E4'])), [
        chord('C4', ChordType.major, inversion: 1),
      ]);
    });

    test('spelling decides the root: C E G♯ vs C E A♭', () {
      expect(Chord.identify(parse(['C4', 'E4', 'G#4'])), [
        chord('C4', ChordType.augmented),
      ]);
      expect(Chord.identify(parse(['C4', 'E4', 'Ab4'])), [
        chord('Ab3', ChordType.augmented, inversion: 1),
      ]);
    });

    test('B D F A♭ is B°7; the same keys spelled B D F G♯ are G♯°7/B', () {
      expect(Chord.identify(parse(['B3', 'D4', 'F4', 'Ab4'])), [
        chord('B3', ChordType.diminishedSeventh),
      ]);
      final gSharp = Chord.identify(parse(['B3', 'D4', 'F4', 'G#4']));
      expect(gSharp, [chord('G#3', ChordType.diminishedSeventh, inversion: 1)]);
      expect(gSharp.single.symbol, 'G♯°7/B');
    });

    test('C E G A is Am7 over C (C6 is not a type the engine knows yet)', () {
      expect(Chord.identify(parse(['C4', 'E4', 'G4', 'A4'])), [
        chord('A3', ChordType.minorSeventh, inversion: 1),
      ]);
    });

    test('suspended chords can be read two ways: Csus2 = Gsus4', () {
      // C D G: with C as root it is Csus2 in root position; with G as root it
      // is G C D = Gsus4, with its 4th (C) in the bass.
      final found = Chord.identify(parse(['C4', 'D4', 'G4']));
      expect(found, [
        chord('C4', ChordType.sus2),
        chord('G3', ChordType.sus4, inversion: 1),
      ]);
      expect(found.last.symbol, 'Gsus4/C');
    });

    test('nothing for too few notes, clusters or an empty list', () {
      expect(Chord.identify(const []), isEmpty);
      expect(Chord.identify(parse(['C4', 'E4'])), isEmpty);
      expect(Chord.identify(parse(['C4', 'D4', 'E4'])), isEmpty);
    });
  });

  group('membership', () {
    test('toneIndexOf matches spelling, any octave', () {
      final c = chord('B3', ChordType.diminishedSeventh);
      expect(c.toneIndexOf(Note.parse('Ab6')), 3);
      expect(c.toneIndexOf(Note.parse('G#4')), isNull);
      expect(c.toneIndexOf(Note.parse('B1')), 0);
    });

    test(
      'soundsLike compares pitch classes: keys pressed have no spelling',
      () {
        final c = chord('Eb4', ChordType.major);
        // D♯ G A♯ on the keyboard: the same keys as E♭ G B♭.
        expect(c.soundsLike(parse(['D#3', 'G4', 'A#4', 'D#5'])), isTrue);
        expect(c.soundsLike(parse(['Eb4', 'G4'])), isFalse);
        expect(c.soundsLike(parse(['Eb4', 'G4', 'Bb4', 'C5'])), isFalse);
      },
    );
  });
}
