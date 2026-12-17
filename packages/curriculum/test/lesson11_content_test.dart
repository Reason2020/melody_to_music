// Musical claims in lesson 11 ("Rhythm: beat, note values and meter"),
// checked against the theory engine (docs/theory-conventions.md, "Rhythm and
// meter").
import 'dart:math';

import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

const c5 = Note(NoteLetter.c, Accidental.natural, 5);

List<TimedEvent> notes(List<RhythmicValue> values) => [
  for (final v in values) TimedNote(c5, v),
];

BarLayout layout(List<TimedEvent> events, [TimeSignature? meter]) =>
    TimedSequence(events).layoutIn(meter ?? TimeSignature.fourFour);

void main() {
  const lesson = rhythmBasics;
  final blocks = [for (final s in lesson.sections) ...s.blocks];
  final text = blocks.whereType<TextBlock>().map((b) => b.text).join('\n');
  final demos = blocks.whereType<RhythmDemoBlock>().toList();
  final quiz = blocks.whereType<QuizBlock>().single.questions;
  final composition = blocks.whereType<CompositionBlock>().single;
  String answer(int i) => quiz[i].options[quiz[i].correctIndex];
  const fourFour = TimeSignature.fourFour;

  test('the permanent id and the four steps', () {
    expect(lesson.id, 'rhythm.basics');
    expect(lesson.sections.map((s) => s.kind), SectionKind.values);
    expect(lesson.objectives, isNotEmpty);
    expect(lesson.references, hasLength(3));
    for (final r in lesson.references) {
      expect(Uri.parse(r.url).isScheme('https'), isTrue);
    }
  });

  group('tempo', () {
    test('60 BPM is one beat a second, 120 BPM two', () {
      expect(Tempo(60).microsecondsAt(ticksPerQuarter), 1000000);
      expect(Tempo(120).microsecondsAt(2 * ticksPerQuarter), 1000000);
      expect(text, contains('At 60 BPM there is one beat every second'));
      expect(answer(4), '2');
    });

    test('the tempo demo plays the same bar at 60, 90 and 120 BPM', () {
      final refs = demos[0].rhythms;
      expect([for (final r in refs) r.bpm], [60, 90, 120]);
      for (final r in refs) {
        expect(r.label, '${r.bpm} BPM');
        expect(r.description, 'quarter, quarter, quarter, quarter');
        expect(r.layout.fillOf(1), BarFill.exact);
      }
    });

    test('in 2/4, 3/4 and 4/4 the metronome counts quarter notes', () {
      for (final m in simpleMeters) {
        expect(Tempo.forMeter(80, m).beat, RhythmicValue.quarter);
      }
    });
  });

  group('note values', () {
    test('each value lasts half as long as the one before it', () {
      expect(
        [for (final v in NoteValue.values) v.americanName],
        ['whole', 'half', 'quarter', 'eighth', 'sixteenth'],
      );
      for (var i = 1; i < NoteValue.values.length; i++) {
        expect(NoteValue.values[i].ticks * 2, NoteValue.values[i - 1].ticks);
      }
      expect(
        text,
        contains(
          'whole note, half note, quarter note, eighth note, sixteenth note',
        ),
      );
    });

    test(
      'a whole note = 2 halves = 4 quarters = 8 eighths = 16 sixteenths',
      () {
        final w = NoteValue.whole.ticks;
        expect(
          [for (final v in NoteValue.values) w ~/ v.ticks],
          [1, 2, 4, 8, 16],
        );
        expect(
          text,
          contains(
            'two half notes, four quarter notes, eight eighth notes or sixteen '
            'sixteenth notes',
          ),
        );
      },
    );

    test('with the quarter as the beat: 4, 2, 1, ½ and ¼ beats', () {
      expect(
        [
          for (final v in NoteValue.values)
            beatCount(RhythmicValue(v).ticks, fourFour),
        ],
        ['4', '2', '1', '½', '¼'],
      );
      expect(
        text,
        contains(
          'a whole note lasts 4 beats, a half note 2, a quarter note 1, an '
          'eighth note ½ and a sixteenth note ¼',
        ),
      );
    });

    test('the British names are mentioned exactly once, in order', () {
      final british = [for (final v in NoteValue.values) v.britishName];
      expect(british, [
        'semibreve',
        'minim',
        'crotchet',
        'quaver',
        'semiquaver',
      ]);
      expect(
        text,
        contains('semibreve, minim, crotchet, quaver and semiquaver'),
      );
      final allText = [
        text,
        for (final b in demos) b.caption,
        for (final d in demos) ...d.rhythms.map((r) => r.label ?? ''),
        for (final q in quiz) ...[q.prompt, ...q.options, q.explanation],
        composition.instruction,
        composition.successMessage,
      ].join('\n');
      for (final name in british) {
        expect(RegExp('\\b$name\\b').allMatches(allText), hasLength(1));
      }
    });

    test('the note-value demo: each rhythm fills one bar of 4/4 and has '
        'twice as many notes as the one before', () {
      final refs = demos[1].rhythms;
      expect(refs, hasLength(5));
      for (final (i, r) in refs.indexed) {
        expect(r.meter, fourFour);
        expect(r.layout.fillOf(1), BarFill.exact, reason: r.label);
        expect(r.events, hasLength(1 << i));
        expect(r.events.first.value.noteValue, NoteValue.values[i]);
        expect(fourFour.beatCount, 4);
      }
    });
  });

  group('rests and dots', () {
    test('a rest lasts as long as the note of the same name', () {
      for (final v in RhythmicValue.all) {
        expect(TimedRest(v).ticks, TimedNote(c5, v).ticks);
      }
    });

    test('a dotted half is 3 beats, a dotted quarter 1½', () {
      expect(
        RhythmicValue.dottedHalf.ticks,
        RhythmicValue.half.ticks + RhythmicValue.quarter.ticks,
      );
      expect(
        RhythmicValue.dottedQuarter.ticks,
        RhythmicValue.quarter.ticks + RhythmicValue.eighth.ticks,
      );
      expect(beatsText(RhythmicValue.dottedHalf.ticks, fourFour), '3 beats');
      expect(
        beatsText(RhythmicValue.dottedQuarter.ticks, fourFour),
        '1½ beats',
      );
      expect(text, contains('2 + 1 = 3 beats'));
      expect(text, contains('1 + ½ = 1½ beats'));
    });

    test('a dot adds half the value: 1 beat to a half, ½ to a quarter', () {
      for (final v in NoteValue.values) {
        final dotted = RhythmicValue(v, dotted: true);
        expect(dotted.ticks - v.ticks, v.ticks ~/ 2);
      }
      expect(
        beatCount(
          RhythmicValue.dottedHalf.ticks - RhythmicValue.half.ticks,
          fourFour,
        ),
        '1',
      );
      expect(
        beatCount(
          RhythmicValue.dottedQuarter.ticks - RhythmicValue.quarter.ticks,
          fourFour,
        ),
        '½',
      );
      expect(text, contains('a dot does not add one beat'));
    });

    test('the rests-and-dots demo: every rhythm fills one bar of 4/4', () {
      final refs = demos[2].rhythms;
      expect(refs.expand((r) => r.events).whereType<TimedRest>(), isNotEmpty);
      expect(
        refs.expand((r) => r.events).where((e) => e.value.dotted),
        isNotEmpty,
      );
      for (final r in refs) {
        expect(r.layout.fillOf(1), BarFill.exact, reason: r.description);
      }
    });
  });

  group('meter', () {
    test('top number counts beats, bottom names the quarter note', () {
      for (final m in simpleMeters) {
        expect(m.isSimple, isTrue);
        expect(m.beatCount, m.numerator);
        expect(m.denominator, 4);
        expect(m.bottomValue, NoteValue.quarter);
        expect(m.beatValue, RhythmicValue.quarter);
        expect(m.ticksPerBar, m.numerator * ticksPerQuarter);
      }
      expect(
        text,
        contains(
          '2/4 has two quarter-note beats in each bar, 3/4 '
          'has three and 4/4 has four',
        ),
      );
      expect(answer(1), 'The quarter note gets one beat');
    });

    test('the downbeat is beat 1, the start of each bar', () {
      final p = fourFour.positionOf(fourFour.ticksPerBar);
      expect((p.bar, p.beat, p.isDownbeat), (2, 1, true));
    });

    test('6/8 divides each beat into three (mentioned for later only)', () {
      expect(TimeSignature.sixEight.isCompound, isTrue);
      expect(TimeSignature.sixEight.beatDivisionCount, 3);
      for (final m in simpleMeters) {
        expect(m.beatDivisionCount, 2);
      }
      expect(RegExp('6/8').allMatches(text), hasLength(1));
    });

    test('strong and weak beats are presented as a tendency', () {
      expect(text, contains('Many listeners hear'));
      expect(text, contains('not a rule'));
    });

    test('the meter demo: two full bars each, a low C on every downbeat', () {
      final refs = demos[3].rhythms;
      expect([for (final r in refs) r.meter], simpleMeters);
      for (final r in refs) {
        expect(r.layout.fillOf(2), BarFill.exact, reason: '${r.meter}');
        expect(r.label, startsWith('${r.meter}: ONE'));
        for (final placed in r.layout.events) {
          final note = (placed.event as TimedNote).note;
          expect(
            note.midi == 60,
            placed.position.isDownbeat,
            reason: '${r.meter} $placed',
          );
        }
      }
    });

    test('six quarters are three bars of 2/4 or two bars of 3/4', () {
      final refs = demos[4].rhythms;
      expect(refs[0].events, refs[1].events);
      expect(refs[0].events, hasLength(6));
      expect(refs[0].meter, TimeSignature.twoFour);
      expect(refs[0].layout.fillOf(3), BarFill.exact);
      expect(refs[1].meter, TimeSignature.threeFour);
      expect(refs[1].layout.fillOf(2), BarFill.exact);
    });

    test(
      'Ode to Joy: four bars of 4/4 ending dotted quarter, eighth, half',
      () {
        final ode = demos[5].rhythms.single;
        expect(ode.meter, fourFour);
        expect(ode.layout.fillOf(4), BarFill.exact);
        expect(ode.layout.barlineCrossings, isEmpty);
        expect(
          [for (final e in ode.layout.eventsStartingInBar(4)) e.event.value],
          [
            RhythmicValue.dottedQuarter,
            RhythmicValue.eighth,
            RhythmicValue.half,
          ],
        );
        expect(
          [
            for (final e in ode.events)
              (e as TimedNote).note.displayNameWithOctave,
          ].join(' '),
          'E4 E4 F4 G4 G4 F4 E4 D4 C4 C4 D4 E4 E4 D4 D4',
        );
        final cMajor = Scale(Note.parse('C4'), ScaleType.major);
        for (final e in ode.events) {
          expect(cMajor.containsPitchOf((e as TimedNote).note), isTrue);
        }
      },
    );

    test('every demo rhythm fits its bars without crossing a barline', () {
      for (final d in demos) {
        for (final r in d.rhythms) {
          expect(r.layout.barlineCrossings, isEmpty);
          expect(r.layout.endsOnBarline, isTrue);
          expect(r.events.whereType<TimedNote>(), isNotEmpty);
        }
      }
    });
  });

  group('quiz', () {
    test('answers agree with the engine', () {
      // 0: dotted half in 4/4.
      expect(answer(0), beatsText(RhythmicValue.dottedHalf.ticks, fourFour));
      // 2: only "dotted half, quarter" fills a bar of 4/4.
      final options = {
        'half, quarter, eighth': [
          RhythmicValue.half,
          RhythmicValue.quarter,
          RhythmicValue.eighth,
        ],
        'whole, quarter': [RhythmicValue.whole, RhythmicValue.quarter],
        'quarter, quarter, quarter': [
          RhythmicValue.quarter,
          RhythmicValue.quarter,
          RhythmicValue.quarter,
        ],
        'dotted half, quarter': [
          RhythmicValue.dottedHalf,
          RhythmicValue.quarter,
        ],
      };
      expect(quiz[2].options.toSet(), options.keys.toSet());
      for (final MapEntry(:key, :value) in options.entries) {
        expect(describeRhythm(notes(value)), key);
        expect(
          layout(notes(value)).fillOf(1) == BarFill.exact,
          key == answer(2),
          reason: key,
        );
      }
      // 3: eighths in a half note.
      expect(
        answer(3),
        '${RhythmicValue.half.ticks ~/ RhythmicValue.eighth.ticks}',
      );
    });

    test('correct answers do not all sit in one place', () {
      expect(quiz.map((q) => q.correctIndex).toSet().length, greaterThan(1));
      for (final q in quiz) {
        expect(q.options.toSet(), hasLength(q.options.length));
      }
    });
  });

  group('practice', () {
    final exercises = blocks.whereType<ExerciseBlock>().toList();

    test('exercise ids are permanent', () {
      expect(exercises.map((e) => e.id), [
        'count-beats',
        'hear-rhythm',
        'complete-bar',
      ]);
    });

    test('generated questions are answerable (50 seeds)', () {
      for (final block in exercises) {
        final g = block.generator;
        for (var seed = 0; seed < 50; seed++) {
          final questions = g.generate(Random(seed));
          expect(questions, isNotEmpty);
          for (final q in questions) {
            expect(q.rhythm, isNotNull);
            expect(q.rhythm!.meter, isIn(simpleMeters));
            for (final e in q.rhythm!.events.whereType<TimedNote>()) {
              expect(e.note.midi, inInclusiveRange(g.firstMidi, g.lastMidi));
            }
            if (q is ChoiceQuestion) {
              expect(
                [for (var i = 0; i < q.options.length; i++) q.choose(i)]
                    .where((f) => f.correct),
                hasLength(1),
              );
            }
            if (q is RhythmBuildQuestion) {
              expect(q.check(q.exampleAnswer).correct, isTrue);
              expect(q.check(const []).correct, isFalse);
            }
          }
        }
      }
    });

    test('complete the bar uses all three meters', () {
      final g = exercises[2].generator as CompleteBarExercise;
      expect(g.meters, simpleMeters);
    });
  });

  group('composition', () {
    const c4 = 60, d4 = 62, e4 = 64, f4 = 65, g4 = 67;
    const q = RhythmicValue.quarter, h = RhythmicValue.half;

    List<String> problems(List<int> pitches, List<RhythmicValue> values) => [
      ...problemsWith(pitches, composition.rules),
      ...rhythmProblemsWith(
        layout([
          for (final (i, v) in values.indexed)
            TimedNote(Note.fromMidi(pitches[i]), v),
        ]),
        composition.rhythmRules,
      ),
    ];

    test('two bars of 4/4 in C major, no backing, beginner palette', () {
      final spec = composition.rhythm!;
      expect(spec.meter, fourFour);
      expect(spec.bars, 2);
      expect(composition.backing, isNull);
      expect(spec.palette, contains(spec.defaultValue));
      expect(spec.palette.every((v) => v.ticks >= 240), isTrue);
      expect(2 * fourFour.ticksPerBar ~/ fourFour.ticksPerBeat, 8);
      expect(text, contains('Two bars of 4/4 hold 8 beats'));
    });

    test('the example in the text passes every rule', () {
      // "quarter, quarter, half, then quarter, quarter, half"
      expect(problems([e4, d4, e4, g4, d4, c4], [q, q, h, q, q, h]), isEmpty);
    });

    test(
      'a melody that is too short, too long or ends on a short note fails',
      () {
        // 7 beats: one short.
        expect(
          problems([e4, d4, e4, g4, c4], [q, q, h, q, h]).single,
          contains('Add 1 beat more'),
        );
        // 10 beats: a third bar starts.
        expect(
          problems([e4, d4, e4, g4, d4, e4, c4], [q, q, h, q, q, h, h]).single,
          contains('too many'),
        );
        // Ends on a quarter note.
        expect(
          problems(
            [e4, d4, e4, f4, g4, f4, e4, c4],
            [q, q, q, q, q, q, q, q],
          ).single,
          contains('A longer last note'),
        );
      },
    );

    test('a note across the barline is reported', () {
      // quarter, quarter, quarter, half (crosses), dotted half.
      final ps = problems(
        [e4, d4, e4, g4, c4],
        [q, q, q, h, RhythmicValue.dottedHalf],
      );
      expect(ps.single, contains('runs over the barline'));
    });

    test('pitch rules: C major and ending on C', () {
      expect(
        problems([e4, d4, 66, g4, d4, c4], [q, q, h, q, q, h]).single,
        contains('not in C major'),
      );
      expect(
        problems([e4, d4, e4, g4, c4, d4], [q, q, h, q, q, h]).single,
        contains('D'),
      );
    });
  });
}
