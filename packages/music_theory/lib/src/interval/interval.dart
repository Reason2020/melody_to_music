import '../exceptions.dart';
import '../pitch/note.dart';
import 'interval_quality.dart';

/// The distance between two notes, named by *number* and *quality*.
///
/// - The **number** (unison, 2nd, 3rd, …) counts letter names, inclusive:
///   C up to E spans C-D-E, so it is a 3rd whatever the accidentals.
/// - The **quality** (perfect, major, minor, augmented, diminished) pins down
///   the exact size in semitones.
///
/// So C–E (4 semitones) is a major 3rd, C–E♭ (3) a minor 3rd, and C–F♭ (4) a
/// diminished 4th: it sounds like a major 3rd but is spelled as a 4th.
///
/// Unisons, 4ths, 5ths and octaves (and their compounds) take perfect quality;
/// 2nds, 3rds, 6ths and 7ths take major/minor.
///
/// An [Interval] has no direction; [Note.transpose] chooses up or down.
final class Interval {
  const Interval._(this.quality, this.number);

  /// Creates an interval, rejecting impossible combinations such as a
  /// "major 5th" or a "perfect 3rd".
  factory Interval(IntervalQuality quality, int number) {
    if (number < 1) {
      throw const InvalidIntervalException(
        'Interval numbers start at 1 (unison).',
      );
    }
    final perfectClass = _isPerfectClass(number);
    final ok = switch (quality.kind) {
      QualityKind.perfect => perfectClass,
      QualityKind.major || QualityKind.minor => !perfectClass,
      QualityKind.augmented || QualityKind.diminished => true,
    };
    if (!ok) {
      throw InvalidIntervalException(
        'A ${_ordinal(number)} cannot be ${quality.name}: '
        '${perfectClass ? 'unisons, 4ths, 5ths and octaves are perfect, not major or minor' : '2nds, 3rds, 6ths and 7ths are major or minor, not perfect'}.',
      );
    }
    return Interval._(quality, number);
  }

  /// Parses standard shorthand: `P5`, `M3`, `m7`, `A4`, `d5`, `AA6`, `M9`.
  factory Interval.parse(String text) {
    final match = RegExp(r'^(P|M|m|A+|d+)(\d+)$').firstMatch(text.trim());
    if (match == null) {
      throw InvalidNotationException(
        '"$text" is not an interval. Expected e.g. "P5", "M3", "m7", "A4".',
      );
    }
    final q = match.group(1)!;
    final quality = switch (q[0]) {
      'P' => IntervalQuality.perfect,
      'M' => IntervalQuality.major,
      'm' => IntervalQuality.minor,
      'A' => IntervalQuality.augmented(q.length),
      _ => IntervalQuality.diminished(q.length),
    };
    return Interval(quality, int.parse(match.group(2)!));
  }

  /// Names the interval *from the lower note to the higher note*, whichever
  /// order they are passed in.
  ///
  /// "Lower" is decided by staff position (letter + octave), and for two notes
  /// on the same letter, by pitch. So C4 and C♭4 give an augmented unison
  /// (C♭ up to C) rather than a "diminished unison" — see
  /// docs/theory-conventions.md.
  ///
  /// With extreme spellings the staff-higher note can sound lower (C♯4 up to
  /// D𝄫4 is a doubly diminished 2nd of −1 semitones). That is correct theory,
  /// just never useful in practice.
  factory Interval.between(Note a, Note b) {
    final aIsLower =
        a.staffPosition < b.staffPosition ||
        (a.staffPosition == b.staffPosition && a.midi <= b.midi);
    final lower = aIsLower ? a : b;
    final upper = aIsLower ? b : a;
    final number = upper.staffPosition - lower.staffPosition + 1;
    return Interval.fromNumberAndSemitones(number, upper.midi - lower.midi);
  }

  /// The interval with the given number that spans [semitones].
  factory Interval.fromNumberAndSemitones(int number, int semitones) {
    if (number < 1) {
      throw const InvalidIntervalException(
        'Interval numbers start at 1 (unison).',
      );
    }
    final deviation = semitones - _referenceSemitones(number);
    final IntervalQuality quality;
    if (_isPerfectClass(number)) {
      quality = deviation == 0
          ? IntervalQuality.perfect
          : deviation > 0
          ? IntervalQuality.augmented(deviation)
          : IntervalQuality.diminished(-deviation);
    } else {
      quality = deviation == 0
          ? IntervalQuality.major
          : deviation == -1
          ? IntervalQuality.minor
          : deviation > 0
          ? IntervalQuality.augmented(deviation)
          : IntervalQuality.diminished(-deviation - 1);
    }
    return Interval._(quality, number);
  }

  static const Interval perfectUnison = Interval._(IntervalQuality.perfect, 1);
  static const Interval minorSecond = Interval._(IntervalQuality.minor, 2);
  static const Interval majorSecond = Interval._(IntervalQuality.major, 2);
  static const Interval minorThird = Interval._(IntervalQuality.minor, 3);
  static const Interval majorThird = Interval._(IntervalQuality.major, 3);
  static const Interval perfectFourth = Interval._(IntervalQuality.perfect, 4);
  static const Interval perfectFifth = Interval._(IntervalQuality.perfect, 5);
  static const Interval minorSixth = Interval._(IntervalQuality.minor, 6);
  static const Interval majorSixth = Interval._(IntervalQuality.major, 6);
  static const Interval minorSeventh = Interval._(IntervalQuality.minor, 7);
  static const Interval majorSeventh = Interval._(IntervalQuality.major, 7);
  static const Interval perfectOctave = Interval._(IntervalQuality.perfect, 8);

  final IntervalQuality quality;

  /// 1 = unison, 2 = second, … 8 = octave, 9 = ninth, …
  final int number;

  /// Exact size in semitones. Normally positive, but can be zero or negative
  /// for extreme diminished intervals (a diminished 2nd is 0 semitones).
  int get semitones {
    final reference = _referenceSemitones(number);
    final m = quality.multiplicity;
    return reference +
        switch (quality.kind) {
          QualityKind.perfect || QualityKind.major => 0,
          QualityKind.minor => -1,
          QualityKind.augmented => m,
          QualityKind.diminished => _isPerfectClass(number) ? -m : -m - 1,
        };
  }

  /// True for intervals larger than an octave (9ths and up).
  bool get isCompound => number > 8;

  /// Whole octaves removed when reducing to [semiSimple].
  int get octaves => (number - semiSimple.number) ~/ 7;

  /// Reduced to at most an octave, keeping octaves as octaves: a 9th becomes
  /// a 2nd, a 15th (double octave) becomes an 8ve, an 8ve stays an 8ve.
  Interval get semiSimple =>
      number <= 8 ? this : Interval._(quality, (number - 2) % 7 + 2);

  /// Reduced to less than an octave: an 8ve or 15th becomes a unison.
  Interval get simple => Interval._(quality, (number - 1) % 7 + 1);

  /// The interval that completes this one to an octave: turning the lower
  /// note into the upper one. Numbers add to 9; perfect stays perfect, major
  /// ↔ minor, augmented ↔ diminished. Compound intervals are reduced first.
  Interval get inversion {
    final base = semiSimple;
    final invertedQuality = switch (quality.kind) {
      QualityKind.perfect => IntervalQuality.perfect,
      QualityKind.major => IntervalQuality.minor,
      QualityKind.minor => IntervalQuality.major,
      QualityKind.augmented => IntervalQuality.diminished(quality.multiplicity),
      QualityKind.diminished => IntervalQuality.augmented(quality.multiplicity),
    };
    return Interval._(invertedQuality, 9 - base.number);
  }

  /// Shorthand such as `M3` or `P5`.
  String get name => '${quality.abbreviation}$number';

  /// English name such as "major third" or "augmented fourth".
  String get fullName => '${quality.name} ${_ordinal(number)}';

  static bool _isPerfectClass(int number) =>
      const {0, 3, 4}.contains((number - 1) % 7);

  /// Size of the perfect or major interval with this number.
  static int _referenceSemitones(int number) {
    const simple = [0, 2, 4, 5, 7, 9, 11];
    final steps = number - 1;
    return simple[steps % 7] + 12 * (steps ~/ 7);
  }

  static String _ordinal(int number) => switch (number) {
    1 => 'unison',
    2 => 'second',
    3 => 'third',
    4 => 'fourth',
    5 => 'fifth',
    6 => 'sixth',
    7 => 'seventh',
    8 => 'octave',
    9 => 'ninth',
    10 => 'tenth',
    11 => 'eleventh',
    12 => 'twelfth',
    13 => 'thirteenth',
    14 => 'fourteenth',
    15 => 'double octave',
    _ => '$number${_suffix(number)}',
  };

  static String _suffix(int n) {
    if (n % 100 >= 11 && n % 100 <= 13) return 'th';
    return switch (n % 10) {
      1 => 'st',
      2 => 'nd',
      3 => 'rd',
      _ => 'th',
    };
  }

  @override
  bool operator ==(Object other) =>
      other is Interval && other.quality == quality && other.number == number;

  @override
  int get hashCode => Object.hash(quality, number);

  @override
  String toString() => name;
}
