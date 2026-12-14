import 'package:music_theory/music_theory.dart';

import '../exercises/exercise.dart';
import '../exercises/melody_rule.dart';
import '../exercises/quiz.dart';
import '../model/lesson.dart';
import '../model/lesson_block.dart';

// MIDI numbers used below (scientific pitch notation, C4 = 60).
const int _c3 = 48, _f3 = 53, _c4 = 60, _f4 = 65, _c5 = 72;

/// Lesson 1: the musical alphabet and finding notes on the keyboard.
const Lesson keyboardAndAlphabet = Lesson(
  id: 'fundamentals.keyboard-alphabet',
  title: 'The keyboard and the musical alphabet',
  summary:
      'Seven letter names, a repeating pattern of black keys, and how to find '
      'any white key.',
  objectives: [
    'Say the seven letters of the musical alphabet in order.',
    'Find any white key using the groups of two and three black keys.',
    'Explain that the letter names repeat every octave.',
  ],
  sections: [
    LessonSection(
      kind: SectionKind.learn,
      title: 'Seven letters, one pattern',
      blocks: [
        TextBlock(
          'Music uses just seven letter names: A B C D E F G. After G, the '
          'alphabet starts again at A.\n\n'
          'Each white key on a piano has one of these letters. The black keys '
          'have names too; you will meet them in the next lesson.',
        ),
        TextBlock(
          'The black keys come in groups of two and three. Those groups are '
          'your map. Every C is the white key just to the left of a group of '
          'two black keys.',
        ),
        KeyboardDemoBlock(
          caption:
              'All the Cs are marked. Each one sits just left of two black '
              'keys. Try playing them.',
          firstMidi: _c3,
          lastMidi: _c5,
          highlighted: {_c3, _c4, _c5},
        ),
        ListenBlock(
          caption: 'Listen to the white keys from C up to the next C.',
          notes: [60, 62, 64, 65, 67, 69, 71, 72],
          firstMidi: _c4,
          lastMidi: _c5,
        ),
        TextBlock(
          'From one C to the next C is an octave. The two Cs sound like '
          'the same note, one higher than the other, and they share a name. '
          'The whole keyboard is this pattern again and again: higher to the '
          'right, lower to the left.\n\n'
          'Middle C is called C4. The number tells you which octave a note is '
          'in. (Some apps and keyboards call middle C "C3"; this app uses the '
          'more common C4.)',
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.experiment,
      title: 'Find them yourself',
      blocks: [
        KeyboardTaskBlock(
          instruction:
              'Find and play every C on this keyboard. Look for the groups of '
              'two black keys.',
          targets: {_c3, _c4, _c5},
          firstMidi: _c3,
          lastMidi: _c5,
          successMessage:
              'You found all three Cs. Notice they all sound like '
              'the same note in different octaves.',
        ),
        KeyboardTaskBlock(
          instruction:
              'Now play every F: the white key just left of each group of '
              'three black keys.',
          targets: {_f3, _f4},
          firstMidi: _c3,
          lastMidi: _c5,
          successMessage:
              'Both Fs found. Two black keys point to C, three '
              'point to F.',
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.practice,
      title: 'Find and name notes',
      blocks: [
        ExerciseBlock(
          id: 'find-white-key',
          title: 'Find the key',
          generator: FindWhiteKeyExercise(firstMidi: _c4, lastMidi: _c5),
        ),
        ExerciseBlock(
          id: 'name-white-key',
          title: 'Name the key',
          generator: NameWhiteKeyExercise(firstMidi: _c4, lastMidi: _c5),
        ),
        QuizBlock(
          title: 'Check your understanding',
          questions: [
            QuizQuestion(
              prompt:
                  'How many different letter names does the musical '
                  'alphabet use?',
              options: ['5', '7', '12', '26'],
              correctIndex: 1,
              explanation: 'Seven: A B C D E F G. Then the names repeat.',
            ),
            QuizQuestion(
              prompt: 'Which letter comes after G?',
              options: ['H', 'A', 'C', 'G again'],
              correctIndex: 1,
              explanation: 'After G the musical alphabet starts again at A.',
            ),
            QuizQuestion(
              prompt: 'How do you find C on a piano?',
              options: [
                'Just left of a group of two black keys',
                'Just left of a group of three black keys',
                'Between the two black keys of a group of two',
                'C is a black key',
              ],
              correctIndex: 0,
              explanation:
                  'C is just left of the two black keys. Just left '
                  'of three black keys is F, and between the two is D.',
            ),
            QuizQuestion(
              prompt: 'Which two white keys have no black key between them?',
              options: ['C and D', 'E and F', 'F and G', 'A and B'],
              correctIndex: 1,
              explanation:
                  'E–F and B–C are the only neighbouring white keys '
                  'with no black key between them.',
            ),
          ],
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.apply,
      title: 'Your first melody',
      blocks: [
        TextBlock(
          'Now use the alphabet to make music. Melodies often begin and end '
          'on the same note: here, ending on C will tend to sound like '
          'arriving home. Later lessons explain why (the "tonic").',
        ),
        CompositionBlock(
          instruction:
              'Compose a short melody on the white keys. Play the notes in '
              'order, then press Check.',
          rules: [
            LengthBetween(4, 8),
            WhiteKeysOnly(),
            StartsOn(NoteLetter.c),
            EndsOn(NoteLetter.c),
          ],
          firstMidi: _c4,
          lastMidi: _c5,
          successMessage:
              'That is your first melody. Listen to it, then try '
              'another: change the middle notes and hear the difference.',
        ),
      ],
    ),
  ],
  references: [
    Reference(
      title: 'Open Music Theory (Gotham et al.): Fundamentals',
      url: 'https://viva.pressbooks.pub/openmusictheory/',
    ),
    Reference(
      title: 'musictheory.net: Lessons',
      url: 'https://www.musictheory.net/lessons',
    ),
  ],
);
