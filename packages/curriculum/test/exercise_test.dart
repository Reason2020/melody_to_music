import 'dart:math';

import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

void main() {
  group('FindKeyQuestion', () {
    const findD = FindKeyQuestion(NoteLetter.d);

    test('any octave of the right letter is correct', () {
      expect(findD.check(62).correct, isTrue);
      expect(findD.check(50).correct, isTrue);
    });

    test('a wrong white key names it and gives the landmark', () {
      final f = findD.check(64);
      expect(f.correct, isFalse);
      expect(f.message, contains('That was E.'));
      expect(f.message, contains(landmarkFor(NoteLetter.d)));
    });

    test('a black key is explained with both of its names', () {
      final f = findD.check(61);
      expect(f.correct, isFalse);
      expect(f.message, contains('C♯ / D♭'));
    });

    test('prompts use the right article', () {
      expect(const FindKeyQuestion(NoteLetter.a).prompt, 'Play an A.');
      expect(const FindKeyQuestion(NoteLetter.f).prompt, 'Play an F.');
      expect(const FindKeyQuestion(NoteLetter.b).prompt, 'Play a B.');
    });
  });

  group('NameKeyQuestion', () {
    test('checks the letter of the marked key', () {
      const q = NameKeyQuestion(65);
      expect(q.answer, NoteLetter.f);
      expect(q.check(NoteLetter.f).correct, isTrue);
      expect(q.check(NoteLetter.e).message, contains('this key is F'));
    });
  });

  group('generators', () {
    const find = FindWhiteKeyExercise(firstMidi: 60, lastMidi: 72);
    const name = NameWhiteKeyExercise(firstMidi: 60, lastMidi: 72);

    test('ask about every letter exactly once', () {
      final letters = find
          .generate(Random(3))
          .cast<FindKeyQuestion>()
          .map((q) => q.letter);
      expect(letters.toSet(), NoteLetter.values.toSet());
      expect(letters, hasLength(7));
    });

    test('are reproducible for a seed and vary between seeds', () {
      List<int> keys(int seed) => name
          .generate(Random(seed))
          .cast<NameKeyQuestion>()
          .map((q) => q.midi)
          .toList();
      expect(keys(7), keys(7));
      expect(
        {for (var s = 0; s < 10; s++) keys(s).join(',')}.length,
        greaterThan(1),
      );
    });

    test('marked keys are white keys in range', () {
      for (var seed = 0; seed < 50; seed++) {
        for (final q in name.generate(Random(seed)).cast<NameKeyQuestion>()) {
          expect(q.midi, inInclusiveRange(60, 72));
          expect(PitchClass(q.midi).isBlackKey, isFalse);
        }
      }
    });
  });

  group('melody rules', () {
    const rules = [
      LengthBetween(4, 8),
      WhiteKeysOnly(),
      StartsOn(NoteLetter.c),
      EndsOn(NoteLetter.c),
    ];

    test('a valid melody has no problems', () {
      expect(problemsWith([60, 64, 67, 72], rules), isEmpty);
    });

    test('each broken rule is reported with an explanation', () {
      expect(problemsWith([60, 62], rules), [
        'Add 2 more notes (at least 4).',
        'It ends on D; end on C.',
      ]);
      expect(problemsWith([62, 61, 64, 65], rules), [
        'It uses a black key (C♯). Use only white keys.',
        'It starts on D; start on C.',
        'It ends on F; end on C.',
      ]);
      expect(problemsWith(List.filled(9, 60), rules), [
        'That is 9 notes; use at most 8.',
      ]);
    });

    test('a black key spelled as a C does not count as C', () {
      // MIDI 61 is C♯/D♭, not C.
      expect(const StartsOn(NoteLetter.c).problemWith([61]), isNotNull);
    });
  });
}
