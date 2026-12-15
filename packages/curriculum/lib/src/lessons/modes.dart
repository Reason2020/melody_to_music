import 'package:music_theory/music_theory.dart';

import '../exercises/melody_rule.dart';
import '../exercises/mode_exercises.dart';
import '../exercises/quiz.dart';
import '../exercises/scale_exercises.dart';
import '../model/lesson.dart';
import '../model/lesson_block.dart';
import 'references.dart';

const int _c3 = 48, _c4 = 60, _c6 = 84;

/// Lesson 10: the seven diatonic modes, first as white-key scales, then
/// compared with major and natural minor on the same tonic.
const Lesson modesLesson = Lesson(
  id: 'scales.modes',
  title: 'Modes',
  summary:
      'Start the white keys on a different note and the mood changes. Meet the '
      'seven modes and the one or two notes that give each its colour.',
  objectives: [
    'Name the seven modes on the white keys.',
    'Describe each mode as major or minor with a changed note.',
    'Recognise Dorian, Phrygian, Lydian and Mixolydian by ear.',
    'Compose a melody that brings out a mode.',
  ],
  sections: [
    LessonSection(
      kind: SectionKind.learn,
      title: 'Same keys, new home',
      blocks: [
        TextBlock(
          'Play the white keys from C to C and you get C major. Play the same '
          'white keys from D to D, treating D as home, and you get a different '
          'scale, because the half steps fall in different places. These '
          'scales are the modes:\n\n'
          'C Ionian, D Dorian, E Phrygian, F Lydian, G Mixolydian, A Aeolian, '
          'B Locrian.\n\n'
          'You know two already: Ionian is the major scale and Aeolian is '
          'natural minor.',
        ),
        ScaleDemoBlock(
          caption: 'The seven modes on the white keys.',
          scales: [
            ScaleRef('C4', 'ionian'),
            ScaleRef('D4', 'dorian'),
            ScaleRef('E4', 'phrygian'),
            ScaleRef('F4', 'lydian'),
            ScaleRef('G4', 'mixolydian'),
            ScaleRef('A4', 'aeolian'),
            ScaleRef('B4', 'locrian'),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'Like any scale, a mode can start on any note. D Dorian is all white '
          'keys; C Dorian has the same pattern of steps and needs E♭ and B♭.',
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.experiment,
      title: 'The colour of each mode',
      blocks: [
        TextBlock(
          'It is easier to hear a mode by comparing it with the major or minor '
          'scale on the same note. Three modes have a major 3rd:\n\n'
          'Ionian: the major scale.\n'
          'Lydian: major with a raised 4th. Often described as bright or '
          'floating.\n'
          'Mixolydian: major with a lowered 7th. Common in blues, rock and '
          'folk music.',
        ),
        ScaleDemoBlock(
          caption: 'On C: listen for F♯ in Lydian and B♭ in Mixolydian.',
          scales: [
            ScaleRef('C4', 'major'),
            ScaleRef('C4', 'lydian'),
            ScaleRef('C4', 'mixolydian'),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'The others have a minor 3rd:\n\n'
          'Aeolian: natural minor.\n'
          'Dorian: minor with a raised 6th. Common in folk music and jazz.\n'
          'Phrygian: minor with a lowered 2nd, a half step above the tonic. '
          'Often linked with flamenco.\n'
          'Locrian: minor with a lowered 2nd and 5th. Its tonic triad is '
          'diminished, so it hardly feels like home, and it is rarely used for '
          'whole pieces.',
        ),
        ScaleDemoBlock(
          caption:
              'On C: listen for A in Dorian, D♭ in Phrygian, and D♭ and G♭ in '
              'Locrian.',
          scales: [
            ScaleRef('C4', 'natural_minor'),
            ScaleRef('C4', 'dorian'),
            ScaleRef('C4', 'phrygian'),
            ScaleRef('C4', 'locrian'),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'From brightest to darkest the modes line up so that each one lowers '
          'a single note of the one before:\n\n'
          'Lydian, Ionian, Mixolydian, Dorian, Aeolian, Phrygian, Locrian.\n\n'
          'Words like bright and dark are impressions, not rules. Tempo, '
          'rhythm and harmony matter at least as much.',
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.practice,
      title: 'Name and hear modes',
      blocks: [
        KeyboardTaskBlock(
          instruction: 'Play every note of G Mixolydian, from G4 up to G5.',
          targets: {67, 69, 71, 72, 74, 76, 77, 79},
          firstMidi: _c4,
          lastMidi: _c6,
          successMessage:
              'That is G Mixolydian: G A B C D E F G. It is G major with F '
              'instead of F♯.',
        ),
        ExerciseBlock(
          id: 'white-key-mode',
          title: 'Which mode?',
          generator: WhiteKeyModeExercise(firstMidi: _c4, lastMidi: _c6),
        ),
        ExerciseBlock(
          id: 'mode-colour',
          title: 'What is different?',
          generator: ModeColourExercise(
            tonicNames: ['C4', 'D4', 'G4', 'A4'],
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'hear-mode',
          title: 'Hear the mode',
          generator: HearScaleExercise(
            typeIds: ['lydian', 'mixolydian', 'dorian', 'phrygian'],
            count: 8,
            tonicNames: ['C4', 'D4', 'E4', 'G3', 'A3'],
          ),
        ),
        QuizBlock(
          title: 'Check your understanding',
          questions: [
            QuizQuestion(
              prompt: 'Which mode is the same as natural minor?',
              options: ['Dorian', 'Phrygian', 'Aeolian', 'Locrian'],
              correctIndex: 2,
              explanation:
                  'Aeolian: the white keys from A to A, the same notes as A '
                  'natural minor.',
            ),
            QuizQuestion(
              prompt: 'Which note makes D Dorian different from D minor?',
              options: [
                'B instead of B♭',
                'F♯ instead of F',
                'E♭ instead of E',
              ],
              correctIndex: 0,
              explanation:
                  'D natural minor has B♭. Dorian raises the 6th to B.',
            ),
            QuizQuestion(
              prompt: 'C D E F♯ G A B is which mode?',
              options: ['C Ionian', 'C Mixolydian', 'C Dorian', 'C Lydian'],
              correctIndex: 3,
              explanation:
                  'It is C major with a raised 4th, F♯ instead of F: Lydian.',
            ),
            QuizQuestion(
              prompt:
                  'C major and D Dorian use the same notes. What makes them '
                  'different?',
              options: [
                'Dorian is always slower',
                'Which note feels like home',
                'Dorian leaves out one note',
                'Nothing',
              ],
              correctIndex: 1,
              explanation:
                  'The notes are the same, but the tonic is D instead of C, so '
                  'the half steps fall on other degrees.',
            ),
          ],
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.apply,
      title: 'A melody in D Dorian',
      blocks: [
        TextBlock(
          'To make a mode clear, do two things: come back to its tonic often, '
          'and use the note that gives it its colour. Without them the ear '
          'drifts to the major or minor scale it knows.',
        ),
        CompositionBlock(
          instruction:
              'Compose a melody in D Dorian that starts and ends on D and uses '
              'its colour note, B. Then press Check.',
          rules: [
            LengthBetween(5, 8),
            StaysInScale('D4', 'dorian'),
            StartsOn(NoteLetter.d),
            EndsOn(NoteLetter.d),
            IncludesNote('B'),
          ],
          firstMidi: _c3,
          lastMidi: _c6,
          successMessage:
              'Your melody is in D Dorian. Play it back: does D sound like '
              'home, and can you hear the brighter 6th?',
        ),
      ],
    ),
  ],
  references: modeReferences,
);
