import 'package:music_theory/music_theory.dart';

import '../exercises/melody_rule.dart';
import '../exercises/quiz.dart';
import '../exercises/scale_exercises.dart';
import '../model/lesson.dart';
import '../model/lesson_block.dart';
import 'references.dart';

const int _c4 = 60, _c6 = 84;

/// Lesson 4: the major scale's step pattern and spelling, and a first look at
/// natural minor. Harmonic and melodic minor are in lesson 8.
const Lesson scalesMajorMinor = Lesson(
  id: 'scales.major-minor',
  title: 'Scales: major and minor',
  summary:
      'Build a major scale on any note with the pattern W W H W W W H, spell '
      'it with every letter once, and hear how natural minor differs.',
  objectives: [
    'Build a major scale from its pattern of whole and half steps.',
    'Spell a major scale using each letter name once.',
    'Tell major from natural minor by ear.',
  ],
  sections: [
    LessonSection(
      kind: SectionKind.learn,
      title: 'The major scale',
      blocks: [
        TextBlock(
          'A scale is a set of notes in order, going up from a starting note '
          'called the tonic to the same letter an octave higher. The major '
          'scale is the most common scale in Western music.\n\n'
          'What makes a scale major is its pattern of whole steps (W) and '
          'half steps (H) between neighbouring notes.',
        ),
        ScaleDemoBlock(
          caption: 'C major uses only the white keys. Tap it to hear it.',
          scales: [ScaleRef('C4', 'major')],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'On the white keys from C to C, the half steps fall between E and F '
          '(the 3rd and 4th notes) and between B and C (the 7th and 8th). '
          'Every other step is a whole step. That gives the major scale '
          'pattern:\n\n'
          'W W H W W W H',
        ),
        TextBlock(
          'Start on any other note and follow the same pattern, and you get '
          'another major scale. Now some black keys are needed.\n\n'
          'A major scale uses every letter name once, in order. In G major '
          'the 7th note is F♯, not G♭: after G A B C D E, the letter F is '
          'still missing, so the note one half step below G is called F♯.',
        ),
        ScaleDemoBlock(
          caption:
              'G major has one sharp (F♯), D major has two (F♯ and C♯), and F '
              'major has one flat (B♭).',
          scales: [
            ScaleRef('G4', 'major'),
            ScaleRef('D4', 'major'),
            ScaleRef('F4', 'major'),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'F major needs B♭ rather than A♯: its 3rd note is already A, so the '
          '4th note must use the letter B.',
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.experiment,
      title: 'Major and natural minor',
      blocks: [
        TextBlock(
          'Change the pattern and the scale changes character. The natural '
          'minor scale follows W H W W H W W.\n\n'
          'Compare C major with C minor: they share their first, second, '
          'fourth and fifth notes, but minor has a lower 3rd, 6th and 7th. '
          'The 3rd is a minor 3rd above the tonic instead of a major 3rd.',
        ),
        ScaleDemoBlock(
          caption: 'Same tonic, different pattern. Listen to the 3rd note.',
          scales: [ScaleRef('C4', 'major'), ScaleRef('C4', 'natural_minor')],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'Minor is often described as sounding darker or sadder than major. '
          'That is a common impression, not a rule: plenty of lively music is '
          'in minor.\n\n'
          'A natural minor uses only white keys: the same notes as C major, '
          'starting on A. Scales that share their notes like this are called '
          'relative: A minor is the relative minor of C major.\n\n'
          'Minor has two other common forms, harmonic and melodic minor. '
          'The lesson "Minor keys" covers them.',
        ),
        ScaleDemoBlock(
          caption: 'C major and its relative minor, A minor.',
          scales: [ScaleRef('C4', 'major'), ScaleRef('A4', 'natural_minor')],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.practice,
      title: 'Play, spell and hear scales',
      blocks: [
        KeyboardTaskBlock(
          instruction: 'Play every note of G major, from G4 up to G5.',
          targets: {67, 69, 71, 72, 74, 76, 78, 79},
          firstMidi: _c4,
          lastMidi: _c6,
          successMessage:
              'That is G major: G A B C D E F♯ G. The only black key is F♯.',
        ),
        ExerciseBlock(
          id: 'spell-scale-note',
          title: 'Spell the scale note',
          generator: SpellScaleNoteExercise(
            tonicNames: ['G4', 'D4', 'A4', 'F4', 'Bb4', 'Eb4'],
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'find-scale-note',
          title: 'Find the scale note',
          generator: FindScaleNoteExercise(
            tonicNames: ['C4', 'D4', 'F4', 'G4'],
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'hear-major-minor',
          title: 'Major or minor?',
          generator: HearScaleExercise(),
        ),
        QuizBlock(
          title: 'Check your understanding',
          questions: [
            QuizQuestion(
              prompt: 'What is the step pattern of a major scale?',
              options: [
                'W W H W W W H',
                'W H W W H W W',
                'W W W H W W H',
                'H W W W H W W',
              ],
              correctIndex: 0,
              explanation:
                  'Major: W W H W W W H. The half steps come between the 3rd '
                  'and 4th notes and between the 7th and 8th.',
            ),
            QuizQuestion(
              prompt: 'In D major, what is the 3rd note called?',
              options: ['F♯', 'G♭', 'F', 'G'],
              correctIndex: 0,
              explanation:
                  'Counting letters D–E–F gives F, and a major scale’s 3rd is '
                  '4 semitones above the tonic, so it is F♯. G♭ is the same '
                  'key, but it would use the letter G twice.',
            ),
            QuizQuestion(
              prompt: 'Why is the 4th note of F major B♭ and not A♯?',
              options: [
                'Each letter is used once, and A is already the 3rd note',
                'Flats always sound lower than sharps',
                'A♯ is not a real note',
                'Scales starting on F only use flats by chance',
              ],
              correctIndex: 0,
              explanation:
                  'F G A B♭ C D E: every letter appears once. Calling the 4th '
                  'note A♯ would use A twice and skip B.',
            ),
            QuizQuestion(
              prompt: 'Which minor scale uses the same notes as C major?',
              options: ['A minor', 'C minor', 'E minor', 'G minor'],
              correctIndex: 0,
              explanation:
                  'A natural minor (A B C D E F G) uses only white keys, like '
                  'C major. It is C major’s relative minor.',
            ),
          ],
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.apply,
      title: 'A melody in G major',
      blocks: [
        TextBlock(
          'A melody "in G major" uses the notes of the G major scale, and '
          'often starts and ends on the tonic, G. Ending on the tonic tends to '
          'sound finished.',
        ),
        CompositionBlock(
          instruction:
              'Compose a melody in G major that starts and ends on G and '
              'uses F♯ at least once. Then press Check.',
          rules: [
            LengthBetween(5, 8),
            StaysInScale('G4', 'major'),
            StartsOn(NoteLetter.g),
            EndsOn(NoteLetter.g),
            IncludesNote('F#'),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
          successMessage:
              'Your melody stays in G major. Play it back: does ending on G '
              'sound like home?',
        ),
      ],
    ),
  ],
  references: fundamentalsReferences,
);
