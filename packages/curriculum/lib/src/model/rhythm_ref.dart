import 'package:music_theory/music_theory.dart';

import '../exercises/rhythm_teaching.dart';

/// A rhythm written in a lesson: notes and rests in a meter at a tempo.
///
/// Lessons are `const`, but [TimedSequence] and [Tempo] are built at run
/// time, so this holds const parts and builds the engine values on demand
/// (like [ScaleRef] and [ProgressionRef]).
final class RhythmRef {
  const RhythmRef(
    this.events, {
    this.meter = TimeSignature.fourFour,
    this.bpm = 80,
    this.label,
  });

  final List<TimedEvent> events;
  final TimeSignature meter;

  /// Beats per minute of [meter]'s beat (docs/theory-conventions.md).
  final int bpm;

  /// Optional name shown instead of the values, e.g. "Walking quarters".
  final String? label;

  TimedSequence get sequence => TimedSequence(events);

  /// The tempo, counting [meter]'s beat.
  Tempo get tempo => Tempo.forMeter(bpm, meter);

  /// Where each event falls in [meter].
  BarLayout get layout => sequence.layoutIn(meter);

  /// The rhythm in words, e.g. "quarter, quarter, half".
  String get description => describeRhythm(events);
}

/// How a composition challenge uses rhythm: the learner gives each note a
/// value from [palette] and the melody is played in [meter] at [bpm].
final class RhythmSpec {
  const RhythmSpec({
    required this.bars,
    this.meter = TimeSignature.fourFour,
    this.bpm = 80,
    this.palette = defaultPalette,
    this.defaultValue = RhythmicValue.quarter,
    this.allowRests = true,
  });

  /// Whole to eighth, with the dotted half and dotted quarter.
  static const List<RhythmicValue> defaultPalette = [
    RhythmicValue.whole,
    RhythmicValue.dottedHalf,
    RhythmicValue.half,
    RhythmicValue.dottedQuarter,
    RhythmicValue.quarter,
    RhythmicValue.eighth,
  ];

  /// How many bars the melody should fill (checked by rhythm rules).
  final int bars;
  final TimeSignature meter;
  final int bpm;

  /// Values the learner can choose from.
  final List<RhythmicValue> palette;

  /// The value a newly added note gets.
  final RhythmicValue defaultValue;
  final bool allowRests;

  Tempo get tempo => Tempo.forMeter(bpm, meter);
}
