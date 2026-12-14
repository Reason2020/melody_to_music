import 'dart:math';

import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

void main() {
  group('explainInterval', () {
    String explain(String a, String b) =>
        explainInterval(Note.parse(a), Note.parse(b));

    test('minor 3rd: letters for the number, semitones for the quality', () {
      expect(
        explain('C4', 'Eb4'),
        'C–D–E spans 3 letter names, so it is a 3rd. It is 3 semitones; a '
        'major 3rd has 4, and one fewer makes it minor. So: C up to E♭ is a '
        'minor third.',
      );
    });

    test('perfect, augmented and diminished', () {
      expect(
        explain('C4', 'G4'),
        contains('It is 7 semitones: a perfect 5th.'),
      );
      expect(explain('C4', 'F#4'), contains('one more makes it augmented'));
      expect(explain('C4', 'F#4'), endsWith('augmented fourth.'));
      expect(explain('C4', 'Gb4'), contains('so this one is diminished'));
      expect(explain('C4', 'Gb4'), endsWith('diminished fifth.'));
    });

    test('unison and octave', () {
      expect(explain('C4', 'C4'), startsWith('Both notes use the letter C'));
      expect(explain('C4', 'C5'), contains('8 letter names'));
    });

    test('agrees with the engine for every root and simple interval', () {
      for (final letter in NoteLetter.values) {
        for (final acc in [
          Accidental.flat,
          Accidental.natural,
          Accidental.sharp,
        ]) {
          final root = Note(letter, acc, 4);
          for (final interval in intervalsWithinOctave) {
            final Note top;
            try {
              top = root.transpose(interval);
            } on SpellingOutOfRangeException {
              continue;
            }
            final text = explainInterval(root, top);
            expect(text, contains('${interval.semitones} semitone'));
            expect(text, endsWith('${interval.fullName}.'));
          }
        }
      }
    });
  });

  test('intervalsWithinOctave runs from 0 to 12 semitones', () {
    expect(intervalsWithinOctave.map((i) => i.semitones), [
      0,
      1,
      2,
      3,
      4,
      5,
      6,
      6,
      7,
      8,
      9,
      10,
      11,
      12,
    ]);
  });

  group('BuildIntervalQuestion', () {
    test('a major 3rd above D is F♯ (spelled by letter)', () {
      final q = BuildIntervalQuestion(Note.parse('D4'), Interval.majorThird);
      expect(q.target.toString(), 'F#4');
      expect(q.check(66).correct, isTrue);
      final wrong = q.check(65);
      expect(wrong.correct, isFalse);
      expect(wrong.message, contains('3 semitones above D'));
      expect(wrong.message, contains('major third is 4 semitones'));
      expect(q.check(60).message, contains('not above D'));
    });
  });

  group('HearIntervalQuestion', () {
    test('plays the right two notes and explains a wrong guess by size', () {
      const q = HearIntervalQuestion(
        lowerMidi: 60,
        interval: Interval.perfectFifth,
        choices: [Interval.majorThird, Interval.perfectFifth],
      );
      expect(q.sound, [60, 67]);
      expect(q.showKeyboard, isFalse);
      expect(q.choose(1).correct, isTrue);
      expect(q.choose(0).message, contains('narrower'));
    });

    test('generator asks each interval equally often', () {
      const g = HearIntervalExercise(intervalNames: ['M2', 'M3', 'P5', 'P8']);
      final asked = g
          .generate(Random(4))
          .cast<HearIntervalQuestion>()
          .map((q) => q.interval.name)
          .toList();
      for (final n in ['M2', 'M3', 'P5', 'P8']) {
        expect(asked.where((a) => a == n), hasLength(2));
      }
    });
  });

  group('NameIntervalQuestion', () {
    test('marks and plays both notes; one option is right', () {
      final q = NameIntervalQuestion(Note.parse('E4'), Interval.minorThird, [
        Interval.majorThird,
        Interval.minorThird,
        Interval.perfectFourth,
      ]);
      expect(q.upper.toString(), 'G4');
      expect(q.markedKeys, {64, 67});
      expect(q.choose(1).correct, isTrue);
      expect(q.choose(0).message, startsWith('Not a major third.'));
    });
  });

  group('accidental exercises', () {
    test('D♭ is found on the C♯ key, with the other name explained', () {
      final q = FindNoteQuestion(Note.parse('Db4'));
      final f = q.check(61);
      expect(f.correct, isTrue);
      expect(f.message, contains('same key as C♯'));
      expect(q.check(62).message, contains('one half step below'));
      expect(
        FindNoteQuestion(Note.parse('F#4')).check(65).message,
        contains('one half step above'),
      );
    });

    test(
      'step-size questions: equal half and whole steps, E–F and B–C included',
      () {
        const g = StepSizeExercise(firstMidi: 60, lastMidi: 72);
        for (var seed = 0; seed < 20; seed++) {
          final qs = g.generate(Random(seed)).cast<StepSizeQuestion>().toList();
          expect(qs.where((q) => q.semitones == 1), hasLength(4));
          expect(qs.where((q) => q.semitones == 2), hasLength(4));
          final pairs = qs.map((q) => {q.from, q.to}).toList();
          expect(pairs, contains(equals({64, 65})));
          expect(pairs, contains(equals({71, 72})));
        }
      },
    );

    test('a half step is called a half step', () {
      expect(const StepSizeQuestion(64, 65).choose(0).correct, isTrue);
      expect(const StepSizeQuestion(60, 62).choose(1).correct, isTrue);
      expect(
        const StepSizeQuestion(60, 62).choose(0).message,
        contains('exactly one key between them'),
      );
    });
  });

  group('new melody rules', () {
    test('StepsOnly', () {
      expect(const StepsOnly().problemWith([60, 62, 61, 63]), isNull);
      expect(const StepsOnly().problemWith([60, 64]), contains('a leap'));
      expect(const StepsOnly().problemWith([60, 60]), contains('repeated'));
    });

    test('IncludesBlackKey', () {
      expect(const IncludesBlackKey().problemWith([60, 61]), isNull);
      expect(const IncludesBlackKey().problemWith([60, 62]), isNotNull);
    });

    test('IncludesLeap counts moves up or down', () {
      const fifth = IncludesLeap({7}, 'perfect 5th');
      expect(fifth.problemWith([67, 60]), isNull);
      expect(fifth.problemWith([60, 64]), isNotNull);
    });

    test('on white keys, 3/4/7 semitones are always m3/M3/P5', () {
      final whites = [
        for (var m = 48; m <= 84; m++)
          if (!PitchClass(m).isBlackKey) m,
      ];
      for (final a in whites) {
        for (final b in whites.where((b) => b > a)) {
          final name = Interval.between(
            Note.fromMidi(a),
            Note.fromMidi(b),
          ).name;
          switch (b - a) {
            case 3:
              expect(name, 'm3');
            case 4:
              expect(name, 'M3');
            case 7:
              expect(name, 'P5');
          }
        }
      }
    });
  });
}
