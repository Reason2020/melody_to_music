import 'package:music_theory/music_theory.dart';

import '../exercises/melody_rule.dart';
import '../exercises/quiz.dart';
import '../exercises/rhythm_exercises.dart';
import '../exercises/rhythm_rule.dart';
import '../model/lesson.dart';
import '../model/lesson_block.dart';
import '../model/rhythm_ref.dart';

const int _c4 = 60, _c5 = 72;

const Note _lowC = Note(NoteLetter.c, Accidental.natural, 4);
const Note _d = Note(NoteLetter.d, Accidental.natural, 4);
const Note _e = Note(NoteLetter.e, Accidental.natural, 4);
const Note _f = Note(NoteLetter.f, Accidental.natural, 4);
const Note _g = Note(NoteLetter.g, Accidental.natural, 4);
const Note _hi = rhythmPitch;

const RhythmicValue _w = RhythmicValue.whole;
const RhythmicValue _h = RhythmicValue.half;
const RhythmicValue _q = RhythmicValue.quarter;
const RhythmicValue _e8 = RhythmicValue.eighth;
const RhythmicValue _s = RhythmicValue.sixteenth;
const RhythmicValue _dh = RhythmicValue.dottedHalf;
const RhythmicValue _dq = RhythmicValue.dottedQuarter;

/// Four quarter notes on [_hi]: one bar of 4/4.
const List<TimedEvent> _fourQuarters = [
  TimedNote(_hi, _q),
  TimedNote(_hi, _q),
  TimedNote(_hi, _q),
  TimedNote(_hi, _q),
];

const List<TimedEvent> _fourEighths = [
  TimedNote(_hi, _e8),
  TimedNote(_hi, _e8),
  TimedNote(_hi, _e8),
  TimedNote(_hi, _e8),
];

const List<TimedEvent> _fourSixteenths = [
  TimedNote(_hi, _s),
  TimedNote(_hi, _s),
  TimedNote(_hi, _s),
  TimedNote(_hi, _s),
];

/// Lesson 11: steady beat and tempo, note values, rests and dots, and the
/// simple meters 2/4, 3/4 and 4/4. Compound meter (6/8) comes later.
const Lesson rhythmBasics = Lesson(
  id: 'rhythm.basics',
  title: 'Rhythm: beat, note values and meter',
  summary:
      'Feel a steady beat, learn how long each note lasts, and hear how 2/4, '
      '3/4 and 4/4 group the beats into bars.',
  objectives: [
    'Keep a steady beat and explain what a tempo in BPM means.',
    'Name the note values from whole to sixteenth and say how many beats '
        'each lasts when the quarter note is the beat.',
    'Read rests and dotted notes.',
    'Explain the two numbers of 2/4, 3/4 and 4/4 and hear the difference.',
    'Compose a melody whose rhythm fills two bars of 4/4.',
  ],
  sections: [
    LessonSection(
      kind: SectionKind.learn,
      title: 'Beat, tempo and note values',
      blocks: [
        TextBlock(
          'Until now, every melody in these lessons played its notes evenly, '
          'one after another. Real melodies have rhythm: some notes are long, '
          'some short, and some moments are silent. All you need from earlier '
          'lessons is the keyboard and the C major scale.\n\n'
          'Under most music there is a steady pulse you can tap your foot to: '
          'the beat. How fast the beats come is the tempo, measured in beats '
          'per minute (BPM). At 60 BPM there is one beat every second; at 120 '
          'BPM there are two. A metronome clicks the beat for you.',
        ),
        RhythmDemoBlock(
          caption:
              'The same four notes at three tempos. Tap along with the clicks.',
          rhythms: [
            RhythmRef(_fourQuarters, bpm: 60, label: '60 BPM'),
            RhythmRef(_fourQuarters, bpm: 90, label: '90 BPM'),
            RhythmRef(_fourQuarters, bpm: 120, label: '120 BPM'),
          ],
        ),
        TextBlock(
          'How long a note lasts is its note value. Each value lasts half as '
          'long as the one before it:\n\n'
          'whole note, half note, quarter note, eighth note, sixteenth note.\n\n'
          'So one whole note lasts as long as two half notes, four quarter '
          'notes, eight eighth notes or sixteen sixteenth notes.\n\n'
          'In this lesson the quarter note is the beat. Then a whole note '
          'lasts 4 beats, a half note 2, a quarter note 1, an eighth note ½ '
          'and a sixteenth note ¼.\n\n'
          'These are the American names, used in this app. In Britain and many '
          'other countries the same values are called semibreve, minim, '
          'crotchet, quaver and semiquaver.',
        ),
        RhythmDemoBlock(
          caption:
              'Each rhythm fills one bar of four beats. Each value is half as '
              'long as the one above it, so twice as many fit.',
          rhythms: [
            RhythmRef([TimedNote(_hi, _w)], label: 'One whole note'),
            RhythmRef([
              TimedNote(_hi, _h),
              TimedNote(_hi, _h),
            ], label: 'Two half notes'),
            RhythmRef(_fourQuarters, label: 'Four quarter notes'),
            RhythmRef([
              ..._fourEighths,
              ..._fourEighths,
            ], label: 'Eight eighth notes'),
            RhythmRef([
              ..._fourSixteenths,
              ..._fourSixteenths,
              ..._fourSixteenths,
              ..._fourSixteenths,
            ], label: 'Sixteen sixteenth notes'),
          ],
        ),
        TextBlock(
          'A rest is a silence with a value. Each note value has a rest of the '
          'same length: a quarter rest lasts as long as a quarter note, a half '
          'rest as long as a half note. Keep counting through a rest; the beat '
          'does not stop.\n\n'
          'A dot after a note adds half of that note\'s own value. A dotted '
          'half note is a half note plus a quarter note: 2 + 1 = 3 beats. A '
          'dotted quarter note is a quarter note plus an eighth note: 1 + ½ = '
          '1½ beats.\n\n'
          'A common mistake: a dot does not add one beat. It adds half of the '
          'note it follows, so it adds 1 beat to a half note but only ½ beat '
          'to a quarter note.',
        ),
        RhythmDemoBlock(
          caption:
              'Rests and dots, one bar each. Listen to the silences and to the '
              'long dotted notes.',
          rhythms: [
            RhythmRef([
              TimedNote(_hi, _q),
              TimedRest(_q),
              TimedNote(_hi, _q),
              TimedRest(_q),
            ]),
            RhythmRef([TimedNote(_hi, _h), TimedRest(_h)]),
            RhythmRef([TimedNote(_hi, _dh), TimedNote(_hi, _q)]),
            RhythmRef([
              TimedNote(_hi, _dq),
              TimedNote(_hi, _e8),
              TimedNote(_hi, _h),
            ]),
          ],
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.experiment,
      title: 'Feel the meter',
      blocks: [
        TextBlock(
          'Beats are grouped into bars (also called measures), separated by '
          'barlines. The first beat of each bar is the downbeat. The time '
          'signature at the start of the music says how the bars are '
          'built:\n\n'
          'In 2/4, 3/4 and 4/4 (simple meters) the top number is how many '
          'beats are in each bar.\n'
          'The bottom number names the note value that gets one beat: 4 means '
          'the quarter note.\n\n'
          'So 2/4 has two quarter-note beats in each bar, 3/4 has three and '
          '4/4 has four. In these meters the metronome clicks quarter notes.\n\n'
          'A common mistake: the bottom number is not a number of beats. It '
          'names a note value, like the 4 in "quarter".',
        ),
        TextBlock(
          'Many listeners hear the downbeat as the strongest beat, so the '
          'meters are often counted like this:\n\n'
          '2/4: ONE two, as in many marches.\n'
          '3/4: ONE two three, as in a waltz.\n'
          '4/4: ONE two three four, with beat three a little stronger than '
          'two and four.\n\n'
          'This is a common way of hearing meter, not a rule: plenty of music '
          'stresses other beats on purpose. Other time signatures, such as '
          '6/8, divide each beat into three; they come in a later lesson.',
        ),
        RhythmDemoBlock(
          caption:
              'Two bars in each meter. The low note and the louder click mark '
              'beat one of each bar.',
          rhythms: [
            RhythmRef(
              [
                TimedNote(_lowC, _q),
                TimedNote(_g, _q),
                TimedNote(_lowC, _q),
                TimedNote(_g, _q),
              ],
              meter: TimeSignature.twoFour,
              label: '2/4: ONE two',
            ),
            RhythmRef(
              [
                TimedNote(_lowC, _q),
                TimedNote(_g, _q),
                TimedNote(_g, _q),
                TimedNote(_lowC, _q),
                TimedNote(_g, _q),
                TimedNote(_g, _q),
              ],
              meter: TimeSignature.threeFour,
              label: '3/4: ONE two three',
            ),
            RhythmRef([
              TimedNote(_lowC, _q),
              TimedNote(_g, _q),
              TimedNote(_e, _q),
              TimedNote(_g, _q),
              TimedNote(_lowC, _q),
              TimedNote(_g, _q),
              TimedNote(_e, _q),
              TimedNote(_g, _q),
            ], label: '4/4: ONE two three four'),
          ],
        ),
        TextBlock(
          'The meter changes how the same notes feel. Below, six identical '
          'quarter notes are played twice: once in 2/4 (three bars of two) '
          'and once in 3/4 (two bars of three). Listen to where the louder '
          'click falls.',
        ),
        RhythmDemoBlock(
          caption: 'Six quarter notes, counted in twos and in threes.',
          rhythms: [
            RhythmRef(
              [
                TimedNote(_hi, _q),
                TimedNote(_hi, _q),
                TimedNote(_hi, _q),
                TimedNote(_hi, _q),
                TimedNote(_hi, _q),
                TimedNote(_hi, _q),
              ],
              meter: TimeSignature.twoFour,
              label: 'In 2/4',
            ),
            RhythmRef(
              [
                TimedNote(_hi, _q),
                TimedNote(_hi, _q),
                TimedNote(_hi, _q),
                TimedNote(_hi, _q),
                TimedNote(_hi, _q),
                TimedNote(_hi, _q),
              ],
              meter: TimeSignature.threeFour,
              label: 'In 3/4',
            ),
          ],
        ),
        TextBlock(
          'Now everything together. The first line of "Ode to Joy" '
          '(Beethoven) is in 4/4. It moves in quarter notes and ends with a '
          'dotted quarter, an eighth and a half note.',
        ),
        RhythmDemoBlock(
          caption: 'Ode to Joy, first line, in C major.',
          rhythms: [
            RhythmRef(
              [
                TimedNote(_e, _q),
                TimedNote(_e, _q),
                TimedNote(_f, _q),
                TimedNote(_g, _q),
                TimedNote(_g, _q),
                TimedNote(_f, _q),
                TimedNote(_e, _q),
                TimedNote(_d, _q),
                TimedNote(_lowC, _q),
                TimedNote(_lowC, _q),
                TimedNote(_d, _q),
                TimedNote(_e, _q),
                TimedNote(_e, _dq),
                TimedNote(_d, _e8),
                TimedNote(_d, _h),
              ],
              bpm: 100,
              label: 'Ode to Joy',
            ),
          ],
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.practice,
      title: 'Count, hear and build rhythms',
      blocks: [
        ExerciseBlock(
          id: 'count-beats',
          title: 'How many beats?',
          generator: CountBeatsExercise(),
        ),
        ExerciseBlock(
          id: 'hear-rhythm',
          title: 'Which rhythm did you hear?',
          generator: HearRhythmExercise(),
        ),
        ExerciseBlock(
          id: 'complete-bar',
          title: 'Complete the bar',
          generator: CompleteBarExercise(meters: simpleMeters),
        ),
        QuizBlock(
          title: 'Check your understanding',
          questions: [
            QuizQuestion(
              prompt: 'In 4/4, how many beats does a dotted half note last?',
              options: ['2 beats', '2½ beats', '3 beats', '4 beats'],
              correctIndex: 2,
              explanation:
                  'A dot adds half of the note\'s own value. A half note '
                  'lasts 2 beats; half of that is 1, so the dotted half lasts '
                  '3 beats.',
            ),
            QuizQuestion(
              prompt: 'In 3/4, what does the bottom number 4 mean?',
              options: [
                'The quarter note gets one beat',
                'There are four beats in each bar',
                'Each bar lasts four seconds',
              ],
              correctIndex: 0,
              explanation:
                  'The bottom number names the beat\'s note value: 4 means '
                  'the quarter note. The top number, 3, counts the beats.',
            ),
            QuizQuestion(
              prompt: 'Which rhythm fills exactly one bar of 4/4?',
              options: [
                'half, quarter, eighth',
                'whole, quarter',
                'quarter, quarter, quarter',
                'dotted half, quarter',
              ],
              correctIndex: 3,
              explanation:
                  'A dotted half (3 beats) plus a quarter (1 beat) makes the 4 '
                  'beats of a bar of 4/4.',
            ),
            QuizQuestion(
              prompt: 'How many eighth notes last as long as one half note?',
              options: ['2', '4', '8'],
              correctIndex: 1,
              explanation:
                  'A half note is two quarter notes, and each quarter note is '
                  'two eighth notes: 2 × 2 = 4.',
            ),
            QuizQuestion(
              prompt:
                  'A song is played at 120 BPM. How many beats is that '
                  'each second?',
              options: ['1', '2', '120'],
              correctIndex: 1,
              explanation:
                  '120 beats in a minute of 60 seconds is 2 beats each second.',
            ),
          ],
        ),
      ],
    ),
    LessonSection(
      kind: SectionKind.apply,
      title: 'A melody with rhythm',
      blocks: [
        TextBlock(
          'Now give a melody of your own a rhythm. Two bars of 4/4 hold 8 '
          'beats. Count "1 2 3 4, 1 2 3 4" as you choose the note values; '
          'for example: quarter, quarter, half, then quarter, quarter, half.\n\n'
          'Melodies often end on a longer note: it gives the ear time to '
          'settle and can make the melody sound finished. Ending on C, the '
          'tonic of C major, helps too: it sounds like home.',
        ),
        CompositionBlock(
          instruction:
              'Compose a melody in C major whose rhythm fills exactly two bars '
              'of 4/4 and ends on C with a long note. Give each note a value, '
              'then press Check.',
          rules: [
            LengthBetween(4, 12),
            StaysInScale('C4', 'major'),
            EndsOn(NoteLetter.c),
          ],
          firstMidi: _c4,
          lastMidi: _c5,
          rhythm: RhythmSpec(bars: 2),
          rhythmRules: [FillsBars(2), EndsOnLongNote(RhythmicValue.half)],
          successMessage:
              'Your melody fills two bars of 4/4. Play it back and sing along: '
              'can you feel the beat under it, and does the long last note '
              'sound like an ending?',
        ),
      ],
    ),
  ],
  references: [
    Reference(
      title: 'Open Music Theory (Gotham et al.): Notating Rhythm',
      url: 'https://viva.pressbooks.pub/openmusictheory/chapter/notating-rhythm/',
    ),
    Reference(
      title:
          'Open Music Theory (Gotham et al.): Simple Meter and Time '
          'Signatures',
      url: 'https://viva.pressbooks.pub/openmusictheory/chapter/simple-meter-and-time-signatures/',
    ),
    Reference(
      title: 'Kostka, Payne & Almén: Tonal Harmony, "Elements of Rhythm"',
      url: 'https://www.mheducation.com/highered/product/tonal-harmony-kostka.html',
    ),
  ],
);
