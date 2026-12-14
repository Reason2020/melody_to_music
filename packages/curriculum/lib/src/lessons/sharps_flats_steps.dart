import '../exercises/accidental_exercises.dart';
import '../exercises/melody_rule.dart';
import '../exercises/quiz.dart';
import '../model/lesson.dart';
import '../model/lesson_block.dart';
import 'references.dart';

const int _c3 = 48, _c4 = 60, _c5 = 72;

/// Lesson 2: half steps, whole steps, sharps, flats, enharmonic names.
const Lesson sharpsFlatsSteps = Lesson(
  id: 'fundamentals.sharps-flats-steps',
  title: 'Sharps, flats, half and whole steps',
  summary:
      'The smallest distance in music, and how the black keys get their '
      'names.',
  objectives: [
    'Find half steps and whole steps on the keyboard.',
    'Name black keys with sharps and flats, and explain why each has two '
        'names.',
    'Remember that E–F and B–C are half steps.',
  ],
  sections: [
    LessonSection(
      kind: SectionKind.learn,
      title: 'The smallest step',
      blocks: [
        TextBlock(
          'A half step (also called a semitone) is the distance from one key '
          'to the very next key, black or white. It is the smallest distance '
          'on the piano.\n\n'
          'Two half steps make a whole step (also called a whole tone).',
        ),
        TextBlock(
          'Most neighbouring white keys have a black key between them, so '
          'they are a whole step apart. E–F and B–C have no black key between '
          'them: they are only a half step apart.',
        ),
        KeyboardDemoBlock(
          caption:
              'E–F and B–C, the two white-key half steps, are marked. Play '
              'each pair and compare with C–D, a whole step.',
          firstMidi: _c4,
          lastMidi: _c5,
          highlighted: {64, 65, 71, 72},
        ),
        TextBlock(
          'A sharp (♯) raises a note by a half step. A flat (♭) lowers a note '
          'by a half step.\n\n'
          'So the black key between C and D is C♯ (C raised) and also D♭ '
          '(D lowered). Two names for the same key are called enharmonic '
          'equivalents. Which name is right depends on the music around it; '
          'you will see why when we build scales.',
        ),
        KeyboardDemoBlock(
          caption: 'This black key is both C♯ and D♭.',
          firstMidi: _c4,
          lastMidi: _c5,
          highlighted: {61},
        ),
        TextBlock(
          'Sharps and flats can even land on white keys: E♯ is the same key '
          'as F, and C♭ is the same key as B. They are rare, but they follow '
          'the same rule.',
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.experiment,
      title: 'Sharps and flats on the keyboard',
      blocks: [
        KeyboardTaskBlock(
          instruction:
              'Play every F♯: find F, then go one half step up (to the right).',
          targets: {54, 66},
          firstMidi: _c3,
          lastMidi: _c5,
          successMessage:
              'Both F♯s found. F♯ is the first black key of the '
              'group of three.',
        ),
        KeyboardTaskBlock(
          instruction: 'Play every B♭: find B, then go one half step down (to the left).',
          targets: {58, 70},
          firstMidi: _c3,
          lastMidi: _c5,
          successMessage: 'Both B♭s found. B♭ is the same key as A♯.',
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.practice,
      title: 'Find sharps, flats and steps',
      blocks: [
        ExerciseBlock(
          id: 'find-note',
          title: 'Find the note',
          generator: FindNoteExercise(
            noteNames: ['C#', 'Db', 'F#', 'Gb', 'Bb', 'A#', 'Eb', 'G#'],
            firstMidi: _c4,
            lastMidi: _c5,
          ),
        ),
        ExerciseBlock(
          id: 'step-size',
          title: 'Half or whole?',
          generator: StepSizeExercise(firstMidi: _c4, lastMidi: _c5),
        ),
        QuizBlock(
          title: 'Check your understanding',
          questions: [
            QuizQuestion(
              prompt: 'What does a sharp (♯) do?',
              options: [
                'Raises a note by a half step',
                'Lowers a note by a half step',
                'Raises a note by a whole step',
                'Makes a note louder',
              ],
              correctIndex: 0,
              explanation:
                  'A sharp raises by a half step; a flat lowers by a half '
                  'step.',
            ),
            QuizQuestion(
              prompt: 'The black key between F and G is called…',
              options: ['F♯ only', 'G♭ only', 'F♯ or G♭', 'F♭'],
              correctIndex: 2,
              explanation:
                  'It is F raised (F♯) and G lowered (G♭): one key, two '
                  'enharmonic names.',
            ),
            QuizQuestion(
              prompt: 'How many half steps make a whole step?',
              options: ['1', '2', '3', '12'],
              correctIndex: 1,
              explanation: 'Two half steps make one whole step.',
            ),
            QuizQuestion(
              prompt: 'Which of these is a half step?',
              options: ['C to D', 'E to F', 'F to G', 'A to B'],
              correctIndex: 1,
              explanation:
                  'E–F has no black key between, so it is a half step. The '
                  'others skip a black key: whole steps.',
            ),
          ],
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.apply,
      title: 'A stepwise melody',
      blocks: [
        TextBlock(
          'Melodies that move by steps are called conjunct. Moving by steps is '
          'very common in melodies, partly because it is easy to sing.',
        ),
        CompositionBlock(
          instruction:
              'Compose a melody that moves only by half and whole steps and '
              'uses at least one black key. Then press Check.',
          rules: [LengthBetween(5, 8), StepsOnly(), IncludesBlackKey()],
          firstMidi: _c4,
          lastMidi: _c5,
          successMessage: 'A smooth, stepwise melody. Try singing it back.',
        ),
      ],
    ),
  ],
  references: fundamentalsReferences,
);
