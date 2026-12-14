import 'dart:math';

import 'package:music_theory/music_theory.dart';

import 'exercise.dart';
import 'interval_teaching.dart';

/// "C4 to E♭4: which interval is this?" The two notes are shown by name,
/// marked on the keyboard and played.
final class NameIntervalQuestion extends ChoiceQuestion {
  NameIntervalQuestion(this.lower, this.interval, this.choices)
    : upper = lower.transpose(interval);

  final Note lower;
  final Interval interval;
  final Note upper;
  final List<Interval> choices;

  @override
  String get prompt =>
      '${lower.displayNameWithOctave} up to ${upper.displayNameWithOctave}: '
      'which interval is this?';

  @override
  Set<int> get markedKeys => {lower.midi, upper.midi};

  @override
  List<int> get sound => [lower.midi, upper.midi];

  @override
  List<String> get options => [for (final c in choices) c.fullName];

  @override
  AnswerFeedback choose(int index) {
    final chosen = choices[index];
    final why = explainInterval(lower, upper);
    return chosen == interval
        ? AnswerFeedback(correct: true, message: 'Yes. $why')
        : AnswerFeedback(
            correct: false,
            message: 'Not a ${chosen.fullName}. $why',
          );
  }
}

/// Ear training: an interval is played (keyboard hidden); name it.
final class HearIntervalQuestion extends ChoiceQuestion {
  const HearIntervalQuestion({
    required this.lowerMidi,
    required this.interval,
    required this.choices,
    this.harmonic = false,
  });

  final int lowerMidi;
  final Interval interval;
  final List<Interval> choices;

  @override
  final bool harmonic;

  int get upperMidi => lowerMidi + interval.semitones;

  @override
  String get prompt => harmonic
      ? 'Listen to the two notes played together. Which interval is it?'
      : 'Listen to the two notes, low then high. Which interval is it?';

  @override
  bool get showKeyboard => false;

  @override
  List<int> get sound => [lowerMidi, upperMidi];

  @override
  List<String> get options => [for (final c in choices) c.fullName];

  @override
  AnswerFeedback choose(int index) {
    final chosen = choices[index];
    if (chosen == interval) {
      return AnswerFeedback(
        correct: true,
        message:
            'Yes, a ${interval.fullName}: ${interval.semitones} semitones.',
      );
    }
    final wider = chosen.semitones > interval.semitones;
    return AnswerFeedback(
      correct: false,
      message:
          'It was a ${interval.fullName} (${interval.semitones} semitones). '
          'A ${chosen.fullName} is ${chosen.semitones}: '
          '${wider ? 'wider' : 'narrower'}. Play it again and listen to the '
          'size of the gap.',
    );
  }
}

/// "Play a perfect 5th above D4": answered on the keyboard. Any key with the
/// right pitch counts; the feedback gives the correct spelling.
final class BuildIntervalQuestion extends KeyQuestion {
  BuildIntervalQuestion(this.root, this.interval)
    : target = root.transpose(interval);

  final Note root;
  final Interval interval;
  final Note target;

  @override
  String get prompt =>
      'Play a ${interval.fullName} above ${root.displayNameWithOctave}.';

  @override
  Set<int> get markedKeys => {root.midi};

  @override
  AnswerFeedback check(int midi) {
    final semis = midi - root.midi;
    if (midi == target.midi) {
      return AnswerFeedback(
        correct: true,
        message:
            'Yes: ${target.displayNameWithOctave}. '
            '${explainInterval(root, target)}',
      );
    }
    final played = Note.fromMidi(midi).displayNameWithOctave;
    final where = semis <= 0
        ? 'That key is not above ${root.displayName}.'
        : 'You played $played, $semis semitone${semis == 1 ? '' : 's'} above '
              '${root.displayName}.';
    return AnswerFeedback(
      correct: false,
      message:
          '$where A ${interval.fullName} is ${interval.semitones} semitones: '
          'count up from ${root.displayName}.',
    );
  }
}

/// Picks [count] (root, interval) pairs that fit the keyboard and can be
/// spelled, cycling through [intervals] so each appears.
List<(Note, Interval)> _pairs(
  Random random,
  List<Note> roots,
  List<Interval> intervals,
  int count,
  int lastMidi,
) {
  final result = <(Note, Interval)>[];
  final order = [...intervals]..shuffle(random);
  var attempts = 0;
  while (result.length < count && attempts < 1000) {
    attempts++;
    final interval = order[result.length % order.length];
    final root = roots[random.nextInt(roots.length)];
    final Note upper;
    try {
      upper = root.transpose(interval);
    } on SpellingOutOfRangeException {
      continue;
    }
    if (upper.midi > lastMidi) continue;
    result.add((root, interval));
  }
  return result;
}

/// Shuffled answer choices: the right one plus up to [size] − 1 others.
List<Interval> _choicesFor(
  Interval answer,
  List<Interval> pool,
  Random random, {
  int size = 4,
}) {
  final others = pool.where((i) => i != answer).toList()..shuffle(random);
  return [answer, ...others.take(size - 1)]..shuffle(random);
}

final class NameIntervalExercise extends ExerciseGenerator {
  const NameIntervalExercise({
    required this.intervalNames,
    required this.rootNames,
    this.count = 6,
    required this.firstMidi,
    required this.lastMidi,
  });

  /// Intervals asked about, e.g. ['M3', 'm3', 'P5'].
  final List<String> intervalNames;

  /// Possible lower notes, e.g. ['C4', 'D4', 'F4'].
  final List<String> rootNames;
  final int count;

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) {
    final intervals = intervalNames.map(Interval.parse).toList();
    return [
      for (final (root, interval) in _pairs(
        random,
        rootNames.map(Note.parse).toList(),
        intervals,
        count,
        lastMidi,
      ))
        NameIntervalQuestion(
          root,
          interval,
          _choicesFor(interval, intervals, random),
        ),
    ];
  }
}

final class HearIntervalExercise extends ExerciseGenerator {
  const HearIntervalExercise({
    required this.intervalNames,
    this.count = 8,
    this.harmonic = false,
    this.lowest = 55,
    this.highest = 67,
  });

  final List<String> intervalNames;
  final int count;
  final bool harmonic;

  /// Range of the lower note (MIDI). The default keeps intervals in a
  /// comfortable singing range around middle C.
  final int lowest;
  final int highest;

  @override
  int get firstMidi => 48;
  @override
  int get lastMidi => 84;

  @override
  List<ExerciseQuestion> generate(Random random) {
    final intervals = intervalNames.map(Interval.parse).toList();
    final order = [
      for (var i = 0; i < count; i++) intervals[i % intervals.length],
    ]..shuffle(random);
    return [
      for (final interval in order)
        HearIntervalQuestion(
          lowerMidi: lowest + random.nextInt(highest - lowest + 1),
          interval: interval,
          choices: intervals.length <= 4
              ? intervals
              : _choicesFor(interval, intervals, random),
          harmonic: harmonic,
        ),
    ];
  }
}

final class BuildIntervalExercise extends ExerciseGenerator {
  const BuildIntervalExercise({
    required this.intervalNames,
    required this.rootNames,
    this.count = 6,
    required this.firstMidi,
    required this.lastMidi,
  });

  final List<String> intervalNames;
  final List<String> rootNames;
  final int count;

  @override
  final int firstMidi;
  @override
  final int lastMidi;

  @override
  List<ExerciseQuestion> generate(Random random) => [
    for (final (root, interval) in _pairs(
      random,
      rootNames.map(Note.parse).toList(),
      intervalNames.map(Interval.parse).toList(),
      count,
      lastMidi,
    ))
      BuildIntervalQuestion(root, interval),
  ];
}
