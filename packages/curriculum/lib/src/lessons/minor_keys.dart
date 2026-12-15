import 'package:music_theory/music_theory.dart';

import '../exercises/melody_rule.dart';
import '../exercises/progression_exercises.dart';
import '../exercises/quiz.dart';
import '../exercises/scale_exercises.dart';
import '../model/lesson.dart';
import '../model/lesson_block.dart';
import 'references.dart';

const int _c3 = 48, _c4 = 60, _c6 = 84;

const KeyRef _aMinor = KeyRef('A3', 'minor');

/// Lesson 8: the three forms of the minor scale, why V is major in minor, and
/// progressions and cadences in minor keys.
const Lesson minorKeys = Lesson(
  id: 'harmony.minor-keys',
  title: 'Minor keys',
  summary:
      'Meet harmonic and melodic minor, find out why the V chord in minor is '
      'usually major, and play progressions and cadences in minor keys.',
  objectives: [
    'Build the natural, harmonic and melodic minor scales.',
    'Explain why the 7th note is raised in minor keys.',
    'Name the usual triads of a minor key with Roman numerals.',
    'Recognise cadences in minor by ear.',
  ],
  sections: [
    LessonSection(
      kind: SectionKind.learn,
      title: 'Three forms of minor',
      blocks: [
        TextBlock(
          'The natural minor scale has a whole step between its 7th note and '
          'the tonic: in A minor, G to A. A major scale has only a half step '
          'there, and that half step is what makes the 7th pull so strongly to '
          'the tonic (the leading tone).\n\n'
          'To get the same pull in minor, musicians often raise the 7th by a '
          'half step. Natural minor with a raised 7th is called harmonic '
          'minor, because it is the form used most for building chords.',
        ),
        ScaleDemoBlock(
          caption: 'The same scale with G, then with G♯. Listen to the end.',
          scales: [
            ScaleRef('A3', 'natural_minor'),
            ScaleRef('A3', 'harmonic_minor'),
          ],
          firstMidi: _c3,
          lastMidi: _c6,
        ),
        TextBlock(
          'Raising the 7th leaves a wide gap below it: F to G♯ is 3 semitones, '
          'an augmented 2nd. It has a striking sound, but it can be awkward to '
          'sing.\n\n'
          'Melodic minor smooths it out. Going up, the 6th is raised as well: '
          'E F♯ G♯ A. Coming down there is no need to lead up to the tonic, so '
          'it goes back to natural minor: A G F E. (Jazz musicians often use '
          'the rising form in both directions and just call it melodic minor.)',
        ),
        ScaleDemoBlock(
          caption: 'Melodic minor, up and then down.',
          scales: [
            ScaleRef('A3', 'melodic_minor'),
            ScaleRef('C4', 'melodic_minor'),
          ],
          firstMidi: _c3,
          lastMidi: _c6,
        ),
        TextBlock(
          'These are not three different keys. A piece in A minor can use all '
          'of them, moving between F and F♯ or G and G♯ as the melody and '
          'chords need. The key signature is always that of natural minor; the '
          'raised notes are written in as they come.',
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.experiment,
      title: 'Chords and cadences in minor',
      blocks: [
        TextBlock(
          'Most chords of a minor key come from natural minor: i, ii°, III, iv '
          'and VI. The two dominant chords usually take the raised 7th, so '
          'that they contain the leading tone:\n\n'
          'i  ii°  III  iv  V  VI  vii°\n\n'
          'In A minor, V is E major (E G♯ B), not E minor, and vii° is G♯ B D.',
        ),
        DiatonicChordsBlock(
          caption: 'The usual triads of A minor.',
          key: _aMinor,
          firstMidi: _c3,
          lastMidi: _c6,
        ),
        DiatonicChordsBlock(
          caption: 'The same pattern in C minor. V is G major, with B natural.',
          key: KeyRef('C4', 'minor'),
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'The natural 7th is used too. VII (G major in A minor) is common in '
          'folk, pop and rock, often on the way down: i–VII–VI–V has a bass '
          'line that walks down A G F E, then the leading tone in V turns it '
          'back to i.',
        ),
        ProgressionDemoBlock(
          caption: 'Common progressions in A minor.',
          progressions: [
            ProgressionRef(_aMinor, 'i iv V i'),
            ProgressionRef(_aMinor, 'i VI III VII'),
            ProgressionRef(_aMinor, 'i VII VI V'),
            ProgressionRef(_aMinor, 'i ii° V7 i'),
          ],
          firstMidi: _c3,
          lastMidi: _c6,
        ),
        TextBlock(
          'The four cadences work as they do in major, with the minor '
          'numerals: V–i is authentic, stopping on V is a half cadence, iv–i '
          'is plagal, and V–VI is deceptive.',
        ),
        ProgressionDemoBlock(
          caption: 'The four cadences in A minor.',
          progressions: [
            ProgressionRef(_aMinor, 'i iv V i', label: 'Authentic'),
            ProgressionRef(_aMinor, 'i VI iv V', label: 'Half'),
            ProgressionRef(_aMinor, 'i V iv i', label: 'Plagal'),
            ProgressionRef(_aMinor, 'i iv V VI', label: 'Deceptive'),
          ],
          firstMidi: _c3,
          lastMidi: _c6,
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.practice,
      title: 'Spell, name and hear minor',
      blocks: [
        KeyboardTaskBlock(
          instruction: 'Play every note of A harmonic minor, from A4 up to A5.',
          targets: {69, 71, 72, 74, 76, 77, 80, 81},
          firstMidi: _c4,
          lastMidi: _c6,
          successMessage:
              'That is A harmonic minor: A B C D E F G♯ A. Feel the wide step '
              'from F to G♯.',
        ),
        ExerciseBlock(
          id: 'spell-harmonic-minor',
          title: 'Spell the scale note',
          generator: SpellScaleNoteExercise(
            tonicNames: ['A4', 'E4', 'D4', 'G4', 'C4', 'B4'],
            typeId: 'harmonic_minor',
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'hear-minor-form',
          title: 'Natural or harmonic?',
          generator: HearScaleExercise(
            typeIds: ['natural_minor', 'harmonic_minor'],
            tonicNames: ['A3', 'B3', 'C4', 'D4', 'E4', 'G3'],
          ),
        ),
        ExerciseBlock(
          id: 'name-minor-numeral',
          title: 'Which numeral?',
          generator: NameNumeralExercise(
            tonics: ['A3', 'D4', 'E4', 'C4'],
            mode: 'minor',
            count: 7,
            firstMidi: _c3,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'build-minor-numeral',
          title: 'Build the chord',
          generator: BuildNumeralExercise(
            tonics: ['A3', 'D4', 'E4'],
            mode: 'minor',
            numerals: ['i', 'iv', 'V', 'VI', 'III'],
            firstMidi: _c3,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'hear-minor-cadence',
          title: 'Which cadence?',
          generator: HearCadenceExercise(
            tonics: ['A3', 'C4', 'D4', 'E4', 'G3'],
            mode: 'minor',
            phrases: HearCadenceExercise.minorPhrases,
            count: 8,
          ),
        ),
        QuizBlock(
          title: 'Check your understanding',
          questions: [
            QuizQuestion(
              prompt: 'How does harmonic minor differ from natural minor?',
              options: [
                'Its 3rd is raised',
                'Its 7th is raised',
                'Its 6th is lowered',
                'It has no half steps',
              ],
              correctIndex: 1,
              explanation:
                  'Harmonic minor raises the 7th by a half step (G to G♯ in A '
                  'minor), which makes a leading tone.',
            ),
            QuizQuestion(
              prompt: 'Why does melodic minor also raise the 6th going up?',
              options: [
                'To make the scale major',
                'To match the key signature',
                'To avoid the wide step between the 6th and the raised 7th',
                'Because the 6th is the tonic',
              ],
              correctIndex: 2,
              explanation:
                  'F to G♯ is an augmented 2nd (3 semitones). With F♯ the step '
                  'is a whole step, which is easier to sing.',
            ),
            QuizQuestion(
              prompt: 'What is V in D minor?',
              options: [
                'A (A C♯ E)',
                'Am (A C E)',
                'G (G B D)',
                'A♭ (A♭ C E♭)',
              ],
              correctIndex: 0,
              explanation:
                  'A is the 5th note of D minor. The raised 7th, C♯, makes the '
                  'chord major and gives it the leading tone.',
            ),
            QuizQuestion(
              prompt:
                  'In A minor, which chord makes a deceptive cadence after V?',
              options: ['Am', 'Dm', 'G', 'F'],
              correctIndex: 3,
              explanation:
                  'V goes to VI instead of i. In A minor VI is F major.',
            ),
          ],
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.apply,
      title: 'A melody in A minor',
      blocks: [
        TextBlock(
          'When the V chord arrives, its G♯ is a strong choice for the melody: '
          'it leans into the A that follows.',
        ),
        CompositionBlock(
          instruction:
              'Compose a melody over i–VI–iv–V–i in A minor: one note per '
              'chord, each a note of its chord. Use G♯ and end on A. Press '
              'Check, then Play to hear it with the chords.',
          rules: [
            FitsProgression('A3', 'minor', 'i VI iv V i'),
            IncludesNote('G#'),
            EndsOn(NoteLetter.a),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
          successMessage:
              'Your melody fits the progression. Listen to G♯ rising to A over '
              'the authentic cadence, V → i.',
          backing: ProgressionRef(_aMinor, 'i VI iv V i'),
        ),
      ],
    ),
  ],
  references: minorReferences,
);
