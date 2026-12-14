// Musical claims in lessons 2 and 3, checked against the theory engine.
import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

List<LessonBlock> blocksOf(Lesson l) => [
  for (final s in l.sections) ...s.blocks,
];

void main() {
  group('lesson 2', () {
    final blocks = blocksOf(sharpsFlatsSteps);

    test('the marked white-key pairs are half steps', () {
      final demo = blocks.whereType<KeyboardDemoBlock>().first;
      expect(demo.highlighted, {64, 65, 71, 72});
      expect(Note.parse('E4').semitonesTo(Note.parse('F4')), 1);
      expect(Note.parse('B4').semitonesTo(Note.parse('C5')), 1);
    });

    test('the marked black key is both C♯ and D♭', () {
      final demo = blocks.whereType<KeyboardDemoBlock>().last;
      expect(demo.highlighted.single, Note.parse('C#4').midi);
      expect(demo.highlighted.single, Note.parse('Db4').midi);
    });

    test('E♯ = F and C♭ = B, as the lesson says', () {
      expect(Note.parse('E#4').isEnharmonicWith(Note.parse('F4')), isTrue);
      expect(Note.parse('Cb5').isEnharmonicWith(Note.parse('B4')), isTrue);
    });

    test('tasks target every F♯ and every B♭ shown', () {
      final tasks = blocks.whereType<KeyboardTaskBlock>().toList();
      Set<int> every(String name, KeyboardTaskBlock t) => {
        for (var m = t.firstMidi; m <= t.lastMidi; m++)
          if (PitchClass(m) == Note.parse('${name}4').pitchClass) m,
      };
      expect(tasks[0].targets, every('F#', tasks[0]));
      expect(tasks[1].targets, every('Bb', tasks[1]));
      expect(Note.parse('Bb4').isEnharmonicWith(Note.parse('A#4')), isTrue);
    });

    test('quiz: F♯ and G♭ are one key; E–F is the half step', () {
      expect(Note.parse('F#4').isEnharmonicWith(Note.parse('Gb4')), isTrue);
      final quiz = blocks.whereType<QuizBlock>().single.questions;
      expect(quiz[3].options[quiz[3].correctIndex], 'E to F');
      for (final pair in ['C D', 'F G', 'A B']) {
        final [a, b] = pair.split(' ');
        expect(Note.parse('${a}4').semitonesTo(Note.parse('${b}4')), 2);
      }
    });
  });

  group('lesson 3', () {
    final blocks = blocksOf(intervalsBasics);

    test('from C up to each white key, every interval is major or perfect', () {
      final c4 = Note.parse('C4');
      for (final m in [62, 64, 65, 67, 69, 71, 72]) {
        final kind = Interval.between(c4, Note.fromMidi(m)).quality.kind;
        expect(kind, anyOf(QualityKind.major, QualityKind.perfect));
      }
      final first = blocks.whereType<IntervalDemoBlock>().first;
      expect(first.intervalNames, ['M2', 'M3', 'P4', 'P5', 'M6', 'M7', 'P8']);
    });

    test('a major 3rd above D is F♯, not G♭', () {
      expect(Note.parse('D4').transpose(Interval.majorThird).toString(), 'F#4');
    });

    test('tritone spellings: C–F♯ is A4, C–G♭ is d5, both 6 semitones', () {
      final a4 = Interval.between(Note.parse('C4'), Note.parse('F#4'));
      final d5 = Interval.between(Note.parse('C4'), Note.parse('Gb4'));
      expect([a4.name, d5.name], ['A4', 'd5']);
      expect([a4.semitones, d5.semitones], [6, 6]);
    });

    test('quiz answers agree with the engine', () {
      final quiz = blocks.whereType<QuizBlock>().single.questions;
      final cToA = Interval.between(Note.parse('C4'), Note.parse('A4'));
      expect(quiz[0].options[quiz[0].correctIndex], '${cToA.number}th');
      expect(Interval.majorThird.semitones - Interval.minorThird.semitones, 1);
      expect(Interval.minorThird.semitones, 3);
    });
  });
}
