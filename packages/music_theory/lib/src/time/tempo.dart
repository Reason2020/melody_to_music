import '../exceptions.dart';
import 'note_value.dart';
import 'time_signature.dart';

/// A tempo: [bpm] beats per minute of the note value [beat], as in a
/// metronome mark (♩ = 120, ♩. = 60). See docs/theory-conventions.md.
///
/// **Rounding policy.** Conversions use integer arithmetic only and return
/// whole microseconds (or whole ticks), rounded to the nearest, with exact
/// halves rounded up. Convert *absolute* tick positions and subtract (as
/// [microsecondsBetween] does) rather than adding up rounded lengths, so the
/// error never exceeds half a microsecond however long the music is.
///
/// Intermediate products are below 2^53 for positions up to about 150
/// million ticks (over 300,000 quarter notes), so results are exact on the
/// web too.
final class Tempo {
  const Tempo._(this.bpm, this.beat);

  /// Throws [InvalidTempoException] when [bpm] is below 1.
  factory Tempo(int bpm, {RhythmicValue beat = RhythmicValue.quarter}) {
    if (bpm < 1) {
      throw InvalidTempoException(
        '$bpm BPM: a tempo needs at least 1 beat per minute.',
      );
    }
    return Tempo._(bpm, beat);
  }

  /// [bpm] counts the beat of [meter]: quarters in 3/4, dotted quarters in
  /// 6/8, halves in 2/2.
  factory Tempo.forMeter(int bpm, TimeSignature meter) =>
      Tempo(bpm, beat: meter.beatValue);

  /// Beats per minute.
  final int bpm;

  /// The note value that is counted.
  final RhythmicValue beat;

  static const int _microsecondsPerMinute = 60000000;

  /// Ticks per minute: bpm × beat ticks (an exact integer).
  int get _ticksPerMinute => bpm * beat.ticks;

  /// Time from tick 0 to [tick], in whole microseconds (nearest, halves up).
  /// Throws [RangeError] for a negative tick.
  int microsecondsAt(int tick) {
    RangeError.checkNotNegative(tick, 'tick');
    return _roundedDivide(tick * _microsecondsPerMinute, _ticksPerMinute);
  }

  /// [microsecondsAt] as a Dart [Duration].
  Duration timeAt(int tick) => Duration(microseconds: microsecondsAt(tick));

  /// Time from [startTick] to [endTick], computed from both absolute
  /// positions so that consecutive events add up exactly.
  int microsecondsBetween(int startTick, int endTick) {
    if (endTick < startTick) {
      throw RangeError.range(endTick, startTick, null, 'endTick');
    }
    return microsecondsAt(endTick) - microsecondsAt(startTick);
  }

  /// The tick nearest to [microseconds] after tick 0 (halves up). Throws
  /// [RangeError] for a negative time.
  int tickAt(int microseconds) {
    RangeError.checkNotNegative(microseconds, 'microseconds');
    return _roundedDivide(
      microseconds * _ticksPerMinute,
      _microsecondsPerMinute,
    );
  }

  /// Rounds n / d to the nearest integer, halves up (n ≥ 0, d > 0).
  static int _roundedDivide(int n, int d) => (2 * n + d) ~/ (2 * d);

  @override
  bool operator ==(Object other) =>
      other is Tempo && other.bpm == bpm && other.beat == beat;

  @override
  int get hashCode => Object.hash(bpm, beat);

  @override
  String toString() => '${beat.americanName} = $bpm';
}
