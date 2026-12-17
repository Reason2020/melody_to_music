import '../exceptions.dart';
import 'note_value.dart';

/// Where a tick falls in a meter. Bars and beats count from 1, as musicians
/// count; ticks within a bar or beat count from 0.
final class MetricPosition {
  const MetricPosition({
    required this.bar,
    required this.tickInBar,
    required this.beat,
    required this.tickInBeat,
  });

  /// 1 = the first bar.
  final int bar;

  /// Ticks after the barline at the start of [bar].
  final int tickInBar;

  /// 1 = the downbeat.
  final int beat;

  /// Ticks after the start of [beat].
  final int tickInBeat;

  /// True at the start of a bar (beat 1, no offset).
  bool get isDownbeat => tickInBar == 0;

  /// True exactly on a beat.
  bool get isOnBeat => tickInBeat == 0;

  @override
  bool operator ==(Object other) =>
      other is MetricPosition &&
      other.bar == bar &&
      other.tickInBar == tickInBar &&
      other.beat == beat &&
      other.tickInBeat == tickInBeat;

  @override
  int get hashCode => Object.hash(bar, tickInBar, beat, tickInBeat);

  @override
  String toString() =>
      'bar $bar, beat $beat${tickInBeat == 0 ? '' : ' +$tickInBeat'}';
}

/// A time signature such as 3/4 or 6/8 (docs/theory-conventions.md,
/// "Rhythm and meter"; Kostka/Payne; Open Music Theory).
///
/// - **Simple** meter: the top number counts beats, the bottom number names
///   the beat value. 3/4 = three quarter-note beats.
/// - **Compound** meter: the top number is a multiple of 3 greater than 3.
///   It counts divisions; each beat is a dotted value made of three of them,
///   and there are top ÷ 3 beats. 6/8 = two dotted-quarter beats.
///
/// 3/8 and 3/16 are simple triple (music21 differs). Bottom numbers 1, 2, 4,
/// 8 and 16 are supported.
final class TimeSignature {
  const TimeSignature._(this.numerator, this.denominator);

  /// Throws [InvalidTimeSignatureException] for a top number below 1, a
  /// bottom number that is not a power of two, a bottom number outside
  /// 1–16, or a compound meter over 1 (its beat would be a dotted breve).
  factory TimeSignature(int numerator, int denominator) {
    if (numerator < 1) {
      throw InvalidTimeSignatureException(
        '$numerator/$denominator: the top number counts beats or divisions, '
        'so it must be at least 1.',
      );
    }
    if (denominator < 1 || denominator & (denominator - 1) != 0) {
      throw InvalidTimeSignatureException(
        '$numerator/$denominator: the bottom number names a note value, so it '
        'must be a power of two (1, 2, 4, 8, 16, …).',
      );
    }
    if (denominator > 16) {
      throw InvalidTimeSignatureException(
        '$numerator/$denominator: bottom numbers above 16 are not supported '
        'yet (shortest note value is the sixteenth).',
      );
    }
    if (denominator == 1 && _compound(numerator)) {
      throw InvalidTimeSignatureException(
        '$numerator/$denominator: the beat would be a dotted breve, which is '
        'not supported.',
      );
    }
    return TimeSignature._(numerator, denominator);
  }

  /// Parses `3/4`, `6/8`, ` 4 / 4 `. Throws [InvalidNotationException] for
  /// text that is not two whole numbers separated by a slash, and
  /// [InvalidTimeSignatureException] for impossible numbers.
  factory TimeSignature.parse(String text) {
    final match = RegExp(r'^\s*(\d+)\s*/\s*(\d+)\s*$').firstMatch(text);
    // tryParse: digits too long for an int are bad notation too, not a
    // FormatException.
    final top = match == null ? null : int.tryParse(match.group(1)!);
    final bottom = match == null ? null : int.tryParse(match.group(2)!);
    if (top == null || bottom == null) {
      throw InvalidNotationException(
        '"$text" is not a time signature. Expected e.g. "3/4" or "6/8".',
      );
    }
    return TimeSignature(top, bottom);
  }

  static const TimeSignature twoFour = TimeSignature._(2, 4);
  static const TimeSignature threeFour = TimeSignature._(3, 4);
  static const TimeSignature fourFour = TimeSignature._(4, 4);
  static const TimeSignature sixEight = TimeSignature._(6, 8);
  static const TimeSignature nineEight = TimeSignature._(9, 8);
  static const TimeSignature twelveEight = TimeSignature._(12, 8);

  /// The top number.
  final int numerator;

  /// The bottom number: 4 = quarter note, 8 = eighth note, …
  final int denominator;

  static bool _compound(int numerator) => numerator > 3 && numerator % 3 == 0;

  /// True when the top number is 6, 9, 12, … (beats divide into three).
  bool get isCompound => _compound(numerator);

  /// True when beats divide into two (every meter that is not compound).
  bool get isSimple => !isCompound;

  /// The value the bottom number names (4 → quarter).
  NoteValue get bottomValue => switch (denominator) {
    1 => NoteValue.whole,
    2 => NoteValue.half,
    4 => NoteValue.quarter,
    8 => NoteValue.eighth,
    _ => NoteValue.sixteenth,
  };

  /// Length of one bar: top × the bottom value. 3/4 and 6/8 are both 1440.
  int get ticksPerBar => numerator * bottomValue.ticks;

  /// Beats per bar: the top number in simple meter, top ÷ 3 in compound.
  int get beatCount => isCompound ? numerator ~/ 3 : numerator;

  /// The beat: the bottom value in simple meter, the dotted value of three
  /// bottom values in compound meter (6/8 → dotted quarter).
  RhythmicValue get beatValue => isCompound
      ? RhythmicValue(NoteValue.values[bottomValue.index - 1], dotted: true)
      : RhythmicValue(bottomValue);

  /// Length of one beat in ticks (3/4 → 480, 6/8 → 720).
  int get ticksPerBeat => ticksPerBar ~/ beatCount;

  /// How many parts a beat divides into: 2 in simple, 3 in compound meter.
  int get beatDivisionCount => isCompound ? 3 : 2;

  /// Where [tick] (from the start of bar 1) falls. Throws [RangeError] for a
  /// negative tick.
  MetricPosition positionOf(int tick) {
    RangeError.checkNotNegative(tick, 'tick');
    final tickInBar = tick % ticksPerBar;
    return MetricPosition(
      bar: tick ~/ ticksPerBar + 1,
      tickInBar: tickInBar,
      beat: tickInBar ~/ ticksPerBeat + 1,
      tickInBeat: tickInBar % ticksPerBeat,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TimeSignature &&
      other.numerator == numerator &&
      other.denominator == denominator;

  @override
  int get hashCode => Object.hash(numerator, denominator);

  @override
  String toString() => '$numerator/$denominator';
}
