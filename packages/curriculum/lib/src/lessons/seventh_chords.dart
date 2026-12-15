import 'package:music_theory/music_theory.dart';

import '../exercises/chord_exercises.dart';
import '../exercises/melody_rule.dart';
import '../exercises/progression_exercises.dart';
import '../exercises/quiz.dart';
import '../model/lesson.dart';
import '../model/lesson_block.dart';
import 'references.dart';

const int _c3 = 48, _c4 = 60, _c6 = 84;

const KeyRef _cMajor = KeyRef('C4', 'major');

/// Lesson 9: the five common seventh chords, the seventh chords of a key,
/// ii7–V7–I, and a first look at applied dominants.
const Lesson seventhChords = Lesson(
  id: 'chords.sevenths',
  title: 'Seventh chords',
  summary:
      'Add a 7th to each kind of triad, hear how V7 resolves, play the '
      'ii7–V7–I of jazz, and borrow a dominant for another chord.',
  objectives: [
    'Build major, dominant, minor, half-diminished and diminished sevenths.',
    'Name the seventh chords of a major key.',
    'Explain how the notes of V7 resolve to I.',
    'Recognise an applied dominant such as V7/V.',
  ],
  sections: [
    LessonSection(
      kind: SectionKind.learn,
      title: 'One more third',
      blocks: [
        TextBlock(
          'A triad is two thirds stacked up: root, 3rd, 5th. Add another third '
          'on top and the new note is a 7th above the root. The result is a '
          'seventh chord, with four notes.\n\n'
          'Its name depends on the triad and on the size of the 7th:\n\n'
          'Major seventh (Cmaj7): major triad + major 7th.\n'
          'Dominant seventh (C7): major triad + minor 7th.\n'
          'Minor seventh (Cm7): minor triad + minor 7th.\n'
          'Half-diminished (Cø7): diminished triad + minor 7th.\n'
          'Diminished seventh (C°7): diminished triad + diminished 7th.',
        ),
        ChordDemoBlock(
          caption: 'Five seventh chords on C. Listen to the top note.',
          chords: [
            ChordRef('C4', 'major_seventh'),
            ChordRef('C4', 'dominant_seventh'),
            ChordRef('C4', 'minor_seventh'),
            ChordRef('C4', 'half_diminished_seventh'),
            ChordRef('C4', 'diminished_seventh'),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'Watch the symbols: a plain 7 always means a minor 7th, so C7 has '
          'B♭. The major 7th, B, needs "maj": Cmaj7. You will also see CΔ7 for '
          'Cmaj7, Cm7♭5 for Cø7 and Cdim7 for C°7.\n\n'
          'The diminished 7th of C°7 is spelled B𝄫, because the chord skips '
          'letters like any other: C E G B. It is the same key as A.',
        ),
        TextBlock(
          'Build a seventh chord on every note of a major scale and you get '
          'four kinds. I and IV are major sevenths, ii, iii and vi are minor '
          'sevenths, vii is half-diminished, and V is the only dominant '
          'seventh. That is how it got its name: it belongs on the dominant.\n\n'
          'In Roman numerals an M marks the major 7th: IM7, IVM7.',
        ),
        DiatonicChordsBlock(
          caption: 'The seventh chords of C major.',
          key: _cMajor,
          sevenths: true,
          firstMidi: _c4,
          lastMidi: _c6,
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.experiment,
      title: 'Where sevenths lead',
      blocks: [
        TextBlock(
          'G7 contains both B and F, which are a tritone apart. That unstable '
          'interval wants to move: B rises a half step to C, and F falls a '
          'half step to E. C and E are the root and 3rd of the C chord, so V7 '
          'leads straight to I.\n\n'
          'The 7th of a chord usually resolves down by step. In ii7–V7–I this '
          'happens twice: the C of Dm7 falls to the B of G7, then the F of G7 '
          'falls to E.',
        ),
        ProgressionDemoBlock(
          caption: 'ii–V–I, the basic move of jazz, in major and in minor.',
          progressions: [
            ProgressionRef(_cMajor, 'ii7 V7 I'),
            ProgressionRef(_cMajor, 'vi7 ii7 V7 IM7'),
            ProgressionRef(KeyRef('A3', 'minor'), 'iiø7 V7 i'),
          ],
          firstMidi: _c3,
          lastMidi: _c6,
        ),
        TextBlock(
          'Because a dominant seventh points so clearly at its target, it can '
          'be used to lead to other chords too. D7 (D F♯ A C) is not in C '
          'major, but it is the V7 of G. Played before G it makes G sound like '
          'a home for a moment.\n\n'
          'This is an applied dominant (also called a secondary dominant). It '
          'is written V7/V and read "five seven of five". The telltale sign is '
          'a note from outside the key, here F♯, which is the leading tone to '
          'G.',
        ),
        ProgressionDemoBlock(
          caption:
              'Applied dominants in C major: to V (D7), to IV (C7) and to vi '
              '(E7).',
          progressions: [
            ProgressionRef(_cMajor, 'I V7/V V7 I'),
            ProgressionRef(_cMajor, 'I V7/IV IV V7 I'),
            ProgressionRef(_cMajor, 'I V7/vi vi V7 I'),
          ],
          firstMidi: _c3,
          lastMidi: _c6,
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.practice,
      title: 'Name, spell and build sevenths',
      blocks: [
        ExerciseBlock(
          id: 'name-seventh',
          title: 'Which seventh chord?',
          generator: NameChordQualityExercise(
            rootNames: ['C4', 'D4', 'E4', 'F4', 'G4', 'A4'],
            typeIds: [
              'major_seventh',
              'dominant_seventh',
              'minor_seventh',
              'half_diminished_seventh',
              'diminished_seventh',
            ],
            count: 5,
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'spell-seventh',
          title: 'Spell the chord note',
          generator: SpellChordToneExercise(
            rootNames: ['C4', 'D4', 'E4', 'F4', 'G4', 'A4'],
            typeIds: ['major_seventh', 'dominant_seventh', 'minor_seventh'],
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'build-seventh',
          title: 'Build the seventh chord',
          generator: BuildNumeralExercise(
            tonics: ['C4', 'D4', 'F4'],
            numerals: ['IM7', 'ii7', 'V7', 'vi7'],
            count: 4,
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'hear-seventh',
          title: 'Major, dominant or minor seventh?',
          generator: HearChordExercise(
            typeIds: ['major_seventh', 'dominant_seventh', 'minor_seventh'],
          ),
        ),
        QuizBlock(
          title: 'Check your understanding',
          questions: [
            QuizQuestion(
              prompt: 'What is the difference between C7 and Cmaj7?',
              options: [
                'C7 has B♭, Cmaj7 has B',
                'C7 has E♭, Cmaj7 has E',
                'C7 has four notes, Cmaj7 has five',
                'They are two names for one chord',
              ],
              correctIndex: 0,
              explanation:
                  'Both have a C major triad. A plain 7 means a minor 7th '
                  '(B♭); maj7 means a major 7th (B).',
            ),
            QuizQuestion(
              prompt:
                  'Which chord of a major key is a dominant seventh when you '
                  'add a 7th from the scale?',
              options: ['I', 'ii', 'IV', 'V'],
              correctIndex: 3,
              explanation:
                  'Only V: in C major, G B D F. I and IV become major sevenths '
                  'and ii a minor seventh.',
            ),
            QuizQuestion(
              prompt: 'In G7 → C, where does the 7th of G7 usually go?',
              options: [
                'F rises to G',
                'F falls to E',
                'F stays',
                'F falls to C',
              ],
              correctIndex: 1,
              explanation:
                  'The 7th tends to resolve down by step: F falls a half step '
                  'to E, the 3rd of C.',
            ),
            QuizQuestion(
              prompt: 'What is V7/V in C major?',
              options: ['G7', 'A7', 'D7', 'C7'],
              correctIndex: 2,
              explanation:
                  'V is G, and the V7 of G is D7 (D F♯ A C). F♯ is the leading '
                  'tone to G.',
            ),
          ],
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.apply,
      title: 'A melody over sevenths',
      blocks: [
        TextBlock(
          'Seventh chords give you four notes to choose from. Try a 7th in the '
          'melody and let it fall by step to the next note.',
        ),
        CompositionBlock(
          instruction:
              'Compose a melody over I–vi7–ii7–V7–I in C major: one note per '
              'chord, each a note of its chord, ending on C. Press Check, then '
              'Play to hear it with the chords.',
          rules: [
            FitsProgression('C4', 'major', 'I vi7 ii7 V7 I'),
            EndsOn(NoteLetter.c),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
          successMessage:
              'Your melody fits the progression. Save the chords in Playground '
              '→ Progressions and try them in another key.',
          backing: ProgressionRef(_cMajor, 'I vi7 ii7 V7 I'),
        ),
      ],
    ),
  ],
  references: seventhReferences,
);
