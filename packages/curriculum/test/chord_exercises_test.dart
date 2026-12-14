import 'dart:math';

import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

Chord chord(String root, ChordType type, {int inversion = 0}) =>
    Chord(Note.parse(root), type, inversion: inversion);

int midi(String note) => Note.parse(note).midi;

/// Every root with at most one accidental, in octave 4.
final List<Note> roots = [
  for (final letter in NoteLetter.values)
    for (final a in [Accidental.flat, Accidental.natural, Accidental.sharp])
      Note(letter, a, 4),
];

void main() {
  group('explanations', () {
    test('quality from stacked thirds', () {
      expect(
        explainChordQuality(chord('D4', ChordType.minor)),
        'D–F is a minor 3rd (3 semitones) and F–A is a major 3rd '
        '(4 semitones). A minor 3rd with a major 3rd on top makes a minor '
        'triad.',
      );
      expect(
        explainChordQuality(chord('G4', ChordType.dominantSeventh)),
        'G–B is a major 3rd (4 semitones), B–D is a minor 3rd (3 semitones) '
        'and D–F is a minor 3rd (3 semitones). Major 3rd + minor 3rd + minor '
        '3rd makes a dominant seventh.',
      );
      expect(
        explainChordQuality(chord('C4', ChordType.sus4)),
        startsWith('C–F is a perfect 4th (5 semitones) and F–G is a major 2nd'),
      );
    });

    test('a chord tone: letters, then the interval', () {
      expect(
        explainChordTone(chord('E4', ChordType.major), 1),
        'The third of the E major triad uses the 3rd letter from E (E–F–G). '
        'In a major triad the third is a major 3rd (4 semitones) above the '
        'root, so it is G♯.',
      );
      expect(
        explainChordTone(chord('C4', ChordType.diminished), 2),
        contains('diminished 5th (6 semitones) above the root, so it is G♭'),
      );
      expect(
        explainChordTone(chord('C4', ChordType.major), 0),
        'C is the root of the C major triad, the note it is built on.',
      );
    });

    test('an inversion: which tone is in the bass', () {
      expect(
        explainInversion(chord('C4', ChordType.major, inversion: 1)),
        'The lowest note is E, the third of C, so it is first inversion: C/E.',
      );
      expect(
        explainInversion(chord('A4', ChordType.minor)),
        'The lowest note is A, the root, so it is root position: Am.',
      );
    });

    test('every tertian chord on every root names its own type', () {
      for (final root in roots) {
        for (final type in ChordType.values.where((t) => t.isTertian)) {
          final Chord c;
          try {
            c = Chord(root, type);
          } on SpellingOutOfRangeException {
            continue;
          }
          expect(explainChordQuality(c), endsWith('${type.name}.'));
          for (var i = 1; i < c.tones.length; i++) {
            expect(
              explainChordTone(c, i),
              endsWith('so it is ${c.tones[i].displayName}.'),
            );
          }
        }
      }
    });
  });

  group('build a chord (keys, checked by sound)', () {
    // D major: D F♯ A.
    final q = BuildChordQuestion(_dMajor);

    test('any octave, order and doubling counts', () {
      expect(q.check({midi('D4'), midi('F#4'), midi('A4')}).correct, isTrue);
      expect(
        q.check({midi('A3'), midi('D4'), midi('F#4'), midi('D5')}).correct,
        isTrue,
      );
      // G♭ is the same key as F♯: keys have no spelling.
      expect(q.check({midi('D4'), midi('Gb4'), midi('A4')}).correct, isTrue);
    });

    test('the feedback spells the chord and lists missing and extra keys', () {
      final f = q.check({midi('D4'), midi('F4'), midi('A4')});
      expect(f.correct, isFalse);
      expect(f.message, contains('D is D F♯ A.'));
      expect(f.message, contains('Missing: F♯.'));
      expect(f.message, contains('Not in the chord: F.'));
    });

    test('nothing selected', () {
      expect(q.check(const {}).correct, isFalse);
    });

    test('a black key is named both ways', () {
      final f = q.check({midi('D4'), midi('F#4'), midi('A4'), midi('Bb4')});
      expect(f.message, contains('Not in the chord: A♯/B♭.'));
    });
  });

  group('spell a chord tone', () {
    test('an enharmonic answer is "right key, wrong name"', () {
      final q = SpellChordToneQuestion(_eMajor, 1, [
        Note.parse('G#4'),
        Note.parse('Ab4'),
        Note.parse('G4'),
      ]);
      expect(q.prompt, 'What is the third of the E major triad (E)?');
      expect(q.choose(0).correct, isTrue);
      expect(
        q.choose(1).message,
        startsWith(
          'A♭ is the right key but the wrong '
          'name.',
        ),
      );
      expect(q.choose(2).message, startsWith('Not G.'));
    });

    test('generated options are distinct with one right answer (50 seeds)', () {
      const g = SpellChordToneExercise(
        rootNames: ['D4', 'E4', 'Bb4', 'Eb4'],
        typeIds: ['major', 'minor', 'diminished', 'augmented'],
        firstMidi: 60,
        lastMidi: 84,
      );
      for (var seed = 0; seed < 50; seed++) {
        for (final q
            in g.generate(Random(seed)).cast<SpellChordToneQuestion>()) {
          expect(q.options.toSet(), hasLength(q.options.length));
          expect(
            q.options.where((o) => o == q.answer.displayName),
            hasLength(1),
          );
          expect(q.index, greaterThan(0));
        }
      }
    });
  });

  group('quality, inversion and ear questions', () {
    test('name the quality', () {
      final q = NameChordQualityQuestion(
        chord('B4', ChordType.diminished),
        ChordType.triads,
      );
      expect(q.prompt, contains('B D F'));
      expect(q.harmonic, isTrue);
      expect(q.choose(2).correct, isTrue);
      expect(q.choose(1).message, startsWith('Not a minor triad.'));
    });

    test('name the inversion from the bass', () {
      final q = NameInversionQuestion(
        chord('G4', ChordType.major, inversion: 2),
      );
      expect(q.options, [
        'root position',
        'first inversion',
        'second inversion',
      ]);
      expect(q.markedKeys, {midi('D5'), midi('G5'), midi('B5')});
      expect(q.choose(2).correct, isTrue);
      expect(q.choose(0).message, contains('D, the fifth of G'));
    });

    test('inversions are spread over the exercise', () {
      const g = NameInversionExercise(
        rootNames: ['C4'],
        firstMidi: 60,
        lastMidi: 84,
      );
      final qs = g.generate(Random(3)).cast<NameInversionQuestion>();
      expect({for (final q in qs) q.chord.inversion}, {0, 1, 2});
    });

    test('hear: keyboard hidden, played together, hint names the 3rd', () {
      final q = HearChordQuestion(chord('A3', ChordType.minor), [
        ChordType.major,
        ChordType.minor,
      ]);
      expect(q.showKeyboard, isFalse);
      expect(q.harmonic, isTrue);
      expect(q.sound, [midi('A3'), midi('C4'), midi('E4')]);
      expect(q.choose(1).correct, isTrue);
      expect(q.choose(0).message, contains('minor third (3 semitones)'));
    });
  });

  group('melody rules', () {
    const stays = StaysInChord('F4', 'major');
    const every = UsesEveryChordTone('F4', 'major');

    test('only chord tones, any octave', () {
      expect(stays.problemWith([midi('F3'), midi('A4'), midi('C6')]), isNull);
      expect(
        stays.problemWith([midi('F4'), midi('G4')]),
        'G is not in F. Its notes are F A C.',
      );
    });

    test('every chord tone at least once', () {
      expect(every.problemWith([midi('F4'), midi('A4'), midi('C5')]), isNull);
      expect(
        every.problemWith([midi('F4'), midi('F5')]),
        'It does not use A or C yet.',
      );
    });
  });
}

final Chord _dMajor = Chord(Note.parse('D4'), ChordType.major);
final Chord _eMajor = Chord(Note.parse('E4'), ChordType.major);
