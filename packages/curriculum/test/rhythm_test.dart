// Rhythm in the curriculum (M10): words for rhythms and beats, bar-fill
// explanations, rhythm rules and the rhythm exercises. Expected values follow
// docs/theory-conventions.md → Rhythm and meter (PPQ 480; in x/4 a beat is a
// quarter note, in 6/8 a dotted quarter).
import 'dart:math';

import 'package:curriculum/curriculum.dart';
import 'package:music_theory/music_theory.dart';
import 'package:test/test.dart';

const c5 = rhythmPitch;
const q = RhythmicValue.quarter;
const h = RhythmicValue.half;
const e = RhythmicValue.eighth;

BarLayout layout(
  List<TimedEvent> events, [
  TimeSignature meter = TimeSignature.fourFour,
]) => TimedSequence(events).layoutIn(meter);

List<TimedEvent> notes(List<RhythmicValue> values) => [
  for (final v in values) TimedNote(c5, v),
];

void main() {
  group('words', () {
    test('beats are exact fractions of the meter\'s beat', () {
      const four = TimeSignature.fourFour;
      expect(beatCount(480, four), '1');
      expect(beatCount(240, four), '½');
      expect(beatCount(720, four), '1½'); // dotted quarter
      expect(beatCount(1440, four), '3'); // dotted half
      expect(beatCount(120, four), '¼');
      expect(beatCount(180, four), '⅜'); // dotted sixteenth
      // In 6/8 the beat is a dotted quarter: an eighth is a third of it.
      expect(beatCount(240, TimeSignature.sixEight), '⅓');
      expect(beatsText(480, four), '1 beat');
      expect(beatsText(240, four), '½ beat');
      expect(beatsText(720, four), '1½ beats');
      expect(beatsText(960, four), '2 beats');
    });

    test('values and rhythms in words, with articles', () {
      expect(withArticle(valueName(e)), 'an eighth note');
      expect(withArticle(valueName(h, rest: true)), 'a half rest');
      expect(valueName(RhythmicValue.dottedQuarter), 'dotted quarter note');
      expect(
        describeRhythm(const [
          TimedNote(c5, h),
          TimedRest(q),
          TimedNote(c5, q),
        ]),
        'half, quarter rest, quarter',
      );
    });

    test('valuesFor fills greedily from the palette, or returns null', () {
      expect(valuesFor(1440, [h, q, e]), [h, q]);
      expect(valuesFor(720, RhythmicValue.all), [RhythmicValue.dottedQuarter]);
      expect(valuesFor(120, [h, q, e]), isNull);
      expect(valuesFor(0, [q]), isEmpty);
    });

    test('bar fill explained from the layout', () {
      const small = [h, q, e];
      expect(
        explainBarFill(layout(notes([q, q, q])), 1, palette: small),
        'That is 3 beats so far; 1 bar of 4/4 holds 4 beats. Add 1 beat '
        'more, for example a quarter note.',
      );
      expect(
        explainBarFill(layout(notes([h, h])), 1),
        'That fills 1 bar of 4/4 exactly: 4 beats.',
      );
      expect(
        explainBarFill(layout(notes([h, h, q])), 1),
        'That is 5 beats, but 1 bar of 4/4 holds 4 beats: 1 beat too many.',
      );
      // Without a palette there is nothing to suggest from.
      expect(
        explainBarFill(layout(notes([q, q, q])), 1),
        'That is 3 beats so far; 1 bar of 4/4 holds 4 beats. Add 1 beat '
        'more.',
      );
      // The palette cannot make the gap: no example rather than a wrong one.
      expect(
        explainBarFill(layout(notes([q, q, q])), 1, palette: const [h]),
        endsWith('Add 1 beat more.'),
      );
    });

    test('suggestions use only the palette and never cross a barline', () {
      const lessonPalette = RhythmSpec.defaultPalette;
      // Lesson 11's Apply task after one quarter note (review finding): not
      // "a dotted whole note", which is not on the palette and would run
      // over the barline.
      expect(
        explainBarFill(layout(notes([q])), 2, palette: lessonPalette),
        'That is 1 beat so far; 2 bars of 4/4 hold 8 beats. Add 7 beats '
        'more, for example a dotted half note, then a whole note.',
      );
      // 3/4: never a whole note (it cannot fit in a 3/4 bar).
      expect(
        explainBarFill(
          layout(notes([q]), TimeSignature.threeFour),
          2,
          palette: lessonPalette,
        ),
        endsWith(
          'Add 5 beats more, for example a half note, then a dotted half '
          'note.',
        ),
      );
      // "Complete the bar" palette: half, quarter, eighth only.
      expect(
        explainBarFill(layout(notes([q])), 1, palette: const [h, q, e]),
        endsWith('for example a half note and a quarter note.'),
      );
      // Off the beat: the rest of the bar first, still inside the bar.
      expect(
        explainBarFill(layout(notes([e])), 2, palette: lessonPalette),
        endsWith(
          'for example a dotted half note and an eighth note, then a whole '
          'note.',
        ),
      );
    });

    test('a barline crossing names the value, beat and bar', () {
      final l = layout(notes([q, q, q, h]));
      expect(
        explainBarlineCrossing(l.barlineCrossings.single),
        startsWith(
          'The half note starting on beat 4 of bar 1 runs over the '
          'barline.',
        ),
      );
      final off = layout(notes([e, h, q, q]));
      expect(
        explainBarlineCrossing(off.barlineCrossings.single),
        startsWith('The quarter note starting just after beat 4 of bar 1'),
      );
    });
  });

  test('RhythmRef builds engine values on demand', () {
    const ref = RhythmRef(
      [TimedNote(c5, h), TimedRest(q), TimedNote(c5, q)],
      meter: TimeSignature.threeFour,
      bpm: 90,
      label: 'Waltz',
    );
    expect(ref.sequence.totalTicks, 1920);
    expect(ref.tempo, Tempo.forMeter(90, TimeSignature.threeFour));
    expect(ref.layout.barCount, 2);
    expect(ref.description, 'half, quarter rest, quarter');
    const spec = RhythmSpec(bars: 2);
    expect(spec.meter, TimeSignature.fourFour);
    expect(spec.palette, contains(RhythmicValue.dottedQuarter));
    expect(spec.tempo.bpm, 80);
  });

  group('rhythm rules', () {
    test('FillsBars: exact passes, under and over explain', () {
      const rule = FillsBars(2);
      expect(rule.description, 'Fill exactly 2 bars.');
      expect(rule.problemWith(layout(notes([h, h, h, h]))), isNull);
      expect(
        rule.problemWith(layout(notes([h, h, h]))),
        contains('Add 2 beats'),
      );
      expect(
        rule.problemWith(layout(notes([h, h, h, h, q]))),
        contains('1 beat too many'),
      );
    });

    test('barline crossings are always reported, even when the bars fill', () {
      // 3 quarters + half + 3 quarters = 2 bars of 4/4, but the half note
      // starts on beat 4 and runs into bar 2.
      final l = layout(notes([q, q, q, h, q, q, q]));
      expect(const FillsBars(2).problemWith(l), isNull);
      final problems = rhythmProblemsWith(l, const [FillsBars(2)]);
      expect(problems, hasLength(1));
      expect(problems.single, contains('runs over the barline'));
    });

    test('EndsOnLongNote', () {
      const rule = EndsOnLongNote(h);
      expect(rule.problemWith(layout(notes([q, q, h]))), isNull);
      expect(rule.problemWith(layout(notes([h, q, q]))), contains('a quarter'));
      expect(
        rule.problemWith(layout(const [TimedNote(c5, h), TimedRest(h)])),
        contains('ends on a rest'),
      );
      expect(rule.problemWith(layout(const [])), isNotNull);
    });

    test('UsesValue counts notes only; IncludesRest needs a rest', () {
      const dotted = UsesValue(RhythmicValue.dottedQuarter);
      expect(dotted.description, 'Use at least one dotted quarter note.');
      expect(
        dotted.problemWith(layout(notes([RhythmicValue.dottedQuarter, e]))),
        isNull,
      );
      expect(
        dotted.problemWith(
          layout(const [TimedRest(RhythmicValue.dottedQuarter)]),
        ),
        isNotNull,
      );
      expect(
        const IncludesRest().problemWith(layout(notes([h, h]))),
        isNotNull,
      );
      expect(
        const IncludesRest().problemWith(
          layout([
            ...notes([h]),
            const TimedRest(h),
          ]),
        ),
        isNull,
      );
    });
  });

  group('exercises (50 seeds)', () {
    void checkChoice(ChoiceQuestion question, Set<int> correctPositions) {
      expect(question.options.toSet(), hasLength(question.options.length));
      final right = [
        for (var i = 0; i < question.options.length; i++)
          if (question.choose(i).correct) i,
      ];
      expect(right, hasLength(1), reason: question.prompt);
      correctPositions.add(right.single);
      for (var i = 0; i < question.options.length; i++) {
        expect(question.choose(i).message, isNotEmpty);
      }
      expect(question.showKeyboard, isFalse);
      expect(question.hasSound, isTrue);
    }

    test('hear a rhythm: one full bar, three different options', () {
      final positions = <int>{};
      for (var seed = 0; seed < 50; seed++) {
        final questions = const HearRhythmExercise().generate(Random(seed));
        expect(questions, hasLength(5));
        for (final question in questions.cast<HearRhythmQuestion>()) {
          checkChoice(question, positions);
          expect(question.rhythm.layout.fillOf(1), BarFill.exact);
          expect(question.rhythm.layout.barlineCrossings, isEmpty);
          expect(
            question.options[question.answerIndex],
            question.rhythm.description,
          );
        }
      }
      expect(positions, hasLength(3), reason: 'answer not in a fixed place');
    });

    test('count beats: answers computed from the engine', () {
      final positions = <int>{};
      for (var seed = 0; seed < 50; seed++) {
        final questions = const CountBeatsExercise().generate(Random(seed));
        expect(questions, hasLength(4 + 3));
        for (final question in questions.cast<ChoiceQuestion>()) {
          checkChoice(question, positions);
          if (question is NoteBeatsQuestion) {
            expect(question.options, hasLength(4));
            expect(
              question.answer,
              beatCount(question.value.ticks, TimeSignature.fourFour),
            );
          }
          if (question is BarBeatsQuestion) {
            final layout = question.rhythm.layout;
            expect(layout.fillOf(2), BarFill.exact);
            expect([...question.options]..sort(), [
              '2',
              '3',
              '4',
            ], reason: 'always the three taught meters');
            final right = question.options.indexOf(
              '${question.meter.beatCount}',
            );
            expect(question.choose(right).correct, isTrue);
          }
        }
      }
      expect(positions.length, greaterThan(1));
    });

    // Review finding (M10): sorted options put the answer for a whole note
    // always last, and 2/3/4 never moved. Per type, the answer must move.
    test('beat-count answers are not in a fixed place, per question type', () {
      final wholePositions = <int>{};
      final barPositions = <TimeSignature, Set<int>>{};
      for (var seed = 0; seed < 50; seed++) {
        for (final question in const CountBeatsExercise().generate(
          Random(seed),
        )) {
          if (question is NoteBeatsQuestion &&
              question.value == RhythmicValue.whole) {
            wholePositions.add(question.options.indexOf(question.answer));
          }
          if (question is BarBeatsQuestion) {
            barPositions
                .putIfAbsent(question.meter, () => {})
                .add(question.options.indexOf('${question.meter.beatCount}'));
          }
        }
      }
      expect(wholePositions.length, greaterThan(1));
      for (final entry in barPositions.entries) {
        expect(entry.value.length, greaterThan(1), reason: '${entry.key}');
      }
    });

    test('a half note lasts 2 beats in 4/4 (hand-checked)', () {
      final question = NoteBeatsQuestion(value: h, distractors: const [q, e]);
      expect(question.options, ['½', '1', '2']);
      expect(question.choose(2).correct, isTrue);
      expect(
        question.choose(1).message,
        'Not 1. In 4/4 a beat is a quarter note, so a half note lasts 2 '
        'beats.',
      );
    });

    /// Every list of palette values that adds up to exactly [ticks].
    List<List<RhythmicValue>> exactFills(int ticks, List<RhythmicValue> p) => [
      if (ticks == 0) const [],
      for (final v in p)
        if (v.ticks <= ticks && ticks > 0)
          for (final rest in exactFills(ticks - v.ticks, p)) [v, ...rest],
    ];

    test('complete the bar accepts every exact fill and nothing else', () {
      for (var seed = 0; seed < 50; seed++) {
        final questions = const CompleteBarExercise().generate(Random(seed));
        expect(questions, hasLength(5));
        for (final question in questions.cast<CompleteBarQuestion>()) {
          expect(question.showKeyboard, isFalse);
          expect(question.given, isNotEmpty);
          final missing =
              question.meter.ticksPerBar -
              question.given.fold<int>(0, (sum, e) => sum + e.ticks);
          expect(missing, greaterThan(0));
          expect(question.check(question.exampleAnswer).correct, isTrue);
          expect(question.check(const []).correct, isFalse);
          final fills = exactFills(missing, question.palette);
          expect(fills, isNotEmpty);
          for (final fill in fills) {
            expect(question.check(fill).correct, isTrue, reason: '$fill');
          }
          // One more eighth than needed is too much.
          expect(question.check([...fills.first, e]).correct, isFalse);
        }
      }
    });

    test('complete the bar: feedback in words', () {
      final question = CompleteBarQuestion(givenValues: const [h, q]);
      expect(
        question.prompt,
        'Complete the bar of 4/4. It has half, quarter (3 beats). Add note '
        'values until the bar is full.',
      );
      expect(question.check(const [e, e]).message, startsWith('Yes: '));
      expect(question.check(const [h]).message, contains('1 beat too many'));
    });
  });
}
