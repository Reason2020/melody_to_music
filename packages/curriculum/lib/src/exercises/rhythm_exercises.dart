import 'dart:math';

import 'package:music_theory/music_theory.dart';

import '../model/rhythm_ref.dart';
import 'exercise.dart';
import 'rhythm_rule.dart';
import 'rhythm_teaching.dart';

/// C5: the pitch rhythm exercises are played on (inside C4–C5).
const Note rhythmPitch = Note(NoteLetter.c, Accidental.natural, 5);

/// The meters lesson 11 teaches.
const List<TimeSignature> simpleMeters = [
  TimeSignature.twoFour,
  TimeSignature.threeFour,
  TimeSignature.fourFour,
];

/// One random bar of [meter] for listening and building exercises, made of
/// beat-sized pieces so every piece starts on a beat: a quarter, two eighths,
/// a half, or a dotted quarter + eighth (the last two only when two beats
/// are left). Meant for x/4 meters.
List<RhythmicValue> randomBar(Random random, TimeSignature meter) {
  const quarter = [RhythmicValue.quarter];
  const eighths = [RhythmicValue.eighth, RhythmicValue.eighth];
  const half = [RhythmicValue.half];
  const dotted = [RhythmicValue.dottedQuarter, RhythmicValue.eighth];
  final beat = meter.ticksPerBeat;
  final values = <RhythmicValue>[];
  var left = meter.ticksPerBar;
  while (left > 0) {
    final pieces = [
      quarter,
      eighths,
      if (left >= 2 * beat) ...[half, dotted],
    ];
    final piece = pieces[random.nextInt(pieces.length)];
    values.addAll(piece);
    left -= piece.fold(0, (sum, v) => sum + v.ticks);
  }
  return values;
}

List<TimedEvent> _notes(Iterable<RhythmicValue> values, Note pitch) => [
  for (final v in values) TimedNote(pitch, v),
];

/// "Which rhythm did you hear?": one bar is played; the options are rhythms
/// in words.
final class HearRhythmQuestion extends ChoiceQuestion {
  HearRhythmQuestion({
    required this.choices,
    required this.answerIndex,
    this.meter = TimeSignature.fourFour,
    this.bpm = 80,
    this.pitch = rhythmPitch,
  }) : assert(answerIndex >= 0 && answerIndex < choices.length);

  /// The rhythms offered, as note values.
  final List<List<RhythmicValue>> choices;
  final int answerIndex;
  final TimeSignature meter;
  final int bpm;
  final Note pitch;

  @override
  String get prompt => 'Listen. Which rhythm did you hear?';

  @override
  RhythmRef get rhythm =>
      RhythmRef(_notes(choices[answerIndex], pitch), meter: meter, bpm: bpm);

  @override
  bool get showKeyboard => false;

  @override
  List<String> get options => [
    for (final c in choices) describeRhythm(_notes(c, pitch)),
  ];

  @override
  AnswerFeedback choose(int index) {
    final answer = choices[answerIndex];
    final heard = describeRhythm(_notes(answer, pitch));
    if (index == answerIndex) {
      return AnswerFeedback(correct: true, message: 'Yes: $heard.');
    }
    final chosen = choices[index];
    var i = 0;
    while (i < answer.length && i < chosen.length && answer[i] == chosen[i]) {
      i++;
    }
    final where = i < answer.length && i < chosen.length
        ? ' Sound ${i + 1} was ${withArticle(valueName(answer[i]))}, not '
              '${withArticle(valueName(chosen[i]))}.'
        : '';
    return AnswerFeedback(correct: false, message: 'You heard $heard.$where');
  }
}

/// "In 3/4, how many beats does a half note last?" The note is played over
/// the clicks.
final class NoteBeatsQuestion extends ChoiceQuestion {
  NoteBeatsQuestion({
    required this.value,
    required List<RhythmicValue> distractors,
    this.meter = TimeSignature.fourFour,
    this.bpm = 80,
    this.pitch = rhythmPitch,
    Random? random,
  }) : _offered = random == null
           ? ([value, ...distractors]
               ..sort((a, b) => a.ticks.compareTo(b.ticks)))
           : ([value, ...distractors]..shuffle(random));

  final RhythmicValue value;
  final TimeSignature meter;
  final int bpm;
  final Note pitch;

  /// The values whose beat counts are offered: shuffled with the
  /// generator's random (so the answer is not in a fixed place), or shortest
  /// first when no random is given.
  final List<RhythmicValue> _offered;

  String get answer => beatCount(value.ticks, meter);

  @override
  String get prompt =>
      'In $meter, how many beats does ${withArticle(valueName(value))} '
      'last?';

  @override
  RhythmRef get rhythm =>
      RhythmRef([TimedNote(pitch, value)], meter: meter, bpm: bpm);

  @override
  bool get showKeyboard => false;

  @override
  List<String> get options => [
    for (final v in _offered) beatCount(v.ticks, meter),
  ];

  @override
  AnswerFeedback choose(int index) {
    final chosen = options[index];
    final why =
        'In $meter a beat is ${withArticle(valueName(meter.beatValue))}, so '
        '${withArticle(valueName(value))} lasts '
        '${beatsText(value.ticks, meter)}.';
    return chosen == answer
        ? AnswerFeedback(correct: true, message: 'Yes. $why')
        : AnswerFeedback(correct: false, message: 'Not $chosen. $why');
  }
}

/// "How many beats are in each bar?" Two bars are played with a note on
/// each downbeat and accented clicks.
final class BarBeatsQuestion extends ChoiceQuestion {
  const BarBeatsQuestion({
    required this.meter,
    this.bpm = 80,
    this.pitch = rhythmPitch,
    this.options = const ['2', '3', '4'],
  }) : assert(options.length == 3);

  final TimeSignature meter;
  final int bpm;
  final Note pitch;

  /// "2", "3" and "4", in the order offered (the generator shuffles them).
  @override
  final List<String> options;

  @override
  String get prompt =>
      'Listen: a note sounds at the start of each bar, with the clicks. How '
      'many beats are in each bar?';

  @override
  RhythmRef get rhythm => RhythmRef(
    [
      for (var bar = 0; bar < 2; bar++) ...[
        TimedNote(pitch, meter.beatValue),
        for (var b = 1; b < meter.beatCount; b++) TimedRest(meter.beatValue),
      ],
    ],
    meter: meter,
    bpm: bpm,
  );

  @override
  bool get showKeyboard => false;

  @override
  AnswerFeedback choose(int index) {
    final count = meter.beatCount;
    final counting = [
      for (var b = 1; b <= count; b++) b == 1 ? 'ONE' : _words[b],
    ].join(' ');
    final why = 'Each bar has $count beats: $counting. That is $meter.';
    return options[index] == '$count'
        ? AnswerFeedback(correct: true, message: 'Yes. $why')
        : AnswerFeedback(correct: false, message: 'Count again: $why');
  }

  static const _words = ['', 'one', 'two', 'three', 'four'];
}

/// "Complete the bar": some values are given; add values from [palette]
/// until the bar is exactly full.
final class CompleteBarQuestion extends RhythmBuildQuestion {
  CompleteBarQuestion({
    required List<RhythmicValue> givenValues,
    this.meter = TimeSignature.fourFour,
    this.palette = const [
      RhythmicValue.half,
      RhythmicValue.quarter,
      RhythmicValue.eighth,
    ],
    this.bpm = 80,
    this.pitch = rhythmPitch,
  }) : _given = List.unmodifiable(givenValues);

  final List<RhythmicValue> _given;
  @override
  final TimeSignature meter;
  @override
  final List<RhythmicValue> palette;
  final int bpm;
  final Note pitch;

  @override
  int get bars => 1;

  @override
  List<TimedEvent> get given => _notes(_given, pitch);

  int get _missing =>
      meter.ticksPerBar - _given.fold(0, (sum, v) => sum + v.ticks);

  @override
  List<RhythmicValue> get exampleAnswer => valuesFor(_missing, palette)!;

  @override
  String get prompt =>
      'Complete the bar of $meter. It has ${describeRhythm(given)} '
      '(${beatsText(meter.ticksPerBar - _missing, meter)}). Add note values '
      'until the bar is full.';

  @override
  RhythmRef get rhythm => RhythmRef(given, meter: meter, bpm: bpm);

  @override
  AnswerFeedback check(List<RhythmicValue> added) {
    final layout = TimedSequence([...given, ..._notes(added, pitch)])
        .layoutIn(meter);
    if (added.isEmpty) {
      return AnswerFeedback(
        correct: false,
        message: explainBarFill(layout, bars, palette: palette),
      );
    }
    final problems = rhythmProblemsWith(layout, [
      FillsBars(bars),
    ], palette: palette);
    if (problems.isEmpty) {
      return AnswerFeedback(
        correct: true,
        message:
            'Yes: ${describeRhythm(layout.events.map((e) => e.event))} '
            'fills the bar of $meter (${beatsText(layout.totalTicks, meter)}).',
      );
    }
    return AnswerFeedback(correct: false, message: problems.first);
  }
}

/// Keyboard range shared by the rhythm exercises: the keyboard is hidden,
/// but every exercise declares one; [rhythmPitch] lies inside it.
const int _firstMidi = 60;
const int _lastMidi = 72;

/// "Which rhythm did you hear?", [count] times: one bar of [meter], three
/// different rhythms to choose from.
final class HearRhythmExercise extends ExerciseGenerator {
  const HearRhythmExercise({
    this.meter = TimeSignature.fourFour,
    this.count = 5,
    this.bpm = 80,
  });

  final TimeSignature meter;
  final int count;
  final int bpm;

  @override
  int get firstMidi => _firstMidi;
  @override
  int get lastMidi => _lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) => [
    for (var q = 0; q < count; q++) _question(random),
  ];

  HearRhythmQuestion _question(Random random) {
    final choices = <List<RhythmicValue>>[];
    final seen = <String>{};
    while (choices.length < 3) {
      final bar = randomBar(random, meter);
      if (seen.add(describeRhythm(_notes(bar, rhythmPitch)))) choices.add(bar);
    }
    return HearRhythmQuestion(
      choices: choices,
      answerIndex: random.nextInt(choices.length),
      meter: meter,
      bpm: bpm,
    );
  }
}

/// How many beats a value lasts ([noteQuestions] times, in 4/4) and how many
/// beats a bar has (once for each of [meters]), shuffled.
final class CountBeatsExercise extends ExerciseGenerator {
  const CountBeatsExercise({
    this.values = const [
      RhythmicValue.whole,
      RhythmicValue.dottedHalf,
      RhythmicValue.half,
      RhythmicValue.dottedQuarter,
      RhythmicValue.quarter,
      RhythmicValue.eighth,
    ],
    this.noteQuestions = 4,
    this.meters = simpleMeters,
    this.bpm = 80,
  });

  /// Values asked about; options come from the same list.
  final List<RhythmicValue> values;
  final int noteQuestions;
  final List<TimeSignature> meters;
  final int bpm;

  @override
  int get firstMidi => _firstMidi;
  @override
  int get lastMidi => _lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) {
    final asked = ([...values]..shuffle(random)).take(noteQuestions);
    return [
      for (final value in asked)
        NoteBeatsQuestion(
          value: value,
          distractors: ([
            ...values.where((v) => v != value),
          ]..shuffle(random)).take(3).toList(),
          bpm: bpm,
          random: random,
        ),
      for (final meter in meters)
        BarBeatsQuestion(
          meter: meter,
          bpm: bpm,
          options: List.unmodifiable(
            const ['2', '3', '4'].toList()..shuffle(random),
          ),
        ),
    ]..shuffle(random);
  }
}

/// "Complete the bar", [count] times, in a random meter from [meters]: a
/// random bar with its last one or two values removed.
final class CompleteBarExercise extends ExerciseGenerator {
  const CompleteBarExercise({
    this.meters = const [TimeSignature.threeFour, TimeSignature.fourFour],
    this.count = 5,
    this.bpm = 80,
  });

  final List<TimeSignature> meters;
  final int count;
  final int bpm;

  @override
  int get firstMidi => _firstMidi;
  @override
  int get lastMidi => _lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) => [
    for (var q = 0; q < count; q++) _question(random),
  ];

  CompleteBarQuestion _question(Random random) {
    final meter = meters[random.nextInt(meters.length)];
    var bar = randomBar(random, meter);
    while (bar.length < 2) {
      bar = randomBar(random, meter);
    }
    final drop = 1 + random.nextInt(min(2, bar.length - 1));
    return CompleteBarQuestion(
      givenValues: bar.sublist(0, bar.length - drop),
      meter: meter,
      bpm: bpm,
    );
  }
}
