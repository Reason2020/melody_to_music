import 'package:music_theory/music_theory.dart';

import '../exercises/interval_exercises.dart';
import '../exercises/melody_rule.dart';
import '../exercises/quiz.dart';
import '../model/lesson.dart';
import '../model/lesson_block.dart';
import 'references.dart';

const int _c4 = 60, _c5 = 72, _c6 = 84;

/// Lesson 3: interval number and quality, by eye and by ear.
const Lesson intervalsBasics = Lesson(
  id: 'intervals.basics',
  title: 'Intervals: measuring distance',
  summary:
      'Name the distance between two notes: count letters for the number, '
      'count semitones for the quality.',
  objectives: [
    'Find an interval’s number by counting letter names.',
    'Find its quality (major, minor or perfect) by counting semitones.',
    'Recognise some intervals by ear.',
  ],
  sections: [
    LessonSection(
      kind: SectionKind.learn,
      title: 'Number and quality',
      blocks: [
        TextBlock(
          'An interval is the distance between two notes. Played one after '
          'the other, it is a melodic interval; played together, a harmonic '
          'interval.\n\n'
          'Every interval has a number and a quality, like "major 3rd".',
        ),
        TextBlock(
          'The number comes from counting letter names, including both '
          'notes. C up to E is C–D–E: three letters, so it is a 3rd. C up to '
          'G is C–D–E–F–G: a 5th. The same letter is a unison; the same letter '
          'eight letters higher is an octave.',
        ),
        IntervalDemoBlock(
          caption:
              'The intervals from C up to each white key. Tap one to hear it '
              'and see it.',
          root: 'C4',
          intervalNames: ['M2', 'M3', 'P4', 'P5', 'M6', 'M7', 'P8'],
          firstMidi: _c4,
          lastMidi: _c5,
        ),
        TextBlock(
          'The quality comes from counting semitones. 2nds, 3rds, 6ths and '
          '7ths are major or minor: a minor interval is one semitone smaller '
          'than the major one. Unisons, 4ths, 5ths and octaves are called '
          'perfect.\n\n'
          'From C up to each white key, every interval is major or perfect: a '
          'handy reference to compare others with.',
        ),
        IntervalDemoBlock(
          caption:
              'Major and minor side by side. Each minor interval is one '
              'semitone smaller.',
          root: 'C4',
          intervalNames: ['M2', 'm2', 'M3', 'm3', 'M6', 'm6', 'M7', 'm7'],
          firstMidi: _c4,
          lastMidi: _c5,
        ),
        IntervalTableBlock(
          title: 'Sizes in semitones',
          intervalNames: [
            'P1',
            'm2',
            'M2',
            'm3',
            'M3',
            'P4',
            'A4',
            'd5',
            'P5',
            'm6',
            'M6',
            'm7',
            'M7',
            'P8',
          ],
        ),
        TextBlock(
          'Six semitones is called a tritone. Spelled as a 4th (C–F♯) it is an '
          'augmented 4th; spelled as a 5th (C–G♭) it is a diminished 5th. Same '
          'keys, different names: the letters decide the number. That is why '
          'this app always spells notes carefully.',
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.experiment,
      title: 'Same distance, any starting note',
      blocks: [
        TextBlock(
          'An interval keeps its size wherever it starts. From D, a major 3rd '
          'still has 4 semitones, so it lands on F♯, a black key. Its name '
          'is F♯, not G♭, because a 3rd above D must use the letter F '
          '(D–E–F).',
        ),
        IntervalDemoBlock(
          caption: 'Intervals from D. Compare them with the ones from C.',
          root: 'D4',
          intervalNames: ['m3', 'M3', 'P4', 'P5', 'P8'],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.practice,
      title: 'Name, build and hear intervals',
      blocks: [
        ExerciseBlock(
          id: 'name-interval',
          title: 'Name the interval',
          generator: NameIntervalExercise(
            intervalNames: ['M2', 'm3', 'M3', 'P4', 'P5', 'M6', 'P8'],
            rootNames: ['C4', 'D4', 'E4', 'F4', 'G4'],
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'build-interval',
          title: 'Build the interval',
          generator: BuildIntervalExercise(
            intervalNames: ['m3', 'M3', 'P4', 'P5', 'P8'],
            rootNames: ['C4', 'D4', 'F4', 'G4'],
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'hear-interval',
          title: 'Hear the interval',
          generator: HearIntervalExercise(
            intervalNames: ['M2', 'M3', 'P5', 'P8'],
          ),
        ),
        QuizBlock(
          title: 'Check your understanding',
          questions: [
            QuizQuestion(
              prompt: 'C up to A: what is the interval’s number?',
              options: ['5th', '6th', '7th', '9th'],
              correctIndex: 1,
              explanation: 'C–D–E–F–G–A spans six letter names: a 6th.',
            ),
            QuizQuestion(
              prompt: 'A minor 3rd is…',
              options: [
                'one semitone smaller than a major 3rd',
                'one semitone larger than a major 3rd',
                'the same as a perfect 3rd',
                'always 4 semitones',
              ],
              correctIndex: 0,
              explanation:
                  'Minor is one semitone smaller than major: a major 3rd is 4 '
                  'semitones, a minor 3rd is 3.',
            ),
            QuizQuestion(
              prompt: 'Which intervals are called perfect?',
              options: [
                'Unisons, 4ths, 5ths and octaves',
                '2nds and 7ths',
                '3rds and 6ths',
                'All intervals',
              ],
              correctIndex: 0,
              explanation:
                  'Unisons, 4ths, 5ths and octaves are perfect; 2nds, 3rds, '
                  '6ths and 7ths are major or minor.',
            ),
            QuizQuestion(
              prompt:
                  'C–F♯ and C–G♭ use the same keys. Why are their names '
                  'different?',
              options: [
                'The letters differ: F♯ makes a 4th, G♭ makes a 5th',
                'One of the names is a mistake',
                'G♭ is higher than F♯',
                'They sound different',
              ],
              correctIndex: 0,
              explanation:
                  'C–D–E–F is four letters (an augmented 4th); C–D–E–F–G is '
                  'five (a diminished 5th). Same sound, different spelling.',
            ),
          ],
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.apply,
      title: 'Steps and leaps',
      blocks: [
        TextBlock(
          'Leaps (intervals bigger than a step) make a melody more striking; '
          'steps make it smoother. Many melodies mix both. A common habit in '
          'many styles is to follow a big leap with a step back the other '
          'way.',
        ),
        CompositionBlock(
          instruction:
              'Compose a melody on the white keys that starts and ends on C, '
              'with at least one perfect 5th and one 3rd. Then press Check.',
          rules: [
            LengthBetween(5, 8),
            WhiteKeysOnly(),
            StartsOn(NoteLetter.c),
            EndsOn(NoteLetter.c),
            IncludesLeap({7}, 'perfect 5th'),
            IncludesLeap({3, 4}, '3rd (major or minor)'),
          ],
          firstMidi: _c4,
          lastMidi: _c5,
          successMessage:
              'Your melody mixes steps and leaps. Play it back and '
              'listen for where the leaps are.',
        ),
      ],
    ),
  ],
  references: fundamentalsReferences,
);
