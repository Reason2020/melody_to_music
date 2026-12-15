import 'package:music_theory/music_theory.dart';

import '../exercises/key_exercises.dart';
import '../exercises/melody_rule.dart';
import '../exercises/quiz.dart';
import '../model/lesson.dart';
import '../model/lesson_block.dart';
import 'references.dart';

const int _c4 = 60, _c6 = 84;

/// Lesson 7: key signatures, the order of sharps and flats, the circle of
/// fifths and relative keys.
const Lesson keySignatures = Lesson(
  id: 'harmony.key-signatures',
  title: 'Key signatures',
  summary:
      'See how the major keys line up in perfect 5ths, each one sharp or flat '
      'away from the next, and find the relative minor of any of them.',
  objectives: [
    'Explain what a key signature says.',
    'Give the sharps and flats in their standard order.',
    'Use the circle of fifths to find the signature of a major key.',
    'Find the relative minor of a major key.',
  ],
  sections: [
    LessonSection(
      kind: SectionKind.learn,
      title: 'One signature for a whole piece',
      blocks: [
        TextBlock(
          'A piece in D major uses F♯ and C♯ nearly all the time. Instead of '
          'writing a sharp in front of every F and C, written music puts them '
          'once at the start of each line: the key signature. It means "every '
          'F is F♯ and every C is C♯, in every octave, unless marked '
          'otherwise".\n\n'
          'A key signature is simply the list of sharps or flats in the '
          'scale.',
        ),
        ScaleDemoBlock(
          caption:
              'C major has no sharps or flats. G major has one sharp, D major '
              'two, A major three.',
          scales: [
            ScaleRef('C4', 'major'),
            ScaleRef('G4', 'major'),
            ScaleRef('D4', 'major'),
            ScaleRef('A4', 'major'),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'Look at the tonics: C, G, D, A. Each is a perfect 5th above the one '
          'before, and each step adds one sharp and keeps the earlier ones. So '
          'the sharps always come in the same order:\n\n'
          'F♯  C♯  G♯  D♯  A♯  E♯  B♯\n\n'
          'The newest sharp is always the 7th note of the scale, a half step '
          'below the tonic.',
        ),
        TextBlock(
          'Go the other way, down a perfect 5th from C, and flats appear one '
          'at a time: F major has B♭, B♭ major has B♭ and E♭. The order of '
          'flats is the order of sharps backwards:\n\n'
          'B♭  E♭  A♭  D♭  G♭  C♭  F♭\n\n'
          'With two or more flats, the second-to-last one names the key: B♭ E♭ '
          'A♭ is E♭ major.',
        ),
        ScaleDemoBlock(
          caption: 'F major has one flat, B♭ major two, E♭ major three.',
          scales: [
            ScaleRef('F4', 'major'),
            ScaleRef('Bb4', 'major'),
            ScaleRef('Eb4', 'major'),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.experiment,
      title: 'The circle of fifths',
      blocks: [
        TextBlock(
          'Keep going up in 5ths and after twelve steps you reach the key you '
          'started on (by sound). Drawn as a circle, this is the circle of '
          'fifths: clockwise adds a sharp, anticlockwise adds a flat.\n\n'
          'At the bottom the two sides meet. F♯ major (6 sharps) and G♭ major '
          '(6 flats) are the same keys on the piano with different names.',
        ),
        CircleOfFifthsBlock(
          caption:
              'Tap a key to hear its scale and see its signature. The smaller '
              'name is its relative minor.',
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'Neighbours on the circle share six of their seven notes, so moving '
          'between them sounds smooth. C major and G major differ only in F '
          'and F♯.\n\n'
          'The neighbours are also old friends: for C major they are F and G, '
          'the roots of its IV and V chords.',
        ),
        TextBlock(
          'Every signature also belongs to one minor key, the relative minor. '
          'It starts on the 6th note of the major scale (or a minor 3rd below '
          'the tonic) and uses the same notes: C major and A minor, G major '
          'and E minor.\n\n'
          'Do not confuse it with the parallel minor, which starts on the same '
          'note but has a different signature: C minor has three flats.',
        ),
        ScaleDemoBlock(
          caption: 'G major, its relative minor and its parallel minor.',
          scales: [
            ScaleRef('G4', 'major'),
            ScaleRef('E4', 'natural_minor'),
            ScaleRef('G4', 'natural_minor'),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.practice,
      title: 'Read signatures',
      blocks: [
        KeyboardTaskBlock(
          instruction:
              'The signature has F♯ and C♯. Play that major scale, from D4 up '
              'to D5.',
          targets: {62, 64, 66, 67, 69, 71, 73, 74},
          firstMidi: _c4,
          lastMidi: _c6,
          successMessage: 'That is D major: D E F♯ G A B C♯ D.',
        ),
        ExerciseBlock(
          id: 'signature-size',
          title: 'How many sharps or flats?',
          generator: SignatureSizeExercise(),
        ),
        ExerciseBlock(
          id: 'key-from-signature',
          title: 'Which major key?',
          generator: KeyFromSignatureExercise(),
        ),
        ExerciseBlock(
          id: 'relative-minor',
          title: 'Find the relative minor',
          generator: RelativeMinorExercise(),
        ),
        QuizBlock(
          title: 'Check your understanding',
          questions: [
            QuizQuestion(
              prompt: 'Which sharp comes first in every sharp key signature?',
              options: ['C♯', 'F♯', 'G♯', 'B♯'],
              correctIndex: 1,
              explanation:
                  'The order is F♯ C♯ G♯ D♯ A♯ E♯ B♯. A signature with one '
                  'sharp has F♯: G major.',
            ),
            QuizQuestion(
              prompt: 'A signature is B♭ E♭ A♭ D♭. Which major key is it?',
              options: ['D♭ major', 'E♭ major', 'A♭ major', 'B♭ major'],
              correctIndex: 2,
              explanation:
                  'The second-to-last flat names the key: A♭ major has four '
                  'flats.',
            ),
            QuizQuestion(
              prompt:
                  'What happens one step clockwise on the circle of fifths?',
              options: [
                'The tonic goes up a perfect 5th and the key gains a sharp (or '
                    'loses a flat)',
                'The tonic goes up a half step',
                'Major changes to minor',
                'The key gains a flat',
              ],
              correctIndex: 0,
              explanation:
                  'From C to G adds F♯. From F to C removes B♭. Either way one '
                  'note moves up a half step.',
            ),
            QuizQuestion(
              prompt: 'Which minor key has the same signature as F major?',
              options: ['F minor', 'A minor', 'C minor', 'D minor'],
              correctIndex: 3,
              explanation:
                  'D is the 6th note of F major, so D minor is its relative '
                  'minor: both have one flat, B♭. F minor is the parallel '
                  'minor, with four flats.',
            ),
          ],
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.apply,
      title: 'A melody in two sharps',
      blocks: [
        TextBlock(
          'Think in the key, not in single keys: with two sharps in mind, '
          'every F and every C you want is a black key.',
        ),
        CompositionBlock(
          instruction:
              'Compose a melody in D major that starts and ends on D and uses '
              'both sharps of the signature. Then press Check.',
          rules: [
            LengthBetween(5, 8),
            StaysInScale('D4', 'major'),
            StartsOn(NoteLetter.d),
            EndsOn(NoteLetter.d),
            IncludesNote('F#'),
            IncludesNote('C#'),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
          successMessage:
              'Your melody is in D major and uses its whole key signature. '
              'Play it back and listen for C♯ leaning up to D.',
        ),
      ],
    ),
  ],
  references: keyReferences,
);
