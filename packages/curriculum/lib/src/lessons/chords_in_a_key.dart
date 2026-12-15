import 'package:music_theory/music_theory.dart';

import '../exercises/melody_rule.dart';
import '../exercises/progression_exercises.dart';
import '../exercises/quiz.dart';
import '../model/lesson.dart';
import '../model/lesson_block.dart';
import 'references.dart';

const int _c3 = 48, _c4 = 60, _c6 = 84;

const KeyRef _cMajor = KeyRef('C4', 'major');

/// Lesson 6: the triads of a major key, Roman numerals, harmonic function
/// (as tendencies), common progressions and the four cadences. Minor keys are
/// previewed; applied chords are in Playground → Progressions.
const Lesson chordsInAKey = Lesson(
  id: 'harmony.chords-in-a-key',
  title: 'Chords in a key',
  summary:
      'Build a triad on every note of a major scale, name it with a Roman '
      'numeral, and hear how progressions and cadences move between them.',
  objectives: [
    'Build the seven triads of a major key and name them with Roman numerals.',
    'Explain tonic, predominant and dominant function as tendencies.',
    'Play common progressions such as I–IV–V–I and I–V–vi–IV in any key.',
    'Recognise authentic, half, plagal and deceptive cadences by ear.',
  ],
  sections: [
    LessonSection(
      kind: SectionKind.learn,
      title: 'Triads on every degree',
      blocks: [
        TextBlock(
          'Build a triad on each note of the C major scale using only notes of '
          'the scale (the white keys): C E G, D F A, E G B, and so on up to '
          'B D F. These seven chords are the chords of the key, also called '
          'diatonic chords.\n\n'
          'They are not all the same kind. Because the scale mixes whole and '
          'half steps, some of the thirds are major and some are minor.',
        ),
        DiatonicChordsBlock(
          caption:
              'The seven triads of C major. Tap one to hear it and see its '
              'notes.',
          key: _cMajor,
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'Musicians name these chords with Roman numerals: the numeral is the '
          'scale degree of the root (I for the chord on the 1st degree, V for '
          'the 5th). Upper case means a major triad, lower case a minor triad, '
          'and a small ° marks the diminished triad:\n\n'
          'I  ii  iii  IV  V  vi  vii°\n\n'
          'In C major that is C, Dm, Em, F, G, Am and B°. The pattern major, '
          'minor, minor, major, major, minor, diminished is the same in every '
          'major key, because every major scale has the same steps.',
        ),
        DiatonicChordsBlock(
          caption:
              'G major has the same pattern: I is G, ii is Am, and vii° is '
              'F♯°, with the F♯ of the scale.',
          key: KeyRef('G4', 'major'),
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'A numeral names a chord by its job in the key, not by its letter. '
          'I–IV–V is C–F–G in C major and G–C–D in G major: the same '
          'progression, moved to another key.',
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.experiment,
      title: 'Progressions and cadences',
      blocks: [
        TextBlock(
          'In much Western music the chords of a key tend to play three roles '
          '(functions):\n\n'
          'Tonic (T): I, home. vi and iii share two notes with I and can stand '
          'in for it.\n'
          'Predominant (PD): IV and ii lead away from home, towards the '
          'dominant.\n'
          'Dominant (D): V and vii° contain the leading tone (B in C major), '
          'a half step below the tonic. It pulls up to the tonic, so these '
          'chords want to move to I.\n\n'
          'A common path is T → PD → D → T, as in I–IV–V–I. These are '
          'tendencies, not rules: songs move in many other ways too.',
        ),
        ProgressionDemoBlock(
          caption:
              'Common progressions in C major. Tap one to hear it; watch the '
              'function of each chord.',
          progressions: [
            ProgressionRef(_cMajor, 'I IV V I'),
            ProgressionRef(_cMajor, 'I vi IV V'),
            ProgressionRef(_cMajor, 'I V vi IV'),
            ProgressionRef(_cMajor, 'ii7 V7 I'),
          ],
          firstMidi: _c3,
          lastMidi: _c6,
        ),
        TextBlock(
          'Adding a 7th to V gives V7 (G B D F in C major), the dominant '
          'seventh chord. Its 7th, F, falls to E, and the leading tone, B, '
          'rises to C, so V7 pulls to I even more strongly than V. ii7–V7–I is '
          'the basic progression of jazz.',
        ),
        TextBlock(
          'A cadence is the way a phrase ends, like punctuation:\n\n'
          'Authentic cadence: V → I. It sounds finished, like a full stop.\n'
          'Half cadence: the phrase stops on V. It sounds open, like a '
          'question.\n'
          'Plagal cadence: IV → I, the "amen" at the end of hymns.\n'
          'Deceptive cadence: V → vi. The ear expects I and gets vi instead.\n\n'
          'An authentic cadence is called perfect when both chords are in root '
          'position and the melody ends on the tonic; otherwise it is '
          'imperfect.',
        ),
        ProgressionDemoBlock(
          caption:
              'The four cadences in C major. Listen to the last two chords.',
          progressions: [
            ProgressionRef(_cMajor, 'I IV V I', label: 'Authentic'),
            ProgressionRef(_cMajor, 'I vi ii V', label: 'Half'),
            ProgressionRef(_cMajor, 'I V IV I', label: 'Plagal'),
            ProgressionRef(_cMajor, 'I IV V vi', label: 'Deceptive'),
          ],
          firstMidi: _c3,
          lastMidi: _c6,
        ),
        TextBlock(
          'Minor keys work the same way, with lower-case numerals for the '
          'minor chords: i, iv. Their V is usually major: the harmonic minor '
          'raises the 7th degree (G♯ in A minor) to give a leading tone, so V '
          'is E G♯ B and vii° is G♯ B D. Minor keys get a lesson of their own; '
          'you can try them, and chords borrowed from other keys, in '
          'Playground → Progressions.',
        ),
        DiatonicChordsBlock(
          caption:
              'The triads of A minor, with V and vii° from the harmonic minor.',
          key: KeyRef('A3', 'minor'),
          firstMidi: _c3,
          lastMidi: _c6,
        ),
        ProgressionDemoBlock(
          caption: 'i–iv–V–i in A minor: an authentic cadence in minor.',
          progressions: [ProgressionRef(KeyRef('A3', 'minor'), 'i iv V i')],
          firstMidi: _c3,
          lastMidi: _c6,
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.practice,
      title: 'Name, build and hear',
      blocks: [
        ExerciseBlock(
          id: 'name-numeral',
          title: 'Which numeral?',
          generator: NameNumeralExercise(
            tonics: ['C4', 'G4', 'F4', 'D4'],
            count: 7,
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'build-numeral',
          title: 'Build the chord',
          generator: BuildNumeralExercise(
            tonics: ['C4', 'G4', 'F4', 'D4'],
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'chord-function',
          title: 'Which function?',
          generator: ChordFunctionExercise(tonics: ['C4', 'G4', 'F4']),
        ),
        ExerciseBlock(
          id: 'hear-cadence',
          title: 'Which cadence?',
          generator: HearCadenceExercise(
            tonics: ['C4', 'D4', 'F4', 'G4', 'Bb3'],
            count: 8,
          ),
        ),
        QuizBlock(
          title: 'Check your understanding',
          questions: [
            QuizQuestion(
              prompt: 'Which triads of a major key are major?',
              options: [
                'I, IV and V',
                'I, ii and iii',
                'ii, iii and vi',
                'I, V and vii°',
              ],
              correctIndex: 0,
              explanation:
                  'I, IV and V are major; ii, iii and vi are minor; vii° is '
                  'diminished. In C major: C, F and G are major.',
            ),
            QuizQuestion(
              prompt: 'What is ii in G major?',
              options: ['Am (A C E)', 'A (A C♯ E)', 'Dm (D F A)', 'G (G B D)'],
              correctIndex: 0,
              explanation:
                  'A is the 2nd degree of G major. Using only notes of G '
                  'major, the triad on A is A C E, a minor triad: ii.',
            ),
            QuizQuestion(
              prompt: 'Why is the chord on the 7th degree written vii°?',
              options: [
                'It is a diminished triad',
                'It is a minor triad',
                'It is the weakest chord',
                'It has a 7th',
              ],
              correctIndex: 0,
              explanation:
                  'B D F in C major is two minor 3rds stacked, a diminished '
                  'triad: lower case for its minor 3rd, ° for diminished.',
            ),
            QuizQuestion(
              prompt: 'Which chord contains the leading tone and usually leads to I?',
              options: ['V', 'IV', 'ii', 'vi'],
              correctIndex: 0,
              explanation:
                  'V (G B D in C major) contains B, the leading tone, a half '
                  'step below C. It has dominant function.',
            ),
            QuizQuestion(
              prompt: 'A phrase that ends V → vi has which cadence?',
              options: ['deceptive', 'authentic', 'half', 'plagal'],
              correctIndex: 0,
              explanation:
                  'After V the ear expects I. Going to vi instead is a '
                  'deceptive cadence.',
            ),
            QuizQuestion(
              prompt: 'In A minor, why is V usually E major (E G♯ B)?',
              options: [
                'The 7th degree is raised to make a leading tone',
                'Every V is major in every scale',
                'E minor is not in A minor',
                'G♯ is in the A natural minor scale',
              ],
              correctIndex: 0,
              explanation:
                  'The natural minor has G, a whole step below A. Raising it '
                  'to G♯ (harmonic minor) gives a leading tone, which makes V '
                  'major. E G B (v) is also in A minor, but it pulls less.',
            ),
          ],
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.apply,
      title: 'A melody over a progression',
      blocks: [
        TextBlock(
          'Melodies are often built from the notes of the chords underneath '
          'them. Choose one note from each chord and you have a melody that '
          'fits the progression.',
        ),
        CompositionBlock(
          instruction:
              'Compose a melody over I–vi–IV–V–I in C major: one note per '
              'chord, each a note of its chord, ending on C. Press Check, then '
              'Play to hear it with the chords.',
          rules: [
            FitsProgression('C4', 'major', 'I vi IV V I'),
            EndsOn(NoteLetter.c),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
          successMessage:
              'Your melody fits the progression. Listen to how the last two '
              'chords, V → I, make an authentic cadence.',
          backing: ProgressionRef(_cMajor, 'I vi IV V I'),
        ),
      ],
    ),
  ],
  references: harmonyReferences,
);
