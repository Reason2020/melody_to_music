import 'package:music_theory/music_theory.dart';

import '../exercises/chord_exercises.dart';
import '../exercises/melody_rule.dart';
import '../exercises/quiz.dart';
import '../model/lesson.dart';
import '../model/lesson_block.dart';
import 'references.dart';

const int _c4 = 60, _c6 = 84;

/// Lesson 5: triads built from stacked thirds, their spelling, inversions and
/// chord symbols. Seventh chords are previewed and get their own lesson later.
const Lesson chordsTriads = Lesson(
  id: 'chords.triads',
  title: 'Chords: triads',
  summary:
      'Stack two thirds to build major, minor, diminished and augmented '
      'triads, spell them on any root, and meet inversions and chord symbols.',
  objectives: [
    'Build major, minor, diminished and augmented triads from stacked thirds.',
    'Spell a triad on any root, skipping one letter between notes.',
    'Recognise root position and inversions, and read chord symbols.',
    'Tell major from minor triads by ear.',
  ],
  sections: [
    LessonSection(
      kind: SectionKind.learn,
      title: 'Building triads',
      blocks: [
        TextBlock(
          'A chord is three or more notes played together. The most common '
          'chords are triads: three notes stacked in thirds.\n\n'
          'Start on any note, the root, then skip a letter for each new note: '
          'C, (skip D) E, (skip F) G. The three notes are called the root, '
          'the 3rd and the 5th, after their intervals above the root.',
        ),
        ChordDemoBlock(
          caption: 'C major: C E G, every other white key. Tap it to hear it.',
          chords: [ChordRef('C4', 'major')],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'What makes C E G a major triad is the size of its two thirds: C–E '
          'is a major 3rd (4 semitones) and E–G is a minor 3rd (3 semitones). '
          'Together they make a perfect 5th (7 semitones) from the root to the '
          '5th.\n\n'
          'Stack the thirds differently and you get the other three kinds of '
          'triad:\n\n'
          'major = major 3rd + minor 3rd\n'
          'minor = minor 3rd + major 3rd\n'
          'diminished = minor 3rd + minor 3rd\n'
          'augmented = major 3rd + major 3rd',
        ),
        ChordDemoBlock(
          caption:
              'The four triads on C. Listen to how each one changes the 3rd '
              'or the 5th.',
          chords: [
            ChordRef('C4', 'major'),
            ChordRef('C4', 'minor'),
            ChordRef('C4', 'diminished'),
            ChordRef('C4', 'augmented'),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'Major and minor differ only in the 3rd: in C minor it is E♭, one '
          'semitone lower. Diminished also lowers the 5th (G♭); augmented '
          'raises it (G♯).\n\n'
          'Like scales, chords are spelled by counting letters. A triad on E '
          'uses the letters E, G and B. The 3rd of a major triad is a major '
          '3rd (4 semitones) above the root, so in E major it is G♯, not A♭: '
          'A♭ would skip the letter G.',
        ),
        ChordDemoBlock(
          caption:
              'Every major triad has the same thirds. D major has F♯, E major '
              'has G♯, and B♭ major is B♭ D F.',
          chords: [
            ChordRef('D4', 'major'),
            ChordRef('E4', 'major'),
            ChordRef('A4', 'major'),
            ChordRef('Bb4', 'major'),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'On the white keys alone you can build three major triads (C, F, '
          'G), three minor triads (D, E, A) and one diminished triad (B). '
          'An augmented triad always needs a black key.',
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.experiment,
      title: 'Inversions and chord symbols',
      blocks: [
        TextBlock(
          'Chord symbols are a short way to write chords, used in lead sheets '
          'and songbooks. The root on its own means major (C); "m" means '
          'minor (Cm), "°" diminished (C°) and "+" augmented (C+). You will '
          'also see Cmin or C− for minor, Cdim and Caug.',
        ),
        TextBlock(
          'The notes of a chord can be played in any order. What matters most '
          'is which note is lowest, the bass. With the root in the bass the '
          'chord is in root position; with the 3rd in the bass it is in first '
          'inversion; with the 5th in the bass, second inversion.\n\n'
          'In chord symbols an inversion is written with a slash and the bass '
          'note: C/E is C major with E in the bass.',
        ),
        ChordDemoBlock(
          caption:
              'C major in root position, first inversion and second '
              'inversion. Same notes, different bass.',
          chords: [
            ChordRef('C4', 'major'),
            ChordRef('C4', 'major', inversion: 1),
            ChordRef('C4', 'major', inversion: 2),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
        TextBlock(
          'An inversion is no longer a neat stack of thirds: in first '
          'inversion (E G C), G–C is a 4th. To find the root, rearrange the '
          'notes into stacked thirds (C E G); the bottom note of the stack is '
          'the root.',
        ),
        TextBlock(
          'Add one more third on top of a triad and you get a seventh chord. '
          'G B D plus F is G7, a dominant seventh chord. Seventh chords get a '
          'lesson of their own; you can already try them in Playground → '
          'Chords.',
        ),
        ChordDemoBlock(
          caption: 'G major and G7: the added F is a minor 7th above G.',
          chords: [ChordRef('G4', 'major'), ChordRef('G4', 'dominant_seventh')],
          firstMidi: _c4,
          lastMidi: _c6,
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.practice,
      title: 'Spell, build and hear triads',
      blocks: [
        ExerciseBlock(
          id: 'spell-chord-tone',
          title: 'Spell the chord tone',
          generator: SpellChordToneExercise(
            rootNames: ['D4', 'E4', 'A4', 'B4', 'F4', 'Bb4', 'Eb4'],
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'build-triad',
          title: 'Build the triad',
          generator: BuildChordExercise(
            rootNames: ['C4', 'D4', 'E4', 'F4', 'G4', 'A4'],
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'name-triad',
          title: 'Which triad?',
          generator: NameChordQualityExercise(
            rootNames: ['C4', 'D4', 'E4', 'F4', 'G4', 'A4'],
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'name-inversion',
          title: 'Which inversion?',
          generator: NameInversionExercise(
            rootNames: ['C4', 'D4', 'E4', 'F4', 'G4'],
            firstMidi: _c4,
            lastMidi: _c6,
          ),
        ),
        ExerciseBlock(
          id: 'hear-major-minor-triad',
          title: 'Major or minor?',
          generator: HearChordExercise(),
        ),
        QuizBlock(
          title: 'Check your understanding',
          questions: [
            QuizQuestion(
              prompt: 'Which notes make a C major triad?',
              options: ['C E G', 'C D E', 'C E♭ G', 'C F A'],
              correctIndex: 0,
              explanation:
                  'Root C, then skip a letter each time: C E G. C–E is a '
                  'major 3rd and E–G a minor 3rd.',
            ),
            QuizQuestion(
              prompt: 'How is a minor triad stacked, from the root up?',
              options: [
                'minor 3rd + major 3rd',
                'major 3rd + minor 3rd',
                'minor 3rd + minor 3rd',
                'major 3rd + major 3rd',
              ],
              correctIndex: 0,
              explanation:
                  'Minor: a minor 3rd on the bottom, a major 3rd on top, '
                  'e.g. A–C–E. Major is the other way round.',
            ),
            QuizQuestion(
              prompt: 'What is the 3rd of E major?',
              options: ['G♯', 'A♭', 'G', 'F♯'],
              correctIndex: 0,
              explanation:
                  'Counting letters E–F–G gives G, and a major 3rd is 4 '
                  'semitones, so it is G♯. A♭ is the same key but skips the '
                  'letter G.',
            ),
            QuizQuestion(
              prompt: 'E G C (E lowest) is C major in which position?',
              options: [
                'first inversion',
                'root position',
                'second inversion',
                'It is not C major',
              ],
              correctIndex: 0,
              explanation:
                  'The notes are C, E and G, with E, the 3rd, in the bass: '
                  'first inversion, written C/E.',
            ),
            QuizQuestion(
              prompt: 'What does the chord symbol "Am" mean?',
              options: [
                'A minor triad',
                'A major triad',
                'A diminished triad',
                'A augmented triad',
              ],
              correctIndex: 0,
              explanation:
                  '"m" after the root means minor: Am is A C E. The root on '
                  'its own (A) would mean major.',
            ),
          ],
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.apply,
      title: 'A melody from a chord',
      blocks: [
        TextBlock(
          'Melodies often move through the notes of a chord one at a time. A '
          'chord played note by note is called an arpeggio, or a broken '
          'chord.',
        ),
        CompositionBlock(
          instruction:
              'Compose a melody from the notes of F major (F A C) that uses '
              'each of them, and starts and ends on F. Then press Check.',
          rules: [
            LengthBetween(5, 8),
            StaysInChord('F4', 'major'),
            UsesEveryChordTone('F4', 'major'),
            StartsOn(NoteLetter.f),
            EndsOn(NoteLetter.f),
          ],
          firstMidi: _c4,
          lastMidi: _c6,
          successMessage:
              'Your melody outlines F major. Play it back: you can hear the '
              'chord in it even though its notes never sound together.',
        ),
      ],
    ),
  ],
  references: fundamentalsReferences,
);
