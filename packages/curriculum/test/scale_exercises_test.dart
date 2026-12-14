import 'dart:math';

import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

Scale major(String tonic) => Scale(Note.parse(tonic), ScaleType.major);

void main() {
  group('teaching text', () {
    test('step labels', () {
      expect(stepPattern(major('E4')), 'W W H W W W H');
      expect(
        stepPattern(Scale(Note.parse('A4'), ScaleType.harmonicMinor)),
        'W H W W H W+H H',
      );
    });

    test('explains a degree by letters, then interval', () {
      expect(
        explainScaleDegree(major('D4'), 3),
        'The 3rd note of D major uses the 3rd letter from D (D–E–F). In a '
        'major scale the 3rd note is a major third (4 semitones) above the '
        'tonic, so it is F♯.',
      );
      expect(explainScaleDegree(major('D4'), 8), contains('D'));
    });
  });

  group('SpellScaleNoteQuestion', () {
    test('only the theory spelling is right; the enharmonic gets a hint', () {
      final d = major('D4');
      final choices = [
        for (final n in ['F#4', 'Gb4', 'F4', 'G4']) Note.parse(n),
      ];
      final q = SpellScaleNoteQuestion(d, 3, choices);
      expect(q.choose(0).correct, isTrue);
      final gFlat = q.choose(1);
      expect(gFlat.correct, isFalse);
      expect(
        gFlat.message,
        startsWith('G♭ is the right key but the wrong name'),
      );
      expect(q.choose(2).message, startsWith('Not F.'));
    });

    test('choices are distinct, include the answer, and have at most one '
        'accidental (seeds 0–199)', () {
      for (var seed = 0; seed < 200; seed++) {
        final r = Random(seed);
        for (final answer in ['F#4', 'Bb4', 'E4', 'C#5', 'Eb4']) {
          final a = Note.parse(answer);
          final choices = spellingChoices(a, r);
          final names = choices.map((c) => c.displayName).toList();
          expect(names.toSet(), hasLength(names.length));
          expect(names, contains(a.displayName));
          expect(choices.length, inInclusiveRange(3, 4));
          for (final c in choices) {
            expect(c.accidental.alteration.abs(), lessThanOrEqualTo(1));
          }
        }
      }
    });

    test('prefers degrees with accidentals', () {
      const g = SpellScaleNoteExercise(
        tonicNames: ['D4'],
        count: 20,
        firstMidi: 60,
        lastMidi: 84,
      );
      for (final q in g.generate(Random(3)).cast<SpellScaleNoteQuestion>()) {
        expect(q.answer.accidental, Accidental.sharp);
      }
    });
  });

  group('FindScaleNoteQuestion', () {
    test('right pitch is correct and named; wrong key shows the count', () {
      final q = FindScaleNoteQuestion(major('D4'), 4);
      expect(q.target.toString(), 'G4');
      expect(q.check(67).correct, isTrue);
      final wrong = q.check(66);
      expect(wrong.correct, isFalse);
      expect(wrong.message, contains('W W H: D E F♯ G'));
    });
  });

  group('HearScaleQuestion', () {
    test('plays one octave up, hides the keyboard, explains the 3rd', () {
      final q = HearScaleQuestion(
        Scale(Note.parse('C4'), ScaleType.naturalMinor),
        [ScaleType.major, ScaleType.naturalMinor],
      );
      expect(q.sound, [60, 62, 63, 65, 67, 68, 70, 72]);
      expect(q.showKeyboard, isFalse);
      expect(q.options, ['major', 'natural minor']);
      expect(q.choose(1).correct, isTrue);
      expect(q.choose(0).message, contains('minor third (3 semitones)'));
    });

    test('asks about both types equally often', () {
      final qs = const HearScaleExercise().generate(Random(1));
      final types = qs.cast<HearScaleQuestion>().map((q) => q.scale.type);
      expect(types.where((t) => t == ScaleType.major), hasLength(3));
    });
  });

  group('melody rules', () {
    const inG = StaysInScale('G4', 'major');
    const fSharp = IncludesNote('F#');

    test('StaysInScale checks by sound and lists the notes', () {
      expect(inG.problemWith([67, 66, 67]), isNull);
      expect(
        inG.problemWith([67, 65]),
        'F is not in G major. Its notes are G A B C D E F♯.',
      );
    });

    test('IncludesNote matches any octave and any spelling', () {
      expect(fSharp.problemWith([67, 78]), isNull);
      expect(fSharp.problemWith([67, 69]), 'Include F♯ at least once.');
      expect(fSharp.description, 'Include at least one F♯.');
    });
  });
}
